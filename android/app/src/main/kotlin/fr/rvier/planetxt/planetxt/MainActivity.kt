package fr.rvier.planetxt

import android.app.AlarmManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.InputStreamReader

class MainActivity : FlutterActivity() {
    private val CHANNEL = "fr.rvier.planetxt/intent"
    private val ALARM_CHANNEL = "planetxt/alarm_permission"
    private var sharedText: String? = null
    private var sharedUri: Uri? = null
    private var startUpRequest: String? = null
    private var intentChannel: MethodChannel? = null
    private var safHandler: SafFileStoreHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        safHandler = SafFileStoreHandler(this).also {
            it.register(flutterEngine.dartExecutor.binaryMessenger)
        }

        // Kept as well as handled: the tile has a way to say so when it is tapped,
        // which is the half without which a tap that finds the app already open is
        // a tap that opens nothing.
        intentChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        intentChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getSharedText" -> {
                    result.success(sharedText)
                    sharedText = null
                }
                "getSharedUri" -> {
                    result.success(sharedUri?.toString())
                    sharedUri = null
                }
                // Spent as it is answered, like a share: Dart asks this on every
                // resume, and the same asking twice would open the same screen
                // twice.
                "getStartUpRequest" -> {
                    result.success(startUpRequest)
                    startUpRequest = null
                }
                "readFileFromUri" -> {
                    val uriString = call.argument<String>("uri")
                    if (uriString != null) {
                        try {
                            val uri = Uri.parse(uriString)
                            val content = readFileContent(uri)
                            result.success(content)
                        } catch (e: Exception) {
                            Log.e("MainActivity", "Error reading file from URI", e)
                            result.error("FILE_READ_ERROR", e.message, null)
                        }
                    } else {
                        result.error("INVALID_URI", "URI is null", null)
                    }
                }
                "shareText" -> {
                    shareText(call.argument<String>("text") ?: "", call.argument<String>("subject"))
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canScheduleExactAlarms" -> result.success(canScheduleExactAlarms())
                    "openAlarmPermissionSettings" -> {
                        openAlarmPermissionSettings()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d("MainActivity", "onCreate called, handling intent")

        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        Log.d("MainActivity", "onNewIntent called, handling new intent")
        handleIntent(intent)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (safHandler?.handleActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onPause() {
        // The flag says this screen belongs in front of the keyguard, and leaving
        // it set would mean the app never locks while it is the thing in front:
        // reading a note, pressing the power button, and the note is still there
        // over the lock screen. Locking always pauses, so this is where the app
        // goes back behind the lock, and the next tap on the tile puts it in front
        // again for as long as that screen lasts.
        keepOverLockScreen(false)
        super.onPause()
    }

    /**
     * Whether this window belongs in front of the keyguard.
     *
     * The manifest is what grants the permission - the system needs it before the
     * app is awake to be asked - and this is what takes it back, which the system
     * honours as a thing an app may do to itself at runtime. Only the tile's asking
     * leaves it granted, and only for the screen that asking opened.
     */
    private fun keepOverLockScreen(inFront: Boolean) {
        // A thing an activity has been able to say about itself since Android 8.1;
        // below that the manifest's word is not there to be taken back either, and
        // the lock screen keeps everything.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) return
        setShowWhenLocked(inFront)
        // The screen has to be awake for a screen to be read on it, and coming from
        // a locked, dark phone is half the reason this route exists.
        if (inFront) setTurnScreenOn(true)
    }

    private fun handleIntent(intent: Intent) {
        Log.d("MainActivity", "Handling intent with action: ${intent.action}")

        // What a tile asked of this start-up is said this way rather than by an
        // action of its own: the action is a thing to compare against, so a verb
        // of ours would have to be absent from every `when` below, and a launcher
        // shortcut can say the same word. The value is one of `StartUpRequest`'s
        // names in Dart - the two are the same list, spelled twice because a
        // string is all that crosses.
        val asked = intent.getStringExtra(EXTRA_START_UP)
        // The asking came with a launch, so the screen it opens is the one a person
        // asked for from the shade with the phone locked: this is what puts it in
        // front of the keyguard rather than waiting for a PIN. Launched the
        // ordinary way - the launcher icon, a share - this is a screen like any
        // other and belongs behind the lock screen.
        keepOverLockScreen(asked != null)
        asked?.let { request ->
            startUpRequest = request
            // Say so now rather than wait to be asked. The app may well be sitting
            // in front of the person when the shade is pulled down over it, and
            // nothing about that is bound to look like a resume - so a request read
            // only when one happens is a request read never. What was asked stays
            // where it is until Dart comes for it, which is what makes a telling
            // that arrives with nobody listening to hear it cost nothing.
            try {
                intentChannel?.invokeMethod("startUpAsked", null)
            } catch (e: Exception) {
                Log.d("MainActivity", "Dart not listening for a start-up request yet")
            }
        }

        when (intent.action) {
            Intent.ACTION_SEND -> {
                Log.d("MainActivity", "ACTION_SEND intent received, type: ${intent.type}")
                
                // Handle EXTRA_STREAM first (file sharing)
                val streamUri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                if (streamUri != null) {
                    Log.d("MainActivity", "EXTRA_STREAM URI received: $streamUri")
                    sharedUri = streamUri
                    return
                }
                
                // Handle text content
                when (intent.type) {
                    "text/plain" -> {
                        sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
                        Log.d("MainActivity", "Text/plain content received: ${sharedText?.length ?: 0} characters")
                    }
                    "text/calendar", "text/x-vcalendar", "application/ics", "application/octet-stream" -> {
                        sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
                        Log.d("MainActivity", "Calendar content received: ${sharedText?.length ?: 0} characters")
                    }
                    else -> {
                        Log.d("MainActivity", "Unknown MIME type: ${intent.type}")
                    }
                }
            }
            Intent.ACTION_VIEW -> {
                sharedUri = intent.data
                Log.d("MainActivity", "ACTION_VIEW URI received: $sharedUri")
            }
            Intent.ACTION_INSERT -> {
                Log.d("MainActivity", "ACTION_INSERT intent received, type: ${intent.type}")
                // Handle calendar event insertion
                when (intent.type) {
                    "vnd.android.cursor.dir/event" -> {
                        // Extract event data from intent extras
                        val eventTitle = intent.getStringExtra(Intent.EXTRA_TITLE)
                        val eventText = intent.getStringExtra(Intent.EXTRA_TEXT)
                        val startTime = intent.getLongExtra("beginTime", 0)
                        val endTime = intent.getLongExtra("endTime", 0)
                        
                        Log.d("MainActivity", "Event insertion requested")
                        
                        // Create ICS content from the event data
                        sharedText = createIcsFromEventData(eventTitle, eventText, startTime, endTime)
                    }
                    else -> {
                        Log.d("MainActivity", "Unknown INSERT MIME type: ${intent.type}")
                    }
                }
            }
            Intent.ACTION_EDIT -> {
                Log.d("MainActivity", "ACTION_EDIT intent received, type: ${intent.type}")
                // Handle calendar event editing
                when (intent.type) {
                    "vnd.android.cursor.item/event" -> {
                        val eventId = intent.getStringExtra("_id")
                        val eventTitle = intent.getStringExtra(Intent.EXTRA_TITLE)
                        val eventText = intent.getStringExtra(Intent.EXTRA_TEXT)
                        
                        Log.d("MainActivity", "Event edit requested: id=$eventId")
                        
                        // For now, treat edit as insert
                        sharedText = createIcsFromEventData(eventTitle, eventText, 0, 0)
                    }
                }
            }
            else -> {
                Log.d("MainActivity", "Unknown intent action: ${intent.action}")
            }
        }
    }

    /** Open the system share sheet with [text], PlaneTxt itself left out. */
    private fun shareText(text: String, subject: String?) {
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
            if (subject != null) putExtra(Intent.EXTRA_SUBJECT, subject)
        }
        val chooser = Intent.createChooser(send, null)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            chooser.putExtra(
                Intent.EXTRA_EXCLUDE_COMPONENTS,
                arrayOf(ComponentName(this, MainActivity::class.java))
            )
        }
        startActivity(chooser)
    }

    private fun canScheduleExactAlarms(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
    }

    private fun openAlarmPermissionSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        }
    }
    
    private fun createIcsFromEventData(title: String?, text: String?, startTime: Long, endTime: Long): String {
        val icsContent = StringBuilder()
        icsContent.append("BEGIN:VCALENDAR\n")
        icsContent.append("VERSION:2.0\n")
        icsContent.append("PRODID:-//PlaneTxt//Calendar Event//EN\n")
        icsContent.append("BEGIN:VEVENT\n")
        
        // Add UID
        icsContent.append("UID:").append(System.currentTimeMillis()).append("@planetxt\n")
        
        // Add start time
        if (startTime > 0) {
            val startDate = java.util.Date(startTime)
            val formatter = java.text.SimpleDateFormat("yyyyMMdd'T'HHmmss'Z'", java.util.Locale.US)
            formatter.timeZone = java.util.TimeZone.getTimeZone("UTC")
            icsContent.append("DTSTART:").append(formatter.format(startDate)).append("\n")
        } else {
            // Default to current time if not specified
            val now = java.util.Date()
            val formatter = java.text.SimpleDateFormat("yyyyMMdd'T'HHmmss'Z'", java.util.Locale.US)
            formatter.timeZone = java.util.TimeZone.getTimeZone("UTC")
            icsContent.append("DTSTART:").append(formatter.format(now)).append("\n")
        }
        
        // Add end time (1 hour after start if not specified)
        val actualEndTime = if (endTime > 0) endTime else if (startTime > 0) startTime + 3600000 else System.currentTimeMillis() + 3600000
        val endDate = java.util.Date(actualEndTime)
        val formatter = java.text.SimpleDateFormat("yyyyMMdd'T'HHmmss'Z'", java.util.Locale.US)
        formatter.timeZone = java.util.TimeZone.getTimeZone("UTC")
        icsContent.append("DTEND:").append(formatter.format(endDate)).append("\n")
        
        // Add title
        if (!title.isNullOrEmpty()) {
            icsContent.append("SUMMARY:").append(title.replace("\n", "\\n").replace(",", "\\,")).append("\n")
        }
        
        // Add description
        if (!text.isNullOrEmpty()) {
            icsContent.append("DESCRIPTION:").append(text.replace("\n", "\\n").replace(",", "\\,")).append("\n")
        }
        
        icsContent.append("END:VEVENT\n")
        icsContent.append("END:VCALENDAR")
        
        Log.d("MainActivity", "Created ICS content from event data")
        return icsContent.toString()
    }

    private fun readFileContent(uri: Uri): String {
        Log.d("MainActivity", "Reading file from URI: $uri")
        val content = StringBuilder()
        
        contentResolver.openInputStream(uri)?.use { inputStream ->
            BufferedReader(InputStreamReader(inputStream)).use { reader ->
                var line: String?
                while (reader.readLine().also { line = it } != null) {
                    content.append(line).append("\n")
                }
            }
        } ?: throw Exception("Unable to open input stream for URI: $uri")
        
        Log.d("MainActivity", "Successfully read ${content.length} characters from file")
        return content.toString()
    }

    companion object {
        /**
         * What this start-up was asked to do, carried as an extra on the launch
         * intent. The value is one of the `StartUpRequest` names on the Dart
         * side - the same list spelled twice, a string being all that crosses.
         */
        const val EXTRA_START_UP = "fr.rvier.planetxt.extra.START_UP"

        /**
         * The word Dart spends as `StartUpRequest.notesShortcuts`: open the folders
         * within reach. Two things ask with it - the Quick Settings tile and the
         * widget that lists those folders - and they read it from here rather than
         * spelling it out again, because renaming the Dart value past a private copy
         * leaves a launcher that opens the day instead of the folders, which is
         * exactly the failure nobody sees.
         */
        const val EXTRA_START_UP_NOTES_SHORTCUTS = "notesShortcuts"
    }
}
