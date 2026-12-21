package fr.rvier.planetxt

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray

/**
 * The folders within reach, listed for a glance.
 *
 * This is the one thing the app can say about the notes with the phone locked: a
 * widget is painted by the launcher out of a preferences file, and from Android 16
 * QPR2 a launcher that offers widgets on the lock screen offers every app's, so
 * this list is readable there without a credential and a tap through asks for one.
 * A Quick Settings tile has no such standing - it can only ask for a screen, and
 * the screen has to be let past the lock screen by the system, which on a device
 * with a PIN it is not.
 *
 * Nothing here asks the app for anything, and nothing here works the notes out:
 * the day widget reads the day's file from storage because that is a thing Kotlin
 * can do, whereas which notes stand in which folder, and which of them are the
 * recent ones, is decided in Dart and left in `widget_shortcut_rows` by
 * `WidgetService.updateWithShortcuts`. So the list is as fresh as the last time
 * the app read its folders or someone ticked one, which is said plainly because a
 * widget cannot say when it was written.
 */
class NotesWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId, widgetData)
        }
    }

    companion object {
        private const val TAG = "NotesWidgetProvider"

        /** The rows the layout holds, which is as much of the list as fits. */
        private val ROW_IDS = intArrayOf(
            R.id.notes_row_1,
            R.id.notes_row_2,
            R.id.notes_row_3,
            R.id.notes_row_4,
            R.id.notes_row_5,
            R.id.notes_row_6,
            R.id.notes_row_7,
            R.id.notes_row_8,
        )

        /**
         * The sizes of the two kinds of row. The day widget has a setting for its
         * text size; this one is a glance at names rather than a page of content,
         * and a person who wants it bigger resizes the widget.
         */
        private const val TITLE_SIZE = 14f
        private const val NOTE_SIZE = 12f

        // Read out of everything the file holds rather than by name, because a value
        // written by Flutter arrives as whatever Dart thought it was and `getBoolean`
        // or `getInt` throws rather than converting. The day widget's provider does
        // the same for the same reason.
        private fun flag(widgetData: SharedPreferences, key: String): Boolean =
            when (val stored = widgetData.all[key]) {
                is Boolean -> stored
                is String -> stored.toBoolean()
                else -> false
            }

        private fun colour(
            widgetData: SharedPreferences,
            key: String,
            fallback: Int,
        ): Int = when (val stored = widgetData.all[key]) {
            is Int -> stored
            is String -> stored.toIntOrNull() ?: fallback
            is Number -> stored.toInt()
            else -> fallback
        }

        /**
         * [from] towards [towards] by [fraction]: the one piece of judgement about
         * colour a widget is allowed, RemoteViews having no theme to ask.
         */
        private fun blend(from: Int, towards: Int, fraction: Float): Int {
            fun channel(fromChannel: Int, towardsChannel: Int) =
                (fromChannel + (towardsChannel - fromChannel) * fraction).toInt()

            return Color.rgb(
                channel(Color.red(from), Color.red(towards)),
                channel(Color.green(from), Color.green(towards)),
                channel(Color.blue(from), Color.blue(towards)),
            )
        }

        internal fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            widgetData: SharedPreferences
        ) {
            val views = RemoteViews(context.packageName, R.layout.notes_widget_layout)

            // The same colours the day widget is painted with, which is to say the
            // app's theme as Dart left it: a square of the wrong palette beside a
            // widget of the right one looks like somebody else's app.
            val isDarkTheme = flag(widgetData, "widget_dark_theme")
            val background = colour(
                widgetData,
                "widget_background_color",
                if (isDarkTheme) Color.argb(255, 0x1E, 0x1E, 0x1E)
                else Color.argb(255, 0xFF, 0xFF, 0xFF)
            )
            val onBackground = colour(
                widgetData,
                "widget_text_color",
                if (isDarkTheme) Color.WHITE else Color.BLACK
            )
            val titleColor = colour(widgetData, "widget_title_color", onBackground)
            // A folder's name is the heading and its notes are what is read, so a
            // note is muted towards the background rather than given a colour of its
            // own: it is one blend, so it works in a dark palette and a light one,
            // where darkening a dark text colour would only land it on black.
            val noteColor = blend(onBackground, background, 0.35f)
            views.setInt(R.id.notes_widget_container, "setBackgroundColor", background)
            views.setTextViewText(
                R.id.notes_widget_title,
                context.getString(R.string.notes_widget_title)
            )
            views.setTextColor(R.id.notes_widget_title, titleColor)
            views.setFloat(R.id.notes_widget_title, "setTextSize", TITLE_SIZE)

            val rows = readRows(widgetData)
            if (rows.length() == 0) {
                // Nothing ticked, which is said rather than left blank: an empty
                // square on a lock screen reads as a widget that broke.
                views.setTextViewText(ROW_IDS[0], context.getString(R.string.notes_widget_empty))
                views.setTextColor(ROW_IDS[0], noteColor)
                views.setFloat(ROW_IDS[0], "setTextSize", NOTE_SIZE)
                views.setViewVisibility(ROW_IDS[0], View.VISIBLE)
                for (index in 1 until ROW_IDS.size) {
                    views.setViewVisibility(ROW_IDS[index], View.GONE)
                }
            } else {
                for (index in ROW_IDS.indices) {
                    val rowId = ROW_IDS[index]
                    if (index >= rows.length()) {
                        views.setViewVisibility(rowId, View.GONE)
                        continue
                    }
                    val row = rows.optJSONObject(index)
                    val header = row?.optBoolean("header", false) ?: false
                    views.setTextViewText(rowId, row?.optString("text") ?: "")
                    views.setTextColor(rowId, if (header) titleColor else noteColor)
                    views.setFloat(rowId, "setTextSize", if (header) TITLE_SIZE else NOTE_SIZE)
                    views.setViewVisibility(rowId, View.VISIBLE)
                }
            }

            // The same asking as the tile, so that a tap on either opens the same
            // screen. Locked, the system asks for the credential first, which is
            // what a widget on a lock screen is allowed to do.
            val launch = Intent(context, MainActivity::class.java).apply {
                putExtra(
                    MainActivity.EXTRA_START_UP,
                    MainActivity.EXTRA_START_UP_NOTES_SHORTCUTS
                )
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            val pending = PendingIntent.getActivity(
                context,
                1,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.notes_widget_container, pending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        /** The rows Dart left, or none where it has not left any yet. */
        private fun readRows(widgetData: SharedPreferences): JSONArray {
            val stored = widgetData.getString("widget_shortcut_rows", null)
            if (stored.isNullOrEmpty()) return JSONArray()
            return try {
                JSONArray(stored)
            } catch (e: Exception) {
                // A list written by a build since gone is worth less than the
                // sentence that says nothing is ticked, which the caller has.
                Log.w(TAG, "Leaving unreadable rows for the folders within reach", e)
                JSONArray()
            }
        }
    }
}
