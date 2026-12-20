package fr.rvier.planetxt

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * The Quick Settings tile for one folder of the notes, in its first shape: a
 * tile that exists, says what it is, and opens the app.
 *
 * Nothing is chosen yet and nothing is read - no folder, no cycling, no
 * request handed to [MainActivity]. The ask this answers is one question only:
 * is the shade's tile, beside the Wi-Fi one, the thing that was meant. The
 * folder arrives with the request that carries it, and the extra it will be
 * carried in is named below for that reason.
 */
class NotesFolderTileService : TileService() {

    override fun onStartListening() {
        super.onStartListening()
        // The shade asks for the tile's face when it is opened, and again when
        // the app changes what it should say. The label is the tile's whole
        // vocabulary: one line of text, beside the icon.
        //
        // `qsTile`, from `getQsTile()`: the tile is not there to be described
        // before the shade has asked for this service, and the call answers null
        // until it has.
        qsTile?.let {
            it.label = getString(R.string.notes_tile_label)
            it.state = Tile.STATE_ACTIVE
            // A subtitle is a thing a tile has only since Android 10; below that
            // the label has to carry both, and it says the folder's name alone.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                it.subtitle = getString(R.string.notes_tile_subtitle)
            }
            it.updateTile()
        }
    }

    override fun onClick() {
        super.onClick()
        val launch = Intent(this, MainActivity::class.java).apply {
            // The folder this tap opens goes here once there is a list of them
            // to choose from: see NotesFolderTileService.EXTRA_NOTES_FOLDER.
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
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
        /** The folder of the notes one tap opens, relative to the notes folder. */
        const val EXTRA_NOTES_FOLDER = "fr.rvier.planetxt.extra.NOTES_FOLDER"
    }
}
