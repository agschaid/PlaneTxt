import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:provider/provider.dart';

/// Whether the day keeps the lines that say nothing about themselves for the
/// chapter of the notes, and reads them as prose everywhere else.
class NotesChapterTile extends StatelessWidget {
  const NotesChapterTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<ThemeProvider>(
      builder: (context, theme, _) => SwitchListTile(
        secondary: const Icon(Icons.article_outlined),
        title: Text(l10n.contentNotesInChapterTitle),
        subtitle: Text(l10n.contentNotesInChapterSubtitle),
        value: theme.notesOnlyInNotesChapter,
        onChanged: theme.setNotesOnlyInNotesChapter,
      ),
    );
  }
}
