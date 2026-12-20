import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/screens/folder_notes_view.dart';
import 'package:planetxt/screens/notes_shortcuts_view.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:provider/provider.dart';

/// The row that says which folders are within reach, and the ticking of them.
///
/// What is on the row is the answer rather than the setting - the folders by
/// name - because a person comes here to see whether today's context is among
/// them, not to find out that a list of folders exists.
class NotesShortcutsTile extends StatelessWidget {
  const NotesShortcutsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<NotesShortcutsProvider>(
      builder: (context, shortcuts, _) {
        final names = shortcuts.folders.map((p) => p.split('/').last);
        return ListTile(
          leading: const Icon(Icons.bookmarks_outlined),
          title: Text(l10n.shortcutsPrefsTitle),
          subtitle: Text(
              names.isEmpty ? l10n.shortcutsPrefsNone : names.join(' · '),
              textDirection: paragraphDirectionOf(names.join(' · '))),
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () => _showPicker(context),
        );
      },
    );
  }

  /// The folders the notes folder holds, ticked or not.
  ///
  /// Only folders a note stands in can be offered: the app learns of a folder
  /// from the notes inside it, so a folder emptied of both notes and files has
  /// said nothing about itself and cannot be ticked - which is also why a folder
  /// once ticked stays on the list after its last note went, rather than
  /// disappearing from a screen someone is holding.
  void _showPicker(BuildContext context) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Consumer<NotesShortcutsProvider>(
        builder: (context, shortcuts, _) {
          // Every folder the notes name, plus any folder ticked: a folder ticked
          // and then emptied of notes stays on the list under its own name, because
          // the person ticked it, it may fill up again, and a tick box that vanishes
          // is a setting that cannot be turned off.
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
                        onChanged: (on) =>
                            shortcuts.setFolder(folder.path, on: on ?? false),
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
}
