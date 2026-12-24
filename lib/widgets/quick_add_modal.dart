import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

enum QuickAddType {
  event,
  todo,
  log,

  /// A new note rather than a line of the day (shared text only).
  note,
}

/// Insert the quick-add [line] of [type] into the day's [content], in the
/// section [theme]'s header patterns point to.
String insertQuickAdd(
        String content, String line, QuickAddType type, ThemeProvider theme) =>
    switch (type) {
      QuickAddType.event => DailyContentHelper.insertAfterLastEvent(
          content, line, theme.eventHeaderRegex),
      QuickAddType.todo => DailyContentHelper.insertAfterLastTodo(
          content, line, theme.todoHeaderRegex),
      // The chapter is chosen here and what the line is stays on the line: a
      // quick add writes `- @HH:MM <text>`, or `- ! <text>` when asked for no
      // hour. Either way it lands in the logs chapter, which is where a thing
      // that happened is kept; a line that says what it is does not need the
      // chapter to be understood, which an unmarked one does.
      QuickAddType.log => DailyContentHelper.insertAtEndOfSection(
          content, line, theme.logHeaderRegex),
      QuickAddType.note =>
        throw ArgumentError('A note is not a line of the day'),
    };

/// Ask for one line of the day named [dateString] and write it where [type]
/// points: the same dialogue the day's own `+` opens, from anywhere that has a
/// context and knows the day.
///
/// It lives beside the dialogue rather than in the day's view because two
/// screens ask for it - the day's header, and a start-up that arrived meaning
/// to write a log or a todo - and the wiring of the save (the theme's chapter
/// patterns, the file as it is when saving rather than as it was when the
/// dialogue opened, the template and shape a missing file is grown from) is not
/// a thing to say twice.
///
/// [onReadError] is asked of the caller because what it means to have failed to
/// read the day is known by the screen that was looking at it; where there is
/// no such screen, the person is told the save failed, in the day's own words.
Future<void> showDayQuickAdd(
  BuildContext context, {
  required DailyFileProvider dailyFileProvider,
  required String dateString,
  required DateTime day,
  required QuickAddType type,
  void Function(BuildContext context, Object error)? onReadError,
}) async {
  final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  void failed(Object error) {
    Log.e('❌ QuickAddModal: Cannot write the day', error: error);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.calendarSaveFailed('$error')),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  // Fail before the person types anything: a day that cannot be read would
  // answer a save by overwriting the file with the template.
  try {
    await dailyFileProvider.ensureDailyFileLoaded(dateString);
  } catch (e) {
    if (context.mounted) {
      if (onReadError != null) {
        onReadError(context, e);
      } else {
        failed(e);
      }
    }
    return;
  }

  if (!context.mounted) return;
  showDialog(
    context: context,
    // The save below uses the caller's context: the dialogue's own one
    // unmounts as soon as it pops.
    builder: (dialogContext) => QuickAddModal(
      selectedDate: day,
      initialType: type,
      onAdd: (content, addType) {
        // Applied to the file as it is when saving, not as it was when the
        // dialogue opened: a sync landing meanwhile is kept.
        dailyFileProvider
            .updateDailyFile(
                dateString,
                (current) =>
                    insertQuickAdd(current, content, addType, themeProvider),
                template: themeProvider.dailyTemplate,
                shape: themeProvider.dayShape)
            .catchError((Object e) {
          if (context.mounted) failed(e);
          return null; // the repair it never came to: the save itself failed
        });
      },
    ),
  );
}

class QuickAddModal extends StatefulWidget {
  final DateTime selectedDate;
  final Function(String content, QuickAddType type) onAdd;

  /// Prefilled title, e.g. text shared from another app.
  final String initialText;
  final QuickAddType initialType;

  /// When set, a "Note" choice calls it with the title as the note's name,
  /// instead of [onAdd].
  final void Function(String name)? onAddNote;

  const QuickAddModal({
    super.key,
    required this.selectedDate,
    required this.onAdd,
    this.initialText = '',
    this.initialType = QuickAddType.event,
    this.onAddNote,
  });

  @override
  State<QuickAddModal> createState() => _QuickAddModalState();
}

class _QuickAddModalState extends State<QuickAddModal> {
  late QuickAddType _selectedType = widget.initialType;
  late final TextEditingController _titleController =
      TextEditingController(text: widget.initialText);
  DateTime _selectedDateTime = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  /// Whether the event is to run the whole day, in which case the hour chosen
  /// below is no part of it.
  bool _allDay = false;

  /// Whether a log is to carry the hour it was added at. On by default: a log
  /// has always been stamped with the hour of the add, and the hour is what
  /// lets the day list the thing at all - see [_addItem].
  bool _logWithHour = true;

