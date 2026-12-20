import 'package:flutter/material.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/widgets/auto_direction.dart';
import 'package:planetxt/widgets/body_markdown.dart';
import 'package:planetxt/widgets/inline_markdown.dart';
import 'package:planetxt_core/planetxt_core.dart';

class DailyContentView extends StatelessWidget {
  final DailyFileProvider dailyFileProvider;
  final String dateString;

  /// How the day tells its logs and its notes apart.
  final FreeTextRules rules;

  /// Opens the day in the editor, on a double tap outside the tasks.
  final VoidCallback? onOpenEditor;

  /// Checks or unchecks a task, on a tap on its row.
  final void Function(TaskItem task, bool done)? onToggleTask;

  /// Puts a task aside, and sends it to a later day: what the long press on a
  /// row offers. Left out where a day is shown but not owed - a week that is
  /// read rather than worked on - and then a long press answers with nothing.
  final void Function(TaskItem task)? onHideTask;
  final void Function(TaskItem task)? onPostponeTask;

  /// Writes the group of signs a todo carries, as its row's menu asks for it.
  /// Left out with the two above where a day is read rather than owed.
  final void Function(TaskItem task, Set<TodoMark> marks)? onMarkTask;

  /// Opens the day's file where one of its lines stands, at [line] counting
  /// from zero: the way out of a screen that shows a file to the one that
  /// edits it, asked of the line a person is looking at rather than of the
  /// file as a whole. Left out where there is no file to open, or no way of
  /// opening one from here.
  final void Function(int line)? onEditLine;

  /// Tasks being saved, by line: shown in the state they are being saved
  /// with, not the one still on disk.
  final Map<int, bool> pendingTasks;

  const DailyContentView({
    super.key,
    required this.dailyFileProvider,
    required this.dateString,
    required this.rules,
    this.onOpenEditor,
    this.onToggleTask,
    this.onHideTask,
    this.onPostponeTask,
    this.onMarkTask,
    this.onEditLine,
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
          onEditLine: onEditLine,
        )),
        const SizedBox(height: 12),
        TasksSection(
          dailyFileProvider: dailyFileProvider,
          dateString: dateString,
          onToggleTask: onToggleTask,
          onHideTask: onHideTask,
          onPostponeTask: onPostponeTask,
          onMarkTask: onMarkTask,
          onEditLine: onEditLine,
          pendingTasks: pendingTasks,
        ),
        const SizedBox(height: 12),
        openOnDoubleTap(Column(
          children: [
            _TextSection(
              icon: Icons.history_edu,
              title: context.l10n.dayLogs,
              lines: dailyFileProvider.getLogs(dateString, rules),
              onEditLine: onEditLine,
            ),
            const SizedBox(height: 12),
            _TextSection(
              icon: Icons.notes,
              title: context.l10n.dayNotes,
              lines: dailyFileProvider.getNotes(dateString, rules),
              onEditLine: onEditLine,
            ),
          ],
        )),
      ],
    );
  }
}

/// Where a row's menu is opened from: the row's own box on the screen, so the
/// menu stands over the line it is about rather than over the day, whose box
/// holds every row of it.
///
/// Null when the row has not been laid out yet, which is a frame's business
/// and not the person's: the ask is simply dropped.
RelativeRect? _rectOfRow(BuildContext context) {
  final row = context.findRenderObject();
  if (row is! RenderBox || !row.hasSize) return null;
  final screen = Overlay.of(context).context.findRenderObject();
  return RelativeRect.fromRect(
    row.localToGlobal(Offset.zero) & row.size,
    Offset.zero &
        (screen is RenderBox && screen.hasSize ? screen.size : row.size),
  );
}

/// The one thing a row that only shows a line is ever asked for: the file,
/// with the line in front of the person.
const String _editChoice = 'edit';

/// The menu of a row that shows a line and does nothing else with it, opened
/// where the row stands.
///
/// The long press is what a touch screen knows; the same ask on a machine with
/// a mouse is its right button, which is why a row that answers to one
/// answers to the other too.
Future<void> _openEditMenu(BuildContext context, VoidCallback onEdit) async {
  final position = _rectOfRow(context);
  if (position == null) return;
  final chosen = await showMenu<String>(
    context: context,
    position: position,
    items: [
      PopupMenuItem(
        value: _editChoice,
        child: ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: Text(context.l10n.dayEditInFile),
        ),
      ),
    ],
  );
  if (chosen == _editChoice && context.mounted) onEdit();
}

