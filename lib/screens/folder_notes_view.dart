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
/// it (`Travail`, or `Travail/2026`).
///
/// One level is shown at a time: the folder's own notes and the folders under
/// it, a subfolder being a row that opens the same screen one deeper. Flattening
/// the whole subtree into one list was the first shape and reads badly - a person
/// who filed a note three folders down did so to find it there, and a list that
/// brings it up to the top loses the part they were using.
class FolderNotesView extends StatelessWidget {
  final String folder;

  const FolderNotesView({super.key, required this.folder});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final level = _levelOf(context, folder);
    // The leaf names the folder; where it came from is the screen behind this
    // one, which is how a folder is walked in every other program.
    final name = folder.split('/').last;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(name, textDirection: paragraphDirectionOf(name)),
      ),
      body: SafeArea(
        child: level.isEmpty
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
                itemCount: level.length,
                itemBuilder: (context, index) {
                  final entry = level[index];
                  // Folders first: they are the reason the level is worth
                  // opening, and a row of notes above them reads as the whole
                  // of the folder.
                  return entry is NotesFolder
                      ? NotesFolderRow(folder: entry)
                      : _NoteRow(note: entry as NoteFile);
                },
              ),
      ),
    );
  }
}

/// One folder as a row: its [path] under the notes folder, the [name] shown,
/// and how many notes stand in it or under it.
///
/// The count is of everything below, not only what stands directly in the
/// folder, because the number answers `is there anything in there for me` and a
/// note filed three folders down is in there.
class NotesFolder {
  final String path;
  final int count;

  const NotesFolder(this.path, this.count);

  /// The leaf: what a row and a title are named with, the path being said
  /// where a leaf is not enough to tell two folders apart.
  String get name => path.split('/').last;
}

/// [paths] as rows, counted against the notes the app has, in the order a
/// person reads them.
///
/// Both places a folder is offered as a row ask for this - the level under a
/// folder, and the list the tile opens - and one count is the reason they can
/// agree about what a folder holds.
List<NotesFolder> foldersCounted(BuildContext context, Iterable<String> paths) {
  final all = context.watch<NoteFileProvider>().noteFiles;
  final folders = [
    for (final path in paths)
      NotesFolder(path,
          all
              .where((note) =>
                  note.folderPath == path ||
                  note.folderPath.startsWith('$path/'))
              .length)
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return folders;
}

/// What stands in one folder: its folders, then its notes.
class _FolderLevel {
  final List<NotesFolder> folders;
  final List<NoteFile> notes;

  const _FolderLevel(this.folders, this.notes);

  bool get isEmpty => folders.isEmpty && notes.isEmpty;

  int get length => folders.length + notes.length;

  /// Folders before notes: the shape of the folder comes first, and its notes
  /// after it, rather than the two interleaved by name so that a subfolder to
  /// go into sits between two notes to read.
  Object operator [](int index) =>
      index < folders.length ? folders[index] : notes[index - folders.length];
}

/// What stands directly in [folder]: its notes, and its folders as rows.
///
/// The whole list is read from the provider and cut down here: the cache is
/// already the notes folder's, and a second scan of the folder for one screen
/// would be a second answer to a question the app has one of.
///
/// A folder appears because a note stands in it, which is also the reason an
/// empty folder cannot: the app's list is of notes, and a folder with none has
/// said nothing about itself.
_FolderLevel _levelOf(BuildContext context, String folder) {
  if (folder.isEmpty) return const _FolderLevel([], []);
  final all = context.watch<NoteFileProvider>().noteFiles;
  final under = '$folder/';
  final notes = <NoteFile>[];
  final children = <String>{};
  for (final note in all) {
    if (note.folderPath == folder) {
      notes.add(note);
      continue;
    }
    if (!note.folderPath.startsWith(under)) continue;
    // A note deeper down belongs to the child that leads the rest of its path:
    // `Travail/2026/Notes` makes the row `2026` and nobody above it.
    final rest = note.folderPath.substring(under.length);
    children.add('$under${rest.contains('/') ? rest.split('/').first : rest}');
  }
  // The names a person reads, in the order they read them: the same
  // case-insensitive order the notes list gives its folders.
  notes.sort((a, b) =>
      a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
  return _FolderLevel(foldersCounted(context, children), notes);
}

/// A folder as a row that opens it for reading: name, how much is in it, and a
/// chevron for the fact that there is something on the other side.
///
/// Shared by the two places folders are offered - the level under a folder
/// ([FolderNotesView]) and the list the tile opens
/// ([NotesShortcutsView]) - so a folder looks and counts the same whichever of
/// the two it was met in.
class NotesFolderRow extends StatelessWidget {
  final NotesFolder folder;

  const NotesFolderRow({super.key, required this.folder});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(Icons.folder, color: theme.colorScheme.primary),
      title:
          Text(folder.name, textDirection: paragraphDirectionOf(folder.name)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The count says whether the tap is worth making, and `0` says it
          // plainly: a folder emptied of notes is not a folder with something
          // still in it.
          Text('${folder.count}', style: theme.textTheme.bodySmall),
          Icon(Icons.chevron_right, color: theme.colorScheme.outline),
        ],
      ),
      // The same screen one deeper, so the back gesture walks the way in.
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (context) => FolderNotesView(folder: folder.path),
      )),
    );
  }
}

class _NoteRow extends StatelessWidget {
  final NoteFile note;

  const _NoteRow({required this.note});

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
    return ListTile(
      leading: Icon(
          // The same two icons the notes list gives them, so a note looks like
          // the note it is wherever it is met.
          note.plain ? Icons.description : Icons.note,
          color: Theme.of(context).colorScheme.primary),
      title: Text(
        note.displayName,
        textDirection: paragraphDirectionOf(note.displayName),
      ),
      onTap: () => _open(context),
    );
  }
}
