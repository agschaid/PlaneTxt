import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:planetxt/widgets/auto_direction.dart';
import 'package:planetxt/widgets/inline_markdown.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// One note, rendered and read, with nothing to write it back with.
///
/// The editing screen a note opens into from the notes list is a text field
/// with a toolbar and a save; this is the same text with none of that, for the
/// places the app is a reader - the folder the Quick Settings tile opens
/// ([FolderNotesView]) being the one. A markdown note of the app's own is
/// rendered, which is how the app shows its markdown everywhere a person is
/// reading rather than typing; a plain text file is not this screen's to show,
/// and keeps [PlainNoteView], where its indentation survives.
class NoteReaderView extends StatelessWidget {
  final NoteFile note;
  final VoidCallback onShare;

  /// What the screen says about being read rather than written, in the words
  /// of whoever opened it: the folder reader and the notes list would not say
  /// quite the same sentence.
  final String readOnlyHint;

  const NoteReaderView({
    super.key,
    required this.note,
    required this.onShare,
    required this.readOnlyHint,
  });

  @override
  Widget build(BuildContext context) {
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
            tooltip: context.l10n.commonShare,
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
                _Caption(text: note.folderPath, theme: theme),
              _Caption(text: readOnlyHint, theme: theme),
              AutoDirection(
                text: note.content,
                child: MarkdownBody(
                  data: note.content,
                  selectable: true,
                  onTapLink: (text, href, title) =>
                      openMarkdownLink(context, href),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line above the note that is not part of it: where it stands, and what may
/// be done to it here.
class _Caption extends StatelessWidget {
  final String text;
  final ThemeData theme;

  const _Caption({required this.text, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        textDirection: paragraphDirectionOf(text),
        style:
            theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
      ),
    );
  }
}
