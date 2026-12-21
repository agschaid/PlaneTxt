import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/screens/folder_notes_view.dart';
import 'package:planetxt/screens/notes_shortcuts_view.dart';
import 'package:planetxt/services/widget_service.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:provider/provider.dart';

/// The tick boxes that choose which folders are within reach.
///
/// Only folders a note stands in can be offered: the app learns of a folder from
/// the notes inside it, so a folder emptied of both notes and files has said
/// nothing about itself and cannot be ticked - which is also why a folder once
/// ticked stays on the list after its last note went, rather than disappearing
/// from a screen someone is holding.
///
/// It answers two callers with the same boxes. Settings is where the choice is
/// meant to be made; the screen the Quick Settings tile opens asks for it too,
/// because the tile opens that screen on the strength of a choice made here and a
/// person can arrive with nothing chosen - the one case in which that screen has
/// nothing else to offer.
void showNotesShortcutsPicker(BuildContext context) {
  final l10n = context.l10n;
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Consumer<NotesShortcutsProvider>(
      builder: (context, shortcuts, _) {
        // Every folder the notes name, plus any folder ticked: a folder ticked and
        // then emptied of notes stays on the list under its own name, because the
        // person ticked it, it may fill up again, and a tick box that vanishes is a
        // setting that cannot be turned off.
        final folders = foldersCounted(
            context,
            {
              ...context
                  .watch<NoteFileProvider>()
                  .noteFiles
                  .map((note) => note.folderPath),
              ...shortcuts.folders,
            }..remove(''));
        return AlertDialog(
          title: Text(l10n.shortcutsPrefsTitle),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.shortcutsPrefsHint),
                  const SizedBox(height: 8),
                  // Said here rather than where it bites: a person learns what the
                  // tile is worth from the same screen that puts notes in its
                  // reach, and the sentence has to be read before the tick, not
                  // after a note has been left open on a locked phone.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lock_open,
                        size: 16,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.shortcutsPrefsUnprotected,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context).colorScheme.outline),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final folder in folders)
                    CheckboxListTile(
                      // The whole path where a leaf would hide which of two
                      // same-named folders is being ticked.
                      title: Text(folder.path,
                          textDirection: paragraphDirectionOf(folder.path)),
                      subtitle: folder.count == 0
                          ? Text(l10n.shortcutsNoNotes)
                          : null,
                      value: shortcuts.contains(folder.path),
                      onChanged: (on) async {
                        // The notes are taken hold of before the waiting: what
                        // the shade and the lock screen will show next is decided
                        // at the moment the choice changes, and the names to show
                        // with it are already on this screen.
                        final notes =
                            context.read<NoteFileProvider>().noteFiles;
                        await shortcuts.setFolder(folder.path, on: on ?? false);
                        await WidgetService.updateWithShortcuts(notes);
                      },
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: Text(l10n.shortcutsOpenAsTile),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => const NotesShortcutsView(),
                ));
              },
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonClose),
            ),
          ],
        );
      },
    ),
  );
}
