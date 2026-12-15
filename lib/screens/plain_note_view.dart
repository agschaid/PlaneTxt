import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// The screen for a plain text file the notes folder asked for - see
/// [TextInclude]. Such a file is the folder's to keep, not the app's to
/// change: no editor opens on it, no markdown rendering, nothing saved
/// back. Its text stands as it is on disk, which is the whole point for a
/// mindmap dump whose indentation carries its meaning.
class PlainNoteView extends StatelessWidget {
  final NoteFile note;
  final VoidCallback onShare;

  const PlainNoteView({
    super.key,
    required this.note,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          note.displayName,
          textDirection: paragraphDirectionOf(note.displayName),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: l10n.commonShare,
            onPressed: onShare,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note.folderPath.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    note.folderPath,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l10n.notesPlainReadonly,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ),
              SelectableText(
                // A tab is no wider than a space to Flutter's text layout:
                // the indentation of a mindmap dump would vanish. In a
                // monospaced font four spaces keep the columns the file's
                // own program drew.
                note.content.replaceAll('\t', '    '),
                textDirection: paragraphDirectionOf(note.content),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
