import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/screens/notes_shortcuts_picker.dart';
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
          onTap: () => showNotesShortcutsPicker(context),
        );
      },
    );
  }
}