  @override
  void initState() {
    super.initState();
    // Set default time to next hour on the selected date
    final now = DateTime.now();
    _selectedDateTime = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
      now.hour + 1,
      0, // Start of the hour
    );
    _selectedTime = TimeOfDay.fromDateTime(_selectedDateTime);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _formatTime24Hour(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 400),
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Icon(Icons.add_circle_outline, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.quickAddTitle,
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          l10n.quickAddAddingTo(
                              DateFormat.yMMMd(l10n.dateLocale)
                                  .format(widget.selectedDate)),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Type selection
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<QuickAddType>(
                  // Labels only with four choices: icons would not fit.
                  showSelectedIcon: widget.onAddNote == null,
                  segments: [
                    ButtonSegment<QuickAddType>(
                      value: QuickAddType.event,
                      label: Text(l10n.quickAddEvent),
                      icon: widget.onAddNote == null
                          ? const Icon(Icons.event)
                          : null,
                    ),
                    ButtonSegment<QuickAddType>(
                      value: QuickAddType.todo,
                      label: Text(l10n.quickAddTodo),
                      icon: widget.onAddNote == null
                          ? const Icon(Icons.check_box_outlined)
                          : null,
                    ),
                    ButtonSegment<QuickAddType>(
                      value: QuickAddType.log,
                      label: Text(l10n.quickAddLog),
                      icon: widget.onAddNote == null
                          ? const Icon(Icons.note)
                          : null,
                    ),
                    if (widget.onAddNote != null)
                      ButtonSegment<QuickAddType>(
                        value: QuickAddType.note,
                        label: Text(l10n.quickAddNote),
                      ),
                  ],
                  selected: {_selectedType},
                  onSelectionChanged: (Set<QuickAddType> selection) {
                    setState(() {
                      _selectedType = selection.first;
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Title input
              // In the direction of what is typed: right to left for Persian.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _titleController,
                builder: (context, value, _) => TextField(
                  controller: _titleController,
                  textDirection: paragraphDirectionOf(value.text),
                  decoration: InputDecoration(
                    hintText: l10n.quickAddTitleHint,
                    border: const OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
              ),
              const SizedBox(height: 12),

              // Time selection (only for events)
              if (_selectedType == QuickAddType.event) ...[
                CheckboxListTile(
                  value: _allDay,
                  onChanged: (value) =>
                      setState(() => _allDay = value ?? false),
                  title: Text(l10n.quickAddAllDay),
                  controlAffinity: ListTileControlAffinity.leading,
                  // The dialog gives the row its own padding.
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    // An event that runs the whole day is written without an
                    // hour, so the chosen one is no longer asked for.
                    onPressed: _allDay ? null : _selectTime,
                    icon: const Icon(Icons.access_time),
                    label: Text(_formatTime24Hour(_selectedTime)),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // The hour of a log (only for logs), and only whether it is wanted
              // at all: which hour is never asked, it is the one on the clock
              // when the line is written.
              if (_selectedType == QuickAddType.log) ...[
                CheckboxListTile(
                  value: _logWithHour,
                  onChanged: (value) =>
                      setState(() => _logWithHour = value ?? true),
                  title: Text(l10n.quickAddLogWithHour),
                  controlAffinity: ListTileControlAffinity.leading,
                  // The dialog gives the row its own padding.
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
                const SizedBox(height: 12),
              ],

              // Add button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: Text(switch (_selectedType) {
                    QuickAddType.event => l10n.quickAddAddEvent,
                    QuickAddType.todo => l10n.quickAddAddTodo,
                    QuickAddType.log => l10n.quickAddAddLog,
                    QuickAddType.note => l10n.quickAddSaveNote,
                  }),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _selectedDateTime = DateTime(
          widget.selectedDate.year,
          widget.selectedDate.month,
          widget.selectedDate.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  void _addItem() {
    // Read before the dialog pops: its context goes with it.
    final l10n = context.l10n;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.quickAddTitleRequired)),
      );
      return;
    }

    String content;
    if (_selectedType == QuickAddType.note) {
      widget.onAddNote!(title);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.quickAddNoteSaved)));
      return;
    } else if (_selectedType == QuickAddType.event) {
      // A whole-day event says so by the space after its `@`, and nothing more.
      content = _allDay //
          ? '- @ $title'
          : '- @${_formatTime24Hour(_selectedTime)} $title';
    } else if (_selectedType == QuickAddType.log) {
      // A thing that happened, at the hour it happened at - the hour on the
      // clock as the line is written, never a question asked of someone in the
      // middle of writing something down. The `@` is what the reader of a day
      // calls an hour, so the line joins the day's events while sitting in the
      // logs chapter of the file: the file keeps a log, the screen shows an
      // agenda, and both are true of the same line. A log without the hour says
      // it is one with `!`, which is the mark for a thing that happened whose
      // hour nobody wrote down; the day leaves it in the logs list, where an
      // hour no one stamps is better not invented.
      content = _logWithHour //
          ? '- @${_formatTime24Hour(TimeOfDay.now())} $title'
          : '- ! $title';
    } else {
      content = '- [ ] $title';
    }

    widget.onAdd(content, _selectedType);
    Navigator.of(context).pop();

    final label = switch (_selectedType) {
      QuickAddType.event => l10n.quickAddEventAdded,
      QuickAddType.todo => l10n.quickAddTodoAdded,
      QuickAddType.log => l10n.quickAddLogAdded,
      QuickAddType.note => l10n.quickAddNoteSaved,
    };

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(label)),
    );
  }
}
