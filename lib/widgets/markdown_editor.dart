import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:planetxt/widgets/chapter_strip.dart';
import 'package:planetxt_core/planetxt_core.dart';

enum EditorMode {
  embedded, // For use within other widgets (like DailyEditor)
  fullscreen, // For full-screen editing (like NoteEditor, DailyEditorFullscreen)
}

/// Saves [content], checked against [expected]: what the editor last knew
/// to be on disk. Throws [FileConflictException] when the file changed.
typedef EditorSave = Future<void> Function(
    String content, ExpectedContent expected);

class MarkdownEditor extends StatefulWidget {
  final String initialContent;

  /// The file's content on disk (`null`: no file yet). Saves are checked
  /// against it; when it changes while nothing local is pending, the
  /// editor reloads.
  final String? diskContent;
  final EditorSave onSave;
  final EditorSave? onAutoSave;

  /// Keeps the editor's text as a separate file when it loses a conflict
  /// ("Keep both", or a conflict found while the editor closes).
  final Future<void> Function(String content)? onSaveCopy;
  final String title;
  final String hintText;
  final EditorMode mode;
  final bool showHeaderButton;
  final bool showCodeButton;
  final bool showToggleTodo;
  final bool showSaveButton;
  final String? saveSuccessMessage;

  /// The chapters a day of this folder is meant to have. The editors of a day
  /// pass it and gain a strip of chips over the text, saying where each
  /// chapter's header stands and growing the chapters the text lost; a note
  /// has no chapters and passes nothing.
  final DayShape? dayShape;

  /// Which line of [initialContent] to open the file at: the text is brought so
  /// that the line is on screen and the caret is put at its start. Sent by a
  /// screen that knows the line it means - the backlog's tab, for the line whose
  /// row was asked about - because a file opened at its top asks the person to
  /// look for the line themselves, which is the one thing that jump was meant
  /// to spare them.
  final int? revealLine;

  /// Hands the file to a program on a terminal drawn inside the app, from a
  /// fullscreen editor's app bar: the way out for someone who opened a file in
  /// the app's editor and would rather be in the one they know. Set only where
  /// a program can be started and this file has a path to be handed over with,
  /// which a phone and a browser cannot answer to.
  ///
  /// What is pending is written before the program is started, and this editor
  /// is replaced rather than left behind: one writer of one file at a time.
  final VoidCallback? onOpenInTerminal;

  const MarkdownEditor({
    super.key,
    required this.initialContent,
    required this.diskContent,
    required this.onSave,
    this.onAutoSave,
    this.onSaveCopy,
    required this.title,
    required this.hintText,
    this.dayShape,
    this.revealLine,
    this.onOpenInTerminal,
    this.mode = EditorMode.embedded,
    this.showHeaderButton = true,
    this.showCodeButton = true,
    this.showToggleTodo = true,
    this.showSaveButton = true,
    this.saveSuccessMessage,
  });

  @override
  State<MarkdownEditor> createState() => MarkdownEditorState();
}

enum _ConflictChoice { keepMine, loadTheirs, keepBoth }

