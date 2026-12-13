import 'package:flutter/material.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/models/calendar_event.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/utils/markdown_parser.dart';
import 'package:planetxt/widgets/auto_direction.dart';
import 'package:planetxt/widgets/inline_markdown.dart';

class DailyContentView extends StatelessWidget {
  final DailyFileProvider dailyFileProvider;
  final String dateString;

  /// Header pattern of the logs section, shown apart from the notes.
  final String logHeaderRegex;

  /// Opens the day in the editor, on a double tap outside the tasks.
  final VoidCallback? onOpenEditor;

  /// Checks or unchecks a task, on a tap on its row.
  final void Function(TaskItem task, bool done)? onToggleTask;

  /// Tasks being saved, by line: shown in the state they are being saved
  /// with, not the one still on disk.
  final Map<int, bool> pendingTasks;

  const DailyContentView({
    super.key,
    required this.dailyFileProvider,
    required this.dateString,
    required this.logHeaderRegex,
    this.onOpenEditor,
    this.onToggleTask,
    this.pendingTasks = const {},
  });

  @override
  Widget build(BuildContext context) {
    // The tasks stay out of the double-tap area: competing with a double
    // tap would delay every checkbox tap until the double tap times out.
    Widget openOnDoubleTap(Widget child) =>
        GestureDetector(onDoubleTap: onOpenEditor, child: child);
    return Column(
      children: [
        openOnDoubleTap(CalendarEventsSection(
          dailyFileProvider: dailyFileProvider,
          dateString: dateString,
        )),
        const SizedBox(height: 12),
        TasksSection(
          dailyFileProvider: dailyFileProvider,
          dateString: dateString,
          onToggleTask: onToggleTask,
          pendingTasks: pendingTasks,
        ),
        const SizedBox(height: 12),
        openOnDoubleTap(Column(
          children: [
            _TextSection(
              icon: Icons.history_edu,
              title: context.l10n.dayLogs,
              lines: dailyFileProvider.getLogs(dateString, logHeaderRegex),
            ),
            const SizedBox(height: 12),
            _TextSection(
              icon: Icons.notes,
              title: context.l10n.dayNotes,
              lines: dailyFileProvider.getNotes(dateString,
                  logHeaderRegex: logHeaderRegex),
            ),
          ],
        )),
      ],
    );
  }
}

class CalendarEventsSection extends StatelessWidget {
  final DailyFileProvider dailyFileProvider;
  final String dateString;

  const CalendarEventsSection({
    super.key,
    required this.dailyFileProvider,
    required this.dateString,
  });

  @override
  Widget build(BuildContext context) {
    final events = dailyFileProvider.getCalendarEvents(dateString);

    if (events.isEmpty) return const SizedBox.shrink();

    return _SectionContainer(
      icon: Icons.schedule,
      title: context.l10n.dayEvents,
      children: events.map((event) => _EventRow(event: event)).toList(),
    );
  }
}

class _EventRow extends StatelessWidget {
  final CalendarEvent event;

  const _EventRow({required this.event});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    // The hour stands where an event with no time has its mark.
    final timeStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontWeight: FontWeight.bold, color: primary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AutoDirection(
        text: event.displayTitle,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BulletDot(color: primary),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (event.isAllDay)
                        Icon(AppConstants.allDayEventMark,
                            size: 14, color: primary)
                      else
                        Text(event.formattedTime, style: timeStyle),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InlineMarkdown(
                          data: event.displayTitle,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  if (event.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    _Description(data: event.description),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TasksSection extends StatelessWidget {
  final DailyFileProvider dailyFileProvider;
  final String dateString;
  final void Function(TaskItem task, bool done)? onToggleTask;
  final Map<int, bool> pendingTasks;

  const TasksSection({
    super.key,
    required this.dailyFileProvider,
    required this.dateString,
    this.onToggleTask,
    this.pendingTasks = const {},
  });

  @override
  Widget build(BuildContext context) {
    final tasks = dailyFileProvider.getTasks(dateString);
    if (tasks.isEmpty) return const SizedBox.shrink();

    return _SectionContainer(
      icon: Icons.task_alt,
      title: context.l10n.dayTasks,
      children: tasks.map((task) {
        final done = pendingTasks[task.line] ?? task.isCompleted;
        return _TaskRow(
          text: task.text,
          description: task.description,
          done: done,
          saving: pendingTasks.containsKey(task.line),
          onToggle:
              onToggleTask == null ? null : () => onToggleTask!(task, !done),
        );
      }).toList(),
    );
  }
}

class _TaskRow extends StatelessWidget {
  final String text;

  /// What the task holds under its line, shown like an event's description.
  final String description;
  final bool done;

  /// The new state is being written: a small indicator says so.
  final bool saving;
  final VoidCallback? onToggle;

  const _TaskRow({
    required this.text,
    this.description = '',
    required this.done,
    this.saving = false,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      checked: done,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: AutoDirection(
            text: text,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  done ? Icons.check_box : Icons.check_box_outline_blank,
                  size: 20,
                  color: done ? colors.secondary : colors.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InlineMarkdown(
                        data: text,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              decoration:
                                  done ? TextDecoration.lineThrough : null,
                              color: done ? colors.onSurfaceVariant : null,
                            ),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        _Description(data: description, done: done),
                      ],
                    ],
                  ),
                ),
                if (saving)
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 8, top: 2),
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Free-text lines of the day: the logs section, or the notes.
class _TextSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<DayLine> lines;

  const _TextSection({
    required this.icon,
    required this.title,
    required this.lines,
  });

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox.shrink();

    return _SectionContainer(
      icon: icon,
      title: title,
      children: lines
          .map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AutoDirection(
                  text: line.text,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BulletDot(color: Theme.of(context).colorScheme.primary),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InlineMarkdown(
                                data: line.text,
                                style:
                                    Theme.of(context).textTheme.bodyMedium),
                            if (line.description.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              _Description(data: line.description),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }
}

/// What an item holds under its first line: the smaller, dimmer text the day
/// view uses for it, with its Markdown rendered like the line above.
class _Description extends StatelessWidget {
  final String data;

  /// A done todo strikes its description through, as it does its text.
  final bool done;

  const _Description({required this.data, this.done = false});

  @override
  Widget build(BuildContext context) => InlineMarkdown(
        data: data,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              decoration: done ? TextDecoration.lineThrough : null,
            ),
      );
}

class _SectionContainer extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _SectionContainer({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    // A Material, not a decorated Container: the task rows' ink splashes
    // would be painted under the container's color.
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _BulletDot extends StatelessWidget {
  final Color color;

  const _BulletDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: 4,
      margin: const EdgeInsetsDirectional.only(top: 6, end: 8),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
