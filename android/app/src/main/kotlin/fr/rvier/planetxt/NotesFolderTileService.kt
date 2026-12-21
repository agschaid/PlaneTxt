package fr.rvier.planetxt

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * The Quick Settings tile for the notes, in the shape it was asked for: a tile
 * that opens the folders a person ticked in Settings, as one folder.
 *
 * The tile asks for a screen rather than naming a folder, and that is what keeps
 * it to one tile. A tile is declared in the manifest, so an app cannot gain one
 * because someone ticked a folder, and a tile per folder would fix the count at
 * build time; a tile that opens the list of folders leaves the choosing to a tap
 * on the phone, where the folders are known. It also means nothing has to cross
 * from Dart to here: the list of folders is a thing the screen reads, so the tile
 * carries one word.
 */
class NotesFolderTileService : TileService() {

    override fun onStartListening() {
        super.onStartListening()
        // The shade asks for the tile's face when it is opened, and again when
        // the app changes what it should say.
        //
        // `qsTile`, from `getQsTile()`: the tile is not there to be described
        // before the shade has asked for this service, and the call answers null
        // until it has.
        qsTile?.let {
            it.label = getString(R.string.notes_tile_label)
            it.state = Tile.STATE_ACTIVE
            // A subtitle is a thing a tile has only since Android 10; below that
            // the label has to carry it alone.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                it.subtitle = getString(R.string.notes_tile_subtitle)
            }
            it.updateTile()
        }
    }

    override fun onClick() {
        super.onClick()
        val launch = Intent(this, MainActivity::class.java).apply {
            putExtra(MainActivity.EXTRA_START_UP, START_UP_NOTES_SHORTCUTS)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        // Locked, the tile asks for plain `startActivity`, which is what Android
        // tells an app to do with a screen that is safe to show behind a lock
        // screen; `MainActivity` puts it over the keyguard when the intent carries
        // the asking. The `PendingIntent` variant below is the one that answers a
        // locked screen by asking for the credential, which is the very thing this
        // route exists to skip.
        //
        // What it skips is the lock, and the notes do not become safe: anyone
        // holding the phone can read them. Settings says so where the folders are
        // ticked, since that is the choice that puts notes in reach.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && isLocked) {
            startActivity(launch)
            return
        }
        val pending = PendingIntent.getActivity(
            this,
            0,
            launch,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        // Two shapes for one verb. Android 14 took the `Intent` overload away
        // from an app that targets it and asked for the `PendingIntent` one, so
        // a tile written for the older call stops opening the app - quietly,
        // with nothing on screen to say so.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(pending)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(launch)
        }
    }

    companion object {
        /**
         * The word Dart spends as `StartUpRequest.notesShortcuts`: open the
         * folders within reach. Spelled twice because a string is all that
         * crosses, so renaming the Dart value without this one leaves a tile
         * that opens the app on the day instead of the folders, which is exactly
         * the failure nobody sees.
         */
        private const val START_UP_NOTES_SHORTCUTS = "notesShortcuts"
    }
}
