import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/screens/note_reader_view.dart';
import 'package:planetxt/screens/notes_view.dart';
import 'package:planetxt/screens/plain_note_view.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

/// The notes of one folder, for reading.
///
/// This is what the Quick Settings tile opens: a screen with the notes of a
/// folder the person configured and no way to write any of them from it. The
/// tile means *reading*, so the screen it arrives at has no editor on it and no
/// save to miss - the way a plain text note has always had its own screen for
/// the same reason (see [PlainNoteView]). Editing a note is a thing the notes
/// list does, reached from the app.
///
/// The folder is a path under the notes folder, as [NoteFile.folderPath] spells
/// it (`Travail`, or `Travail/2026`), and what is listed is everything standing
/// in it *or under* it: a folder named for a context holds the notes that
/// context is made of, however deep someone filed them.
class FolderNotesView extends StatelessWidget {
  final String folder;

  const FolderNotesView({super.key, required this.folder});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notes = notesOf(context, folder);
    // The leaf names the folder; the path says which of the same-named folders
    // this is, and is said once here rather than on every row.
    final name = folder.split('/').last;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(name, textDirection: paragraphDirectionOf(name)),
      ),
      body: SafeArea(
        child: notes.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.folderNotesEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                ),
              )
            : ListView.builder(
                itemCount: notes.length,
                itemBuilder: (context, index) =>
                    _NoteRow(note: notes[index], folder: folder),
              ),
      ),
    );
  }
}

/// The notes standing in [folder] or under it, by name.
///
/// The whole list is read from the provider and cut down here: the cache is
/// already the notes folder's, and a second scan of the folder for one screen
/// would be a second answer to a question the app has one of.
List<NoteFile> notesOf(BuildContext context, String folder) {
  if (folder.isEmpty) return const [];
  final all = context.watch<NoteFileProvider>().noteFiles;
  final under = '$folder/';
  final notes = all
      .where((note) =>
          note.folderPath == folder || note.folderPath.startsWith(under))
      .toList()
    // The names a person reads, in the order they read them: folders are
    // sorted the same case-insensitive way in the notes list.
    ..sort((a, b) =>
        a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
  return notes;
}

class _NoteRow extends StatelessWidget {
  final NoteFile note;
  final String folder;

  const _NoteRow({required this.note, required this.folder});

  /// Read the note as the folder holds it now.
  ///
  /// The list's copy can be older than the file - a sync wrote it, another
  /// program did - and a screen whose only work is to show what is written has
  /// nothing else to offer if it shows the old text. The editor has always read
  /// again for the same reason.
  Future<void> _open(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<NoteFileProvider>();
    // `null` is the note having gone, which the list learns of from the same
    // call and rebuilds itself over.
    final fresh = await provider.reloadNote(note.relativePath);
    if (!context.mounted) return;
    if (fresh == null) {
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.notesNoLongerExists(note.displayName))));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      // A plain file keeps the screen it has everywhere: it is the folder's to
      // keep, and neither screen nor app writes it.
      builder: (context) => fresh.plain
          ? PlainNoteView(
              note: fresh,
              onShare: () => shareNote(context, fresh),
            )
          : NoteReaderView(
              note: fresh,
              onShare: () => shareNote(context, fresh),
              readOnlyHint: l10n.folderNotesReadonly,
            ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A note filed deeper is named for the folder it stands in, since the
    // screen's own title only names the folder the tile asked for.
    final filed = note.folderPath.substring(folder.length);
    return ListTile(
      title: Text(
        note.displayName,
        textDirection: paragraphDirectionOf(note.displayName),
      ),
      subtitle: filed.isEmpty
          ? null
          : Text(
              filed.substring(1),
              textDirection: paragraphDirectionOf(filed),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
      onTap: () => _open(context),
    );
  }
}