/// A row of the day that can be asked about the line it shows.
///
/// With nothing to ask it ([onEdit] left out), it is the [child] and nothing
/// more: a long press that answers with an empty menu teaches the wrong thing
/// about every other row of the day.
class _AskedRow extends StatelessWidget {
  final VoidCallback? onEdit;
  final Widget child;

  const _AskedRow({required this.onEdit, required this.child});

  @override
  Widget build(BuildContext context) {
    final ask = onEdit;
    if (ask == null) return child;
    return Builder(
      // The menu opens where the row stands, so it is opened from a context
      // holding the row's own box rather than the one above it, which holds
      // every row of the day.
      builder: (row) => InkWell(
        onLongPress: () => _openEditMenu(row, ask),
        // The same ask, in the hand a mouse is in.
        onSecondaryTap: () => _openEditMenu(row, ask),
        borderRadius: BorderRadius.circular(4),
        child: child,
      ),
    );
  }
}

class CalendarEventsSection extends StatelessWidget {
  final DailyFileProvider dailyFileProvider;
  final String dateString;

  /// Opens the day's file on an event's line.
  /// See [DailyContentView.onEditLine].
  final void Function(int line)? onEditLine;

  const CalendarEventsSection({
    super.key,
    required this.dailyFileProvider,
    required this.dateString,
    this.onEditLine,
  });

