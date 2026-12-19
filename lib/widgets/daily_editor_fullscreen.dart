import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/widgets/markdown_editor.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

class DailyEditorFullscreen extends StatefulWidget {
  final String date;
  final String initialContent;
  final String? diskContent;
  final EditorSave onSave;
  final EditorSave? onAutoSave;
  final Future<void> Function(String content)? onSaveCopy;

  /// The spike's way out of the app's own editor; see [MarkdownEditor].
  final VoidCallback? onOpenInTerminal;

  /// Which line of the day to open the file at; see [MarkdownEditor.revealLine].
  final int? revealLine;

  const DailyEditorFullscreen({
    super.key,
    required this.date,
    required this.initialContent,
    required this.diskContent,
    required this.onSave,
    this.onAutoSave,
    this.onSaveCopy,
    this.onOpenInTerminal,
    this.revealLine,
  });

  @override
  State<DailyEditorFullscreen> createState() => DailyEditorFullscreenState();
}

class DailyEditorFullscreenState extends State<DailyEditorFullscreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The chapters this folder's days are meant to have, read as they stand:
    // an edit in Settings reaches an open editor too, since what it says about
    // a chapter is only true of the words behind it now.
    final dayShape = context.select<ThemeProvider, DayShape>(
      (themeProvider) => themeProvider.dayShape,
    );
    return MarkdownEditor(
      initialContent: widget.initialContent,
      diskContent: widget.diskContent,
      onSave: widget.onSave,
      onAutoSave: widget.onAutoSave,
      onSaveCopy: widget.onSaveCopy,
      onOpenInTerminal: widget.onOpenInTerminal,
      revealLine: widget.revealLine,
      dayShape: dayShape,
      title: l10n.editorDailyTitle(_formatDate(widget.date)),
      hintText: l10n.editorDailyHint,
      mode: EditorMode.fullscreen,
      showHeaderButton: true,
      showCodeButton: true,
      showToggleTodo: true,
      showSaveButton: true,
      saveSuccessMessage: l10n.editorDailySaved,
    );
  }

  String _formatDate(String dateString) {
    if (dateString.length == 8) {
      final year = dateString.substring(0, 4);
      final month = dateString.substring(4, 6);
      final day = dateString.substring(6, 8);
      return '$day/$month/$year';
    }
    return dateString;
  }
}
