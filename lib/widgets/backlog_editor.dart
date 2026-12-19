import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/widgets/markdown_editor.dart';

/// The whole backlog file in the editor, for the edits that are not one line
/// at a time: a chapter to organise the pile by, a paragraph to untangle, a
/// line to rewrite rather than mark.
///
/// The tab's own actions write one line each and keep everything else as it
/// stands; this is the door to the file itself, which is a Markdown file like
/// any other and can be edited outside the app as freely.
class BacklogEditor extends StatelessWidget {
  /// The file as the last read had it, and as every save leaves it.
  final String content;
  final EditorSave onSave;
  final EditorSave? onAutoSave;
  final Future<void> Function(String content)? onSaveCopy;

  /// A line of the file to open at, for the door opened from a row of the tab:
  /// the person was looking at that line, and the file opens with it in front of
  /// them rather than at its top. See [MarkdownEditor.revealLine].
  final int? revealLine;

  /// The machine's own program, where there is one: see
  /// [MarkdownEditor.onOpenInTerminal].
  final VoidCallback? onOpenInTerminal;

  const BacklogEditor({
    super.key,
    required this.content,
    required this.onSave,
    this.onAutoSave,
    this.onSaveCopy,
    this.revealLine,
    this.onOpenInTerminal,
  });

  @override
  Widget build(BuildContext context) {
    return MarkdownEditor(
      initialContent: content,
      diskContent: content,
      onSave: onSave,
      onAutoSave: onAutoSave,
      onSaveCopy: onSaveCopy,
      revealLine: revealLine,
      onOpenInTerminal: onOpenInTerminal,
      title: context.l10n.mainNavBacklog,
      hintText: context.l10n.backlogEditorHint,
      mode: EditorMode.fullscreen,
      showHeaderButton: true,
      showCodeButton: true,
      showToggleTodo: true,
      showSaveButton: true,
      saveSuccessMessage: context.l10n.backlogEditorSaved,
    );
  }
}