class MarkdownEditorState extends State<MarkdownEditor>
    with WidgetsBindingObserver {
  late TextEditingController _controller;

  /// The field's own place in the tree, for the one thing a screen sometimes
  /// asks of it: that a line be brought into view.
  final GlobalKey _fieldKey = GlobalKey();

  bool _hasChanges = false;
  Timer? _autoSaveTimer;
  String _savedContent = '';
  bool _autoSaveErrorShown = false;
  bool _saving = false;
  Future<void> _lastWrite = Future.value();

  /// What the file holds on disk as far as the editor knows (`null`: no
  /// file). Every save is checked against it, then moves it forward.
  String? _base;
  bool _conflictPending = false;
  bool _applyingExternal = false;

  /// The text [_direction] was worked out from.
  String? _directionText;
  TextDirection? _direction;

  /// The field's direction, from the words of its text: a text field has
  /// one for all its paragraphs, so a note written mostly in Persian reads
  /// right to left as a whole, its English headers included.
  TextDirection? get _textDirection {
    final text = _controller.text;
    if (text != _directionText) {
      _directionText = text;
      _direction = documentDirectionOf(text);
    }
    return _direction;
  }

  @override
  void initState() {
    super.initState();
    _savedContent = widget.initialContent;
    _base = widget.diskContent;
    _controller = TextEditingController(text: widget.initialContent);
    _controller.addListener(_onTextChanged);
    WidgetsBinding.instance.addObserver(this);
    final line = widget.revealLine;
    if (line != null) {
      // After the first frame: where a line stands on the screen is only known
      // once the text has been laid out.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _revealLine(line));
    }
  }

  /// Brings [line] onto the screen and puts the caret at its start.
  ///
  /// The field's scroll is its own, and `TextField` lends out neither it nor
  /// the state that reveals a position in it, so the editable below the field
  /// is looked for and asked - which is the platform's own arithmetic about
  /// wrapped lines and a right-to-left file, rather than a guess at where a
  /// line of a monospace file should be.
  ///
  /// The focus is left where it is: a screen sends a person to a line to read
  /// it or to change it, and a keyboard nobody asked for covers half of what
  /// they were sent to look at. What they arrive at is the line in front of
  /// them, with the caret waiting behind it.
  void _revealLine(int line) {
    if (!mounted) return;
    final lines = MarkdownParser.splitLines(_controller.text);
    if (lines.isEmpty) return;
    final at = line.clamp(0, lines.length - 1);
    var start = 0;
    for (var i = 0; i < at; i++) {
      start += lines[i].length + 1; // the break the split took away
    }
    _controller.selection = TextSelection.collapsed(offset: start);
    final field = _fieldKey.currentContext;
    if (field == null) return;
    _editableBelow(field)?.bringIntoView(TextPosition(offset: start));
  }

  /// The [EditableText] below [context], which for a `TextField` is one small
  /// tree down: the field builds it around its controller.
  EditableTextState? _editableBelow(BuildContext context) {
    EditableTextState? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget is EditableText && element is StatefulElement) {
        found = element.state as EditableTextState;
        return;
      }
      element.visitChildren(visit);
    }

    context.visitChildElements(visit);
    return found;
  }

  @override
  void didUpdateWidget(covariant MarkdownEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final disk = widget.diskContent;
    if (disk == oldWidget.diskContent || disk == _base) return;
    if (disk != null && disk == _savedContent) {
      _base = disk; // our own save, echoed back by the provider
      return;
    }
    // Changed outside the editor. Reload if nothing local is pending;
    // otherwise the next save detects the conflict and asks.
    final pending = _controller.text != _savedContent ||
        (_autoSaveTimer?.isActive ?? false) ||
        _conflictPending;
    if (pending) return;
    _base = disk;
    _replaceText(disk ?? '');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The OS may kill a backgrounded app before the debounce fires.
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      unawaited(_flushAutoSave());
    }
  }

  /// Run the pending autosave now instead of waiting for the debounce.
  Future<void> _flushAutoSave() {
    if (_autoSaveTimer?.isActive ?? false) {
      _autoSaveTimer!.cancel();
      return _autoSave();
    }
    return Future.value();
  }

  /// Run [save] once any write still in flight has finished: overlapping
  /// writes of one file race on its temp file and can land out of order.
  Future<void> _serialized(Future<void> Function() save) {
    final next = _lastWrite.catchError((_) {}).then((_) => save());
    _lastWrite = next;
    return next;
  }

  /// Write [content] checked against [_base], which then moves to it. The
  /// base is read when the write runs, not when it is queued.
  Future<void> _write(EditorSave save, String content) =>
      _serialized(() async {
        await save(content, ExpectedContent(_base));
        _base = content;
      });

  /// Show [text] as the saved state, without triggering an autosave.
  void _replaceText(String text) {
    final offset = _controller.selection.baseOffset.clamp(0, text.length);
    _applyingExternal = true;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
    _applyingExternal = false;
    _savedContent = text;
    _hasChanges = false;
  }

  /// Write the headers of the chapters this text lost, as the shape trusts
  /// them: the text on screen only, which becomes a pending edit like one
  /// typed by hand. The day is then written by the editor's own rules, after
  /// the person has seen in the chips what grew.
  void _growChapters(DayRepair grown) {
    final offset =
        _controller.selection.baseOffset.clamp(0, grown.content.length);
    _controller.value = TextEditingValue(
      text: grown.content,
      selection: TextSelection.collapsed(offset: offset),
    );
    if (!mounted) return;
    final l10n = context.l10n;
    final names =
        grown.added.map((chapter) => chapterTitle(chapter, l10n)).join(', ');
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.chaptersFixed(names))));
  }

  void _onTextChanged() {
    if (_applyingExternal) return;
    setState(() {
      _hasChanges = _controller.text != _savedContent;
    });

    // Cancel previous timer
    _autoSaveTimer?.cancel();

    // Start new timer for autosave
    _autoSaveTimer = Timer(const Duration(milliseconds: 500), _autoSave);
  }

  Future<void> _autoSave() async {
    final onAutoSave = widget.onAutoSave;
    if (onAutoSave == null || !_hasChanges || _conflictPending) return;
    await _persist(onAutoSave, _controller.text, isAutoSave: true);
  }

  /// Save [content]; returns whether it reached the disk. A conflict asks
  /// the user what to keep instead of overwriting the other version.
  Future<bool> _persist(
    EditorSave save,
    String content, {
    required bool isAutoSave,
  }) async {
    try {
      await _write(save, content);
    } on FileConflictException catch (e) {
      if (mounted) await _resolveConflict(e.diskContent);
      return false;
    } catch (e) {
      // Keep _hasChanges true so the Save button stays visible and the
      // content isn't considered persisted.
      if (mounted && !(isAutoSave && _autoSaveErrorShown)) {
        if (isAutoSave) _autoSaveErrorShown = true;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAutoSave
                ? context.l10n.editorAutosaveFailed(e.toString())
                : context.l10n.editorSaveFailed(e.toString())),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
      return false;
    }
    if (isAutoSave) _autoSaveErrorShown = false;
    if (!mounted) return true;
    setState(() {
      _savedContent = content;
      // The user may have kept typing while the save was in flight.
      _hasChanges = _controller.text != _savedContent;
    });
    return true;
  }

  /// The file changed on disk since the editor last saw it ([theirs] is
  /// its new content, `null` if deleted). Ask which version to keep.
  Future<void> _resolveConflict(String? theirs) async {
    if (_conflictPending) return; // already asking; it uses the latest text
    _conflictPending = true;
    _autoSaveTimer?.cancel();
    final choice = await showDialog<_ConflictChoice>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ConflictDialog(
        deleted: theirs == null,
        canKeepBoth: widget.onSaveCopy != null,
      ),
    );
    _conflictPending = false;
    if (!mounted || choice == null) return; // undecided: ask again on save

    final mine = _controller.text;
    switch (choice) {
      case _ConflictChoice.keepMine:
        _base = theirs; // overwrite what is there now, knowingly
        await _persist(widget.onAutoSave ?? widget.onSave, mine,
            isAutoSave: false);
      case _ConflictChoice.keepBoth:
        try {
          await widget.onSaveCopy!(mine);
        } catch (e) {
          Log.e('❌ MarkdownEditor: Could not save conflict copy', error: e);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(context.l10n.editorSaveCopyFailed(e.toString())),
              backgroundColor: Theme.of(context).colorScheme.error,
            ));
          }
          return; // keep the text in the editor rather than lose it
        }
        if (mounted) setState(() => _loadTheirs(theirs));
      case _ConflictChoice.loadTheirs:
        setState(() => _loadTheirs(theirs));
    }
  }

  void _loadTheirs(String? theirs) {
    _base = theirs;
    _replaceText(theirs ?? '');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoSaveTimer?.cancel();
    final onAutoSave = widget.onAutoSave;
    final onSaveCopy = widget.onSaveCopy;
    final content = _controller.text;
    if (onAutoSave != null && content != _savedContent) {
      // Leaving right after typing (back gesture, app switch): the debounced
      // autosave will never run, so persist the last keystrokes now.
      unawaited(_write(onAutoSave, content).catchError((Object e) async {
        if (e is FileConflictException && onSaveCopy != null) {
          // Nobody left to ask: keep this version as a copy.
          try {
            await onSaveCopy(content);
          } catch (copyError) {
            Log.e('❌ MarkdownEditor: Could not save conflict copy',
                error: copyError);
          }
        } else {
          Log.e('❌ MarkdownEditor: Save on close failed', error: e);
        }
      }));
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editorContent = Column(
      children: [
        // Toolbar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => _insertText('**', '**'),
                icon: const Icon(Icons.format_bold),
                tooltip: l10n.editorBold,
              ),
              IconButton(
                onPressed: () => _insertText('*', '*'),
                icon: const Icon(Icons.format_italic),
                tooltip: l10n.editorItalic,
              ),
              if (widget.showHeaderButton)
                IconButton(
                  onPressed: () => _insertLinePrefix('# '),
                  icon: const Icon(Icons.title),
                  tooltip: l10n.editorHeader,
                ),
              IconButton(
                onPressed: () => _insertLinePrefix('- '),
                icon: const Icon(Icons.format_list_bulleted),
                tooltip: l10n.editorBulletList,
              ),
              IconButton(
                onPressed: () => _insertLinePrefix('1. '),
                icon: const Icon(Icons.format_list_numbered),
                tooltip: l10n.editorNumberedList,
              ),
              if (widget.showToggleTodo)
                IconButton(
                  onPressed: _toggleTodo,
                  icon: const Icon(Icons.check_box),
                  tooltip: l10n.editorToggleTodo,
                )
              else
                IconButton(
                  onPressed: () => _insertLinePrefix('- [ ] '),
                  icon: const Icon(Icons.check_box_outline_blank),
                  tooltip: l10n.editorTodoItem,
                ),
              IconButton(
                onPressed: _showDateTimeDialog,
                icon: const Icon(Icons.access_time),
                tooltip: l10n.editorInsertTime,
              ),
              const Spacer(),
              if (widget.showCodeButton)
                IconButton(
                  onPressed: () => _insertText('`', '`'),
                  icon: const Icon(Icons.code),
                  tooltip: l10n.editorCode,
                ),
              if (widget.showSaveButton &&
                  widget.mode == EditorMode.embedded &&
                  _hasChanges)
                TextButton(
                  onPressed: _saveContent,
                  child: Text(l10n.commonSave),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        if (widget.dayShape != null)
          ChapterStrip(
            shape: widget.dayShape!,
            controller: _controller,
            onFix: _growChapters,
          ),

        // Text editor
        Expanded(
          child: TextField(
            key: _fieldKey,
            controller: _controller,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            textDirection: _textDirection,
            decoration: InputDecoration(
              hintText: widget.hintText,
              border: const OutlineInputBorder(),
            ),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 14,
            ),
            inputFormatters: [
              _MarkdownInputFormatter(),
            ],
          ),
        ),
      ],
    );

    if (widget.mode == EditorMode.fullscreen) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          actions: [
            if (widget.onOpenInTerminal != null)
              IconButton(
                onPressed: () async {
                  // Nothing of ours may still be on its way to the file when
                  // another program is handed it: what is pending goes first,
                  // and this editor is replaced rather than left behind, so
                  // the editor in the terminal is the only one writing.
                  await _flushAutoSave();
                  if (!mounted) return;
                  widget.onOpenInTerminal!();
                },
                icon: const Icon(Icons.terminal),
                tooltip: l10n.terminalOpenTooltip,
              ),
            if (_hasChanges)
              TextButton(
                onPressed: _saveContent,
                child: Text(l10n.commonSave),
              ),
          ],
        ),
        body: editorContent,
      );
    } else {
      return editorContent;
    }
  }

  /// The cursor, or the end of the text if the field was never focused.
  TextSelection get _selectionOrEnd => _controller.selection.isValid
      ? _controller.selection
      : TextSelection.collapsed(offset: _controller.text.length);

  /// Wrap the selection in [prefix] and [suffix]. With nothing selected,
  /// the cursor lands between them, ready to type.
  void _insertText(String prefix, [String suffix = '']) {
    final text = _controller.text;
    final selection = _selectionOrEnd;
    final selected = selection.textInside(text);
    _controller.value = TextEditingValue(
      text: text.replaceRange(
          selection.start, selection.end, '$prefix$selected$suffix'),
      selection: TextSelection.collapsed(
        offset: selection.start +
            prefix.length +
            (selection.isCollapsed ? 0 : selected.length + suffix.length),
      ),
    );
  }

  /// Start the cursor's line with [prefix]: a header or list marker only
  /// means something at the start of a line.
  void _insertLinePrefix(String prefix) {
    final text = _controller.text;
    final selection = _selectionOrEnd;
    final lineStart = selection.start == 0
        ? 0
        : text.lastIndexOf('\n', selection.start - 1) + 1;
    _controller.value = TextEditingValue(
      text: text.replaceRange(lineStart, lineStart, prefix),
      selection: TextSelection.collapsed(offset: selection.end + prefix.length),
    );
  }

  Future<void> _saveContent() async {
    if (_saving) return;
    _saving = true;
    final bool saved;
    try {
      saved = await _persist(widget.onSave, _controller.text,
          isAutoSave: false);
    } finally {
      _saving = false;
    }
    if (!saved || !mounted) return;
    if (widget.mode == EditorMode.fullscreen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                widget.saveSuccessMessage ?? context.l10n.editorContentSaved)),
      );
    }
  }

  void _toggleTodo() {
    final text = _controller.text;
    final selection = _controller.selection;

    if (!selection.isValid) return;

    // Find the current line
    final lines = text.split('\n');
    int currentLine = 0;
    int currentPosition = 0;

    for (int i = 0; i < lines.length; i++) {
      final lineLength = lines[i].length + 1; // +1 for newline
      if (currentPosition + lineLength > selection.start) {
        currentLine = i;
        break;
      }
      currentPosition += lineLength;
    }

    if (currentLine >= lines.length) return;

    final currentLineText = lines[currentLine];

    // Check if this line has a todo checkbox
    final todoMatch = RegExp(r'^(\s*[-*+]\s*)\[\s*([xX\s])\s*\]\s*(.*)$')
        .firstMatch(currentLineText);

    if (todoMatch != null) {
      // Toggle the checkbox
      final prefix = todoMatch.group(1)!;
      final isChecked = todoMatch.group(2)!.toLowerCase() == 'x';
      final content = todoMatch.group(3)!;

      final newCheckbox = isChecked ? '[ ]' : '[x]';
      final newLine = '$prefix$newCheckbox $content';

      // Replace the line
      lines[currentLine] = newLine;
      final newText = lines.join('\n');

      // Calculate new cursor position
      final newCursorPosition = currentPosition + newLine.length;

      _controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPosition),
      );
    } else {
      // If no todo checkbox, insert a new todo item
      final indentMatch = RegExp(r'^(\s*)').firstMatch(currentLineText);
      final indent = indentMatch?.group(1) ?? '';
      final newTodo = '$indent- [ ] ';

      // Insert at the beginning of the line
      final newLine = newTodo + currentLineText.trim();
      lines[currentLine] = newLine;
      final newText = lines.join('\n');

      // Calculate new cursor position
      final newCursorPosition = currentPosition + newTodo.length;

      _controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPosition),
      );
    }
  }

  String _formatTime24Hour(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _showDateTimeDialog() {
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(context.l10n.editorInsertTime),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.editorSelectTime),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final TimeOfDay? picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                      builder: (context, child) {
                        return MediaQuery(
                          data: MediaQuery.of(context)
                              .copyWith(alwaysUse24HourFormat: true),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setState(() {
                        selectedTime = picked;
                      });
                    }
                  },
                  icon: const Icon(Icons.access_time),
                  label: Text(_formatTime24Hour(selectedTime)),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.preview, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.editorTimePreview(
                          '@${_formatTime24Hour(selectedTime)}'),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.commonCancel),
            ),
            ElevatedButton(
              onPressed: () {
                final timeStr = _formatTime24Hour(selectedTime);
                _insertText('@$timeStr ');
                Navigator.of(context).pop();
              },
              child: Text(context.l10n.editorInsert),
            ),
          ],
        ),
      ),
    );
  }
}