  @override
  Widget build(BuildContext context) {
    final events = dailyFileProvider.getCalendarEvents(dateString);

    if (events.isEmpty) return const SizedBox.shrink();

    final ask = onEditLine;
    return _SectionContainer(
      icon: Icons.schedule,
      title: context.l10n.dayEvents,
      children: events.map((event) => _AskedRow(
            // An event the day was not read from - an imported one - has no
            // line in a file to be taken to.
            onEdit:
                ask == null || event.line < 0 ? null : () => ask(event.line),
            child: _EventRow(event: event),
          )).toList(),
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

  /// Puts a todo aside, and sends it to a later day: what the long press on
  /// a row offers. Left out where a day is shown but not owed - a week that
  /// is read, not worked on.
  final void Function(TaskItem task)? onHideTask;
  final void Function(TaskItem task)? onPostponeTask;

  /// Writes the group of signs a todo carries: the third thing the row's menu
  /// offers, and left out with the two above where a day is read not owed.
  final void Function(TaskItem task, Set<TodoMark> marks)? onMarkTask;

  /// Opens the day's file on a todo's line.
  /// See [DailyContentView.onEditLine].
  final void Function(int line)? onEditLine;
  final Map<int, bool> pendingTasks;

  const TasksSection({
    super.key,
    required this.dailyFileProvider,
    required this.dateString,
    this.onToggleTask,
    this.onHideTask,
    this.onPostponeTask,
    this.onMarkTask,
    this.onEditLine,
    this.pendingTasks = const {},
  });

  @override
  Widget build(BuildContext context) {
    final tasks = dailyFileProvider.getTasks(dateString);
    if (tasks.isEmpty) return const SizedBox.shrink();

    final ask = onEditLine;
    final askMarks = onMarkTask;
    return _SectionContainer(
      icon: Icons.task_alt,
      title: context.l10n.dayTasks,
      children: _inShowingOrder(tasks, pendingTasks).map((task) {
        final done = pendingTasks[task.line] ?? task.isCompleted;
        return _TaskRow(
          text: task.text,
          description: task.description,
          done: done,
          marks: task.marks,
          saving: pendingTasks.containsKey(task.line),
          onToggle:
              onToggleTask == null ? null : () => onToggleTask!(task, !done),
          onHide: onHideTask == null ? null : () => onHideTask!(task),
          onPostpone:
              onPostponeTask == null ? null : () => onPostponeTask!(task),
          onMarks: askMarks == null ? null : (marks) => askMarks(task, marks),
          onEdit: ask == null || task.line < 0 ? null : () => ask(task.line),
        );
      }).toList(),
    );
  }
}

/// The day's todos in the order the tasks section shows them: the one being
/// worked on, then the ordinary ones, then the ones that wait, and everything
/// the day is done with at the bottom.
///
/// The grouping is only ever the screen's. Marks say how an open todo stands,
/// so a done row goes last whatever it carries - it would else stay at the top
/// of the day for as long as it was remembered - and within a place the todos
/// keep the order the day holds them in. Nothing here is written back: a mark
/// moves a row on the screen, not a line in the file, which is what keeps a day
/// reading as it was written and leaves no reordering to take back.
List<TaskItem> _inShowingOrder(
  List<TaskItem> tasks,
  Map<int, bool> pendingTasks,
) {
  int place(TaskItem task) {
    if (pendingTasks[task.line] ?? task.isCompleted) return 3;
    return switch (task.posture) {
      TodoMark.working => 0,
      TodoMark.parked => 2,
      _ => 1,
    };
  }

  final places = [for (var i = 0; i < 4; i++) <TaskItem>[]];
  for (final task in tasks) {
    places[place(task)].add(task);
  }
  return [for (final place in places) ...place];
}

class _TaskRow extends StatelessWidget {
  final String text;

  /// What the task holds under its line, shown like an event's description.
  final String description;
  final bool done;

  /// What the line says about itself besides being done or not, as the group of
  /// signs written after its checkbox. See [TodoMark].
  ///
  /// A todo that is done carries its signs and says none of them: they speak of
  /// how an open todo stands, and a finished one stands nowhere. Unticking the
  /// row brings them all back, which is the whole reason they are kept.
  final Set<TodoMark> marks;

  /// The new state is being written: a small indicator says so.
  final bool saving;
  final VoidCallback? onToggle;

  /// The two things a long press on the row offers. With neither, the row is
  /// only read, and a press answers with nothing rather than with a menu of
  /// greyed lines.
  final VoidCallback? onHide;
  final VoidCallback? onPostpone;

  /// Asks the day for the group of signs [marks] would become. The row works
  /// out what a tap means - the two states are one question with two answers -
  /// and leaves the writing, and its undo, to whoever owns the day.
  final void Function(Set<TodoMark> marks)? onMarks;

  /// The file, opened where this todo stands: the way out of a screen that
  /// shows the day. Offered whatever the day has decided about the todo - a
  /// settled line is still a line worth reading where it is written.
  final VoidCallback? onEdit;

  const _TaskRow({
    required this.text,
    this.description = '',
    required this.done,
    this.marks = const {},
    this.saving = false,
    this.onToggle,
    this.onHide,
    this.onPostpone,
    this.onMarks,
    this.onEdit,
  });

  static const String _hideChoice = 'hide';
  static const String _postponeChoice = 'postpone';
  static const String _importantChoice = 'important';
  static const String _workingChoice = 'working';
  static const String _waitingChoice = 'waiting';

  /// The group the row has, with [mark] asked for.
  ///
  /// Asking for the sign a row already carries puts it down again, which is how
  /// every one of the three is taken off. The two states are one question with
  /// two answers - a todo that waits is not the one in hand - so asking for a
  /// state takes the other one off rather than joining it. Important is no such
  /// answer: it is said alongside either state or neither, and is left alone by
  /// a tap on the others.
  Set<TodoMark> _asking(TodoMark mark) {
    final asked = {...marks};
    if (!asked.remove(mark)) {
      if (mark != TodoMark.important) {
        asked.remove(mark == TodoMark.parked ? TodoMark.working : TodoMark.parked);
      }
      asked.add(mark);
    }
    return asked;
  }

  /// The menu of one todo, opened where the row stands.
  ///
  /// A todo the day is done with gets its menu too, with the two of the day
  /// greyed and the reason said: a long press that answers nothing looks like a
  /// row that was missed, and one that acted on a finished todo would hide or
  /// move what the day has closed. The door to the file is not greyed with
  /// them: reading a line where it stands asks nothing of the day.
  Future<void> _openMenu(BuildContext context) async {
    final position = _rectOfRow(context);
    if (position == null) return;
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    // A greyed line says itself that it is no choice: a menu item's own
    // disabled colour does not reach into the tile put inside it.
    final dim = done ? colors.onSurface.withValues(alpha: .38) : null;

    PopupMenuItem<String> entry(
      String value,
      IconData icon,
      String label, {
      required bool enabled,
      Color? colour,
      bool on = false,
    }) =>
        PopupMenuItem(
          value: value,
          enabled: enabled,
          child: ListTile(
            leading: Icon(icon, color: colour),
            title: Text(
              label,
              style: colour == null ? null : TextStyle(color: colour),
            ),
            // The sign a row already carries is shown as such: a menu that only
            // offered the three marks would otherwise read as three things to
            // add to a todo that has them.
            trailing: on ? Icon(Icons.check, color: colour) : null,
          ),
        );

    final important = marks.contains(TodoMark.important);
    final posture = TodoMark.posture(marks);

    final chosen = await showMenu<String>(
      context: context,
      position: position,
      items: [
        entry(_importantChoice, Icons.star, l10n.todoMarkImportant,
            enabled: !done && onMarks != null,
            colour: important ? colors.error : dim,
            on: important),
        entry(_workingChoice, Icons.bolt, l10n.todoMarkWorking,
            enabled: !done && onMarks != null,
            colour: dim,
            on: posture == TodoMark.working),
        entry(_waitingChoice, Icons.hourglass_empty, l10n.todoMarkWaiting,
            enabled: !done && onMarks != null,
            colour: dim,
            on: posture == TodoMark.parked),
        const PopupMenuDivider(),
        entry(_hideChoice, Icons.visibility_off_outlined, l10n.todoHide,
            enabled: !done, colour: dim),
        entry(_postponeChoice, Icons.more_time, l10n.todoPostpone,
            enabled: !done, colour: dim),
        if (onEdit != null)
          entry(_editChoice, Icons.edit_outlined, l10n.dayEditInFile,
              enabled: true),
        if (done) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            enabled: false,
            child: Text(
              l10n.todoMenuDone,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: dim),
            ),
          ),
        ],
      ],
    );
    if (!context.mounted) return;
    switch (chosen) {
      case _hideChoice:
        onHide?.call();
      case _postponeChoice:
        onPostpone?.call();
      case _importantChoice:
        onMarks?.call(_asking(TodoMark.important));
      case _workingChoice:
        onMarks?.call(_asking(TodoMark.working));
      case _waitingChoice:
        onMarks?.call(_asking(TodoMark.parked));
      case _editChoice:
        onEdit?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canAsk = onHide != null ||
        onPostpone != null ||
        onMarks != null ||
        onEdit != null;
    // A done todo keeps its signs and shows none of them, so both start by
    // asking whether there is anything to show.
    final important = !done && marks.contains(TodoMark.important);
    final posture = done ? null : TodoMark.posture(marks);
    return Semantics(
      checked: done,
      // The menu opens where the row stands, so it is opened from a context
      // that has the row's own box: the one under the line the row is drawn
      // behind, rather than the one above it, which holds every row of the
      // day.
      child: Builder(
        builder: (row) => InkWell(
          onTap: onToggle,
          onLongPress: canAsk ? () => _openMenu(row) : null,
          // The same ask, in the hand a mouse is in.
          onSecondaryTap: canAsk ? () => _openMenu(row) : null,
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
                    // Green whether or not it is ticked: what the box is owed
                    // says whether the todo is done, and its colour said that
                    // for years without anything else needing to say it. The
                    // red is the todo's own, now - the one line of the day that
                    // asks to be read first.
                    color: important ? colors.error : colors.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InlineMarkdown(
                          data: text,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                    // The todo that waits is put aside for the
                                    // looking: still owed, but nothing to do
                                    // about it today.
                                    color: done || posture == TodoMark.parked
                                        ? colors.onSurfaceVariant
                                        : null,
                                    // The todo in hand is the one a day is
                                    // worked through, so it is the one row of
                                    // the section the eye is meant to find.
                                    fontWeight:
                                        posture == TodoMark.working //
                                            ? FontWeight.bold
                                            : null,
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
      ),
    );
  }
}

/// Free-text lines of the day: the logs section, or the notes.
class _TextSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<DayLine> lines;

  /// Opens the day's file on a line of this section.
  /// See [DailyContentView.onEditLine].
  final void Function(int line)? onEditLine;

  const _TextSection({
    required this.icon,
    required this.title,
    required this.lines,
    this.onEditLine,
  });

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox.shrink();

    final ask = onEditLine;
    return _SectionContainer(
      icon: icon,
      title: title,
      children: lines
          .map((line) => _AskedRow(
                onEdit: ask == null || line.line < 0
                    ? null
                    : () => ask(line.line),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: 4, horizontal: 4),
                  child: AutoDirection(
                    text: line.text,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _BulletDot(
                            color: Theme.of(context).colorScheme.primary),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InlineMarkdown(
                                  data: line.text,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium),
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
                ),
              ))
          .toList(),
    );
  }
}

/// What an item holds under its first line: the smaller text the day view uses
/// for it, which is the same widget the pile uses for a todo's body. A day folds
/// only what is long: a line or two of description is the part a person came to
/// read and stands as it always did, while a paragraph under an event is a
/// paragraph and pushes the todos below it off the screen. Where the pile folds
/// at the second line of a body of forty, a day waits for the fourth.
class _Description extends StatelessWidget {
  final String data;

  /// A done todo strikes its description through, as it does its text.
  final bool done;

  const _Description({required this.data, this.done = false});

  @override
  Widget build(BuildContext context) =>
      FoldableBody(data: data, done: done, foldFrom: 4);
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
