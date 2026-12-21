import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/screens/folder_notes_view.dart';
import 'package:planetxt/screens/notes_shortcuts_picker.dart';
import 'package:provider/provider.dart';

/// The folders chosen to be within reach, as one folder.
///
/// This is what the Quick Settings tile opens, and the shape is deliberate: the
/// chosen folders lie side by side here as though they had been linked into a
/// folder of their own, so the screen is walked like any other folder and the
/// person chooses their context with a tap rather than by pulling the shade
/// again. A folder's row opens [FolderNotesView] on it, which reads and does not
/// write - the tile means reading, and nothing past this screen offers a save.
///
/// The folders are paths under the one notes folder, so the choice never asks
/// for a second storage folder and never has to: the app holds the tree already.
class NotesShortcutsView extends StatelessWidget {
  const NotesShortcutsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final chosen = context.watch<NotesShortcutsProvider>().folders;
    final folders = foldersCounted(context, chosen);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shortcutsScreenTitle),
        actions: [
          // Where the choice is put right, from the screen that depends on it.
          IconButton(
            icon: const Icon(Icons.checklist),
            tooltip: l10n.shortcutsChooseFolders,
            onPressed: () => showNotesShortcutsPicker(context),
          ),
        ],
      ),
      body: SafeArea(
        child: folders.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        // Says what is missing; the button below is what to do
                        // about it, so a person arriving from the shade is not
                        // left to find Settings by themselves.
                        l10n.shortcutsScreenEmpty,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.outline),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        icon: const Icon(Icons.checklist),
                        label: Text(l10n.shortcutsChooseFolders),
                        onPressed: () => showNotesShortcutsPicker(context),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                itemCount: folders.length,
                itemBuilder: (context, index) =>
                    NotesFolderRow(folder: folders[index]),
              ),
      ),
    );
  }
}