/// Continues lists on Enter: a new line after a list item starts with the
/// same marker (a todo always starts unchecked, a numbered item counts up),
/// and Enter on an empty item ends the list instead.
class _MarkdownInputFormatter extends TextInputFormatter {
  static final RegExp _todoItem =
      RegExp(r'^(\s*)([-*+])\s*\[\s*[xX\s]\s*\]\s*(.*)$');
  // `- @14:05 Dentist` and `- @ Birthday`: the hour is there or not, the
  // marker to continue with is the same either way.
  static final RegExp _eventItem =
      RegExp(r'^(\s*)([-*+]\s+@(?:\d{1,2}:\d{2})?\s+)(.*)$');
  static final RegExp _numberedItem = RegExp(r'^(\s*)(\d+)([.)]\s+)(.*)$');
  static final RegExp _bulletItem = RegExp(r'^(\s*)([-*+]\s+)(.*)$');

  /// The marker that continues the list item [line] starts, and that
  /// item's content; null if [line] is no list item.
  static ({String next, String content})? _listItem(String line) {
    var m = _todoItem.firstMatch(line);
    if (m != null) return (next: '${m[1]}${m[2]} [ ] ', content: m[3]!);
    m = _eventItem.firstMatch(line);
    if (m != null) return (next: '${m[1]}${m[2]}', content: m[3]!);
    m = _numberedItem.firstMatch(line);
    if (m != null) {
      return (
        next: '${m[1]}${int.parse(m[2]!) + 1}${m[3]}',
        content: m[4]!,
      );
    }
    m = _bulletItem.firstMatch(line);
    if (m != null) return (next: '${m[1]}${m[2]}', content: m[3]!);
    return null;
  }

  /// How far a body stands past the item it belongs to.
  ///
  /// Four is not a style: four spaces is what `MarkdownParser` reads as the
  /// description of the item above it, and what `dedent` hands the renderer as
  /// prose rather than as a monospaced code block. The indentation written here
  /// is what a body is made of, not something to look at.
  static const _bodyIndent = '    ';

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final selection = oldValue.selection;
    if (!selection.isValid) return newValue;
    final text = oldValue.text;
    // Only Enter or a space typed at the cursor; a pasted block is left as it
    // is, indentation, markers and all.
    if (newValue.text == text.replaceRange(selection.start, selection.end, '\n')) {
      return _entered(oldValue, newValue);
    }
    if (newValue.text ==
        text.replaceRange(selection.start, selection.end, ' ')) {
      return _spaced(oldValue, newValue);
    }
    return newValue;
  }

  /// Enter at the cursor of [text], which the caller has already checked leaves
  /// [newValue] with a line break where the selection stood.
  TextEditingValue _entered(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = oldValue.text;
    final selection = oldValue.selection;
    final lineStart = _lineStart(text, selection.start);
    final line = text.substring(lineStart, selection.start);
    final lineEnd = _lineEnd(text, selection.end);
    // Whatever stands after the cursor on this line: a line whose end is really
    // somewhere further right is a line being split, not one being finished, and
    // the rules below are about finishing one.
    final tail = text.substring(selection.end, lineEnd);
    final item = _listItem(line);

    if (item == null) {
      // Not a list item, so a plain line - and a plain line that is indented is
      // a line of a body, which wants to stay a body. The line carries its own
      // indentation rather than a fixed four because a body under an indented
      // item is indented further than that, and four typed once is worth more
      // than four typed at the margin by accident.
      //
      // An empty indented line carries it too, which is where a body and a list
      // part company on purpose: a blank line inside a body is the paragraph
      // break the person left there, while an empty list item below is nothing at
      // all. So Enter never leaves a body - the delete key does, and a space held
      // down costs one keystroke either way.
      final indent = line.substring(0, line.length - line.trimLeft().length);
      if (indent.isEmpty) return newValue;
      final carried = '\n$indent';
      return TextEditingValue(
        text: text.replaceRange(selection.start, selection.end, carried),
        selection:
            TextSelection.collapsed(offset: selection.start + carried.length),
      );
    }

    if (item.content.trim().isEmpty && tail.trim().isEmpty) {
      // Enter on an empty item: drop its marker, the list ends here.
      return TextEditingValue(
        text: text.replaceRange(lineStart, selection.end, ''),
        selection: TextSelection.collapsed(offset: lineStart),
      );
    }

    final inserted = '\n${item.next}';
    return TextEditingValue(
      text: text.replaceRange(selection.start, selection.end, inserted),
      selection:
          TextSelection.collapsed(offset: selection.start + inserted.length),
    );
  }

  /// A space typed at the cursor of [text].
  ///
  /// The keystroke that means a description rather than a second item: Enter
  /// under a todo leaves its marker on the line, and a person who does not want
  /// another todo types a space. That space is the whole instruction, so it is
  /// spent on it - the marker and the space together become the body's
  /// indentation, not a marker with a fifth space after it.
  ///
  /// Nothing is remembered to answer this: the line says it. A line that is a
  /// marker with its trailing space and nothing else on it, a cursor at its end
  /// and a space being typed, is the same situation whatever came before - the
  /// marker Enter left, one typed out by hand a moment ago, or a marker that came
  /// from the file. Any of those false and the formatter keeps its hands off,
  /// which includes a marker still without its trailing space: that space is
  /// being typed now, and a person writing a todo by hand must be allowed to.
  TextEditingValue _spaced(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = oldValue.text;
    final selection = oldValue.selection;
    // A space arriving with a composition open - before it or on it, which is
    // how Android's keyboard sends one while a word is still being put together
    // - means a word, not the start of a block. Since the only change is this
    // one character, a composition here can only be about the space itself or
    // about a word the cursor has not left yet; neither is an instruction, and a
    // substitution would eat a keystroke nobody could undo afterwards.
    if (newValue.composing.isValid || oldValue.composing.isValid) {
      return newValue;
    }
    final lineStart = _lineStart(text, selection.start);
    final line = text.substring(lineStart, selection.start);
    final item = _listItem(line);
    if (item == null || item.content.trim().isNotEmpty) return newValue;
    // A marker with its trailing space, which is what a carried one is: `- [ ]`
    // without it is a person writing a marker with this very space, and taking it
    // away from them is a todo that cannot be typed. The space that arrives after
    // `- [ ] ` is the second one, and a second one means something else.
    if (!line.endsWith(' ')) return newValue;
    // The cursor has to stand at the line's end: a bare marker with its text
    // still after the cursor is an item being edited, and its marker is wanted.
    final tail = text.substring(selection.end, _lineEnd(text, selection.end));
    if (tail.trim().isNotEmpty) return newValue;

    final indent = line.substring(0, line.length - line.trimLeft().length);
    // The marker goes and the body's indentation comes in; the space that asked
    // for it is spent on the asking and does not come back as a fifth one.
    final written = '$indent$_bodyIndent';
    return TextEditingValue(
      text: text.replaceRange(lineStart, selection.end, written),
      selection: TextSelection.collapsed(offset: lineStart + written.length),
    );
  }

  static int _lineStart(String text, int at) =>
      at == 0 ? 0 : text.lastIndexOf('\n', at - 1) + 1;

  static int _lineEnd(String text, int at) {
    final nextBreak = text.indexOf('\n', at);
    return nextBreak < 0 ? text.length : nextBreak;
  }
}

class _ConflictDialog extends StatelessWidget {
  final bool deleted;
  final bool canKeepBoth;

  const _ConflictDialog({required this.deleted, required this.canKeepBoth});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final what =
        deleted ? l10n.editorConflictDeleted : l10n.editorConflictChanged;
    return AlertDialog(
      title: Text(l10n.editorConflictTitle),
      content: Text(
          canKeepBoth ? '$what\n\n${l10n.editorConflictKeepBothHint}' : what),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(_ConflictChoice.loadTheirs),
          child: Text(deleted
              ? l10n.editorConflictDiscardMine
              : l10n.editorConflictLoadTheirs),
        ),
        if (canKeepBoth)
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_ConflictChoice.keepBoth),
            child: Text(l10n.editorConflictKeepBoth),
          ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ConflictChoice.keepMine),
          child: Text(deleted
              ? l10n.editorConflictRecreateWithMine
              : l10n.editorConflictKeepMine),
        ),
      ],
    );
  }
}
