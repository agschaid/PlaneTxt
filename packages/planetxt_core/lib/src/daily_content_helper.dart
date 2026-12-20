import 'calendar_event.dart';
import 'log.dart';
import 'markdown_parser.dart';
import 'moved_todo.dart';
import 'todo_mark.dart';

/// Bounds of a markdown section: the index of its `## Header` line and the
/// index just past the section's last line.
class _SectionRange {
  final int headerIndex;
  final int endExclusive; // points past last line of the section
  const _SectionRange(this.headerIndex, this.endExclusive);

  bool get found => headerIndex >= 0;
}

/// What a todo carried to another day leaves behind where it was written.
enum CarryOver {
  /// Its line goes, and the lines indented under it: the todo belongs to the
  /// day it was carried to, and to no other. See [DailyContentHelper
  /// .removeUndoneTodos].
  move,

  /// Its line stands where it was: the todo is the day's and the other's.
  copy,

  /// Its line is put aside behind `>>`, and with it all it holds: the todo
  /// belongs to the day it was carried to, and what was written where it stood
  /// stays there to read and to find, out of the day's sight. See
  /// [DailyContentHelper.hideUndoneTodos].
  copyAndHide,
}

/// Utility functions for working with daily file content.
class DailyContentHelper {
  // ---- shared helpers ------------------------------------------------------

  static String _appendAtEnd(String content, String newContent) {
    if (content.isEmpty) return newContent;
    return content.endsWith('\n')
        ? '$content$newContent'
        : '$content\n\n$newContent';
  }

  /// Find the section identified by the first line matching [headerRegex].
  ///
  /// The section ends where the reader stops seeing it, at the next line
  /// [MarkdownParser.headerLine] matches. `#nospace` and seven hashes are text
  /// to the parser, so they are text here too and stay inside the section.
  /// What the section holds - items, their descriptions, prose between them -
  /// is inside it whatever its shape, so nothing but a header ends it.
  static _SectionRange _findSection(List<String> lines, RegExp headerRegex) {
    for (var i = 0; i < lines.length; i++) {
      if (headerRegex.hasMatch(lines[i])) {
        return _SectionRange(i, _sectionEnd(lines, i));
      }
    }
    return const _SectionRange(-1, -1);
  }

  /// Index just past the section that starts at [headerIndex], wherever its
  /// lines end for the reader: the next line [MarkdownParser.headerLine]
  /// matches, or the end of the file. A description, a note or a nested item
  /// is inside the section, whatever its shape, so it never ends it.
  static int _sectionEnd(List<String> lines, int headerIndex) {
    var end = headerIndex + 1;
    while (end < lines.length &&
        !MarkdownParser.headerLine.hasMatch(lines[end])) {
      end++;
    }
    return end;
  }

  /// Run [edit] on [content] with LF line endings, then restore CRLF if the
  /// file used it, so an insertion never leaves a file with mixed endings.
  static String _keepingLineEndings(
    String content,
    String Function(String lfContent) edit,
  ) {
    if (!content.contains('\r\n')) return edit(content);
    final result = edit(content.replaceAll('\r\n', '\n'));
    return result.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n');
  }

  static bool _isEventLine(String line) => MarkdownParser.isEventLine(line);
  static bool _isTodoLine(String line) => MarkdownParser.isTodoLine(line);

  // ---- public API ----------------------------------------------------------

  /// Inserts content after the first header matching [headerRegex].
  /// If no matching header is found, appends the content to the end.
  static String insertAfterHeader(
    String content,
    String newContent,
    String headerRegex,
  ) =>
      _keepingLineEndings(
          content, (c) => _insertAfterHeader(c, newContent, headerRegex));

  static String _insertAfterHeader(
    String content,
    String newContent,
    String headerRegex,
  ) {
    if (headerRegex.isEmpty) return _appendAtEnd(content, newContent);

    try {
      final regex = RegExp(headerRegex, multiLine: true);
      final lines = content.split('\n');

      int? headerIndex;
      for (var i = 0; i < lines.length; i++) {
        if (regex.hasMatch(lines[i])) {
          headerIndex = i;
          break;
        }
      }
      if (headerIndex == null) return _appendAtEnd(content, newContent);

      var insertIndex = headerIndex + 1;
      while (insertIndex < lines.length && lines[insertIndex].trim().isEmpty) {
        insertIndex++;
      }

      final beforeInsert = lines.sublist(0, insertIndex).join('\n');
      final afterInsert = lines.sublist(insertIndex).join('\n');
      final nextLine = afterInsert.split('\n').firstOrNull?.trim() ?? '';
      final nextIsHeader = nextLine.startsWith('#');

      if (afterInsert.isNotEmpty) {
        return nextIsHeader
            ? '$beforeInsert\n$newContent\n\n$afterInsert'
            : '$beforeInsert\n$newContent\n$afterInsert';
      }
      return '$beforeInsert\n$newContent';
    } catch (e) {
      CoreLog.e('DailyContentHelper: invalid regex "$headerRegex"', error: e);
      return _appendAtEnd(content, newContent);
    }
  }

  /// Inserts events shared from a calendar app into the events section in
  /// chronological order, creating the section at the end of the file if
  /// needed. Existing duplicate events (same time + title) are preserved; new
  /// ones are merged in. An event that is already in the day is skipped and
  /// the events of the day are left where they are, so a share only ever adds
  /// lines — and sharing nothing leaves the file as it was.
  static String insertEventsChronologically(
    String content,
    List<String> eventLines,
    String eventHeaderRegex,
  ) =>
      _keepingLineEndings(content,
          (c) => _insertEventsChronologically(c, eventLines, eventHeaderRegex));

  static String _insertEventsChronologically(
    String content,
    List<String> eventLines,
    String eventHeaderRegex,
  ) {
    final lines = content.split('\n');
    final header = _firstMatchingLine(lines, eventHeaderRegex);
    // Duplicates are compared with the events of the section, as they always
    // were; each new event is then inserted on its own, with the same rules
    // the ICS import uses.
    final existing = header < 0
        ? const <String>[]
        : lines
            .sublist(header + 1, _sectionEnd(lines, header))
            .where(_isEventLine)
            .toList();
    final appended = <String>[];
    for (final entry in MarkdownParser.sortedEventBlocks(eventLines)) {
      final block = entry.split('\n');
      if (existing.any((e) => _eventsAreSame(e.trim(), block.first.trim()))) {
        continue;
      }
      final order = MarkdownParser.eventOrderOf(block.first.trim());
      if (header < 0) {
        appended.addAll(block);
      } else {
        _insertEventBlock(lines, header, order, block);
      }
    }
    final result = lines.join('\n');
    return appended.isEmpty //
        ? result
        : _appendAtEnd(result, appended.join('\n'));
  }

  /// Two event lines are the same event when they say the same thing: which
  /// hour either of them stands at is no part of what they say.
  static bool _eventsAreSame(String existing, String newEvent) {
    final said = MarkdownParser.eventTitleOf(existing);
    return said != null && said == MarkdownParser.eventTitleOf(newEvent);
  }

  /// Inserts [events] (an ICS import) into the events section, each with
  /// its description indented below it, before the first event starting
  /// later. An event the day already has (same time and title) is skipped.
  /// Without an events section, they are appended at the end. Returns the
  /// new content and how many events were added.
  static ({String content, int added}) insertEvents(
    String content,
    List<CalendarEvent> events,
    String eventHeaderRegex,
  ) {
    var added = 0;
    final updated = _keepingLineEndings(content, (c) {
      added = 0;
      final lines = c.split('\n');
      final header = _firstMatchingLine(lines, eventHeaderRegex);
      final known = {
        for (final line in lines)
          if (MarkdownParser.eventTitleOf(line.trim()) case final title?)
            _eventKey(MarkdownParser.eventOrderOf(line.trim()), title),
      };
      final sorted = CalendarEvent.inDayOrder(events);
      final appended = <String>[];
      for (final event in sorted) {
        final order = event.orderMinutes;
        if (!known.add(_eventKey(order, event.title))) continue;
        added++;
        final block = [
          event.fileLine,
          ...eventDescriptionLines(event.description),
        ];
        if (header < 0) {
          appended.addAll(block);
        } else {
          _insertEventBlock(lines, header, order, block);
        }
      }
      final result = lines.join('\n');
      return appended.isEmpty
          ? result
          : _appendAtEnd(result, appended.join('\n'));
    });
    return (content: updated, added: added);
  }

  static String _eventKey(int order, String title) => '$order ${title.trim()}';

  /// [description] as the lines that go under an event's `- @HH:MM Title`
  /// line: every line indented, so it stays inside the event's block, with the
  /// empty lines between two paragraphs kept and the ones around them dropped —
  /// the reader trims a description, so those would only add blank lines to the
  /// file on each write.
  static List<String> eventDescriptionLines(String description) {
    final lines = [
      for (final line in description.split('\n'))
        if (line.trim().isEmpty) '' else '  ${line.trim()}',
    ];
    while (lines.isNotEmpty && lines.first.isEmpty) {
      lines.removeAt(0);
    }
    while (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }
    return lines;
  }

  /// Index of the first line matching [pattern], -1 if none (or invalid).
  static int _firstMatchingLine(List<String> lines, String pattern) {
    if (pattern.isEmpty) return -1;
    try {
      final regex = RegExp(pattern, multiLine: true);
      return lines.indexWhere(regex.hasMatch);
    } on FormatException catch (e) {
      CoreLog.e('DailyContentHelper: invalid regex "$pattern"', error: e);
      return -1;
    }
  }

  /// Put [block] in the events section under [header]: before the first event
  /// standing later than [order], where [MarkdownParser.eventOrderOf] puts a
  /// line, so an event with no time waits for none of them — else at the end of
  /// the section, below the last line of the event before it. An item is
  /// stepped over whole with [MarkdownParser.blockEnd] and everything that is
  /// not an event line is passed by, so the block never lands between an item
  /// and a line the reader gives to it. An event indented deeper than the block
  /// is no place to insert either: it would become the block's own description.
  static void _insertEventBlock(
      List<String> lines, int header, int order, List<String> block) {
    var insertAt = -1;
    var i = header + 1;
    final end = _sectionEnd(lines, header);
    while (i < end) {
      if (!MarkdownParser.isEventLine(lines[i])) {
        // A note, a task or a line some item has: not a boundary, and the
        // whole block it holds goes by with it.
        i = MarkdownParser.blockEnd(lines, i);
        continue;
      }
      if (MarkdownParser.eventOrderOf(lines[i].trim()) > order) {
        insertAt = i;
        break;
      }
      i = MarkdownParser.blockEnd(lines, i);
    }
    if (insertAt >= 0 &&
        _swallowsWhatFollows(
            lines, insertAt, MarkdownParser.indentOf(block.first))) {
      // The event to land above is indented deeper than the block, so the
      // reader would take it — and everything that reaches into it — as the
      // description of the event being added. Any later line of the section
      // would do the same or break the time order, so the block goes to the
      // end of the section, where nothing follows it.
      insertAt = -1;
    }
    if (insertAt < 0) {
      // End of the section, above the empty lines that separate it from the
      // next one.
      insertAt = end;
      while (insertAt > header + 1 && lines[insertAt - 1].trim().isEmpty) {
        insertAt--;
      }
      if (insertAt == header + 1 &&
          insertAt < lines.length &&
          lines[insertAt].trim().isNotEmpty) {
        // The section's first event: keep it off whatever follows.
        block = [...block, ''];
      }
    }
    lines.insertAll(insertAt, block);
  }

  /// Inserts an event after the last existing event in the events section.
  /// If the section exists but is empty, inserts right after the header with
  /// a blank-line separator. If the section doesn't exist, appends to end.
  static String insertAfterLastEvent(
    String content,
    String eventContent,
    String eventHeaderRegex,
  ) =>
      _keepingLineEndings(content,
          (c) => _insertAfterLastEvent(c, eventContent, eventHeaderRegex));

  static String _insertAfterLastEvent(
    String content,
    String eventContent,
    String eventHeaderRegex,
  ) {
    final lines = content.split('\n');
    final header = _firstMatchingLine(lines, eventHeaderRegex);
    if (header < 0) return _appendAtEnd(content, eventContent);
    // A timed event goes after the last event's description, not between the
    // event and its description: no event starts later than 24:00. An event
    // with no time waits for no hour and goes above every timed one.
    final order =
        MarkdownParser.allDayEventLine.hasMatch(eventContent.split('\n').first)
            ? CalendarEvent.beforeAnyTime
            : 24 * 60;
    _insertEventBlock(lines, header, order, eventContent.split('\n'));
    return lines.join('\n');
  }

  /// Inserts a todo after the last existing todo in the tasks section.
  /// If the section exists but is empty, inserts right after the header
  /// with a blank-line separator. If the section doesn't exist, appends.
  static String insertAfterLastTodo(
    String content,
    String todoContent,
    String todoHeaderRegex,
  ) =>
      _keepingLineEndings(content,
          (c) => _insertAfterLastTodo(c, todoContent, todoHeaderRegex));

  static String _insertAfterLastTodo(
    String content,
    String todoContent,
    String todoHeaderRegex,
  ) {
    if (todoHeaderRegex.isEmpty) return _appendAtEnd(content, todoContent);

    try {
      final regex = RegExp(todoHeaderRegex, multiLine: true);
      final lines = content.split('\n');
      // The chapter is what the reader sees of it: it ends at the next header,
      // not at the first line that is not a todo — a task's description is not
      // a task, and a chapter may hold prose between its items.
      final range = _findSection(lines, regex);
      if (!range.found) return _appendAtEnd(content, todoContent);

      return _insertItem(
        lines: lines,
        range: range,
        newItem: todoContent,
        itemMatcher: _isTodoLine,
      );
    } catch (e) {
      CoreLog.e('DailyContentHelper: error inserting todo after last todo',
          error: e);
      return _appendAtEnd(content, todoContent);
    }
  }

  /// Whether a line written at [index], indented by [indent], would take what
  /// follows as its description: an empty line bridges to a line that reaches
  /// deeper than it, and only a header — which no block holds — stops it.
  /// A write has nowhere else to go than where it does not swallow. What the
  /// reader sees behind a `>` is what reaches, since a line the day does not
  /// show can still be given as a description.
  static bool _swallowsWhatFollows(
      List<String> lines, int index, int indent) {
    for (var i = index; i < lines.length; i++) {
      if (lines[i].trim().isEmpty) continue;
      return !MarkdownParser.headerLine.hasMatch(lines[i].trim()) &&
          MarkdownParser.indentBehind(lines[i]) > indent;
    }
    return false;
  }

  /// Insert [newItem] after the last line in [range] that matches
  /// [itemMatcher], below whatever the reader gives that item as its
  /// description. If no items exist in the section yet, insert after the
  /// header with a blank-line separator before any subsequent content.
  static String _insertItem({
    required List<String> lines,
    required _SectionRange range,
    required String newItem,
    required bool Function(String line) itemMatcher,
  }) {
    var lastItemIndex = -1;
    for (var i = range.headerIndex + 1; i < range.endExclusive; i++) {
      if (itemMatcher(lines[i])) lastItemIndex = i;
    }
    // Where the reader stops giving the last item's lines to it, or just past
    // the header when the section holds no item of its kind yet.
    var insertAt = lastItemIndex < 0
        ? range.headerIndex + 1
        : MarkdownParser.blockEnd(lines, lastItemIndex);
    if (_swallowsWhatFollows(lines, insertAt,
        MarkdownParser.indentOf(newItem.split('\n').first))) {
      // What is written below would reach into the new item and become its
      // description. The end of the section is the one place where nothing
      // follows but the next chapter.
      insertAt = range.endExclusive;
    }
    if (insertAt >= range.endExclusive) {
      // Writing at the end of the section: an empty line left there by a
      // template or an earlier edit would only end up under the new item.
      while (insertAt > range.headerIndex + 1 &&
          lines[insertAt - 1].trim().isEmpty) {
        insertAt--;
      }
    }
    final before = lines.sublist(0, insertAt).join('\n');
    final after = lines.sublist(insertAt).join('\n');
    if (lastItemIndex >= 0) {
      return after.isNotEmpty ? '$before\n$newItem\n$after' : '$before\n$newItem';
    }
    // The section's first item, with an empty line to keep it off what comes
    // after it.
    return after.isNotEmpty
        ? '$before\n$newItem\n\n$after'
        : '$before\n\n$newItem';
  }

  static final RegExp _checkbox = RegExp(r'^(\s*[-*+]\s*\[)\s*[xX\s]\s*(\])');

  /// The group of signs a todo carries, in the one place the parser reads
  /// them too: between the checkbox and the words. Group 1 is everything up
  /// to and including the box, group 3 the words. See [TodoMark].
  static final RegExp _signs =
      RegExp(r'^(\s*[-*+]\s*\[\s*[xX\s]\s*\])\s*([?!_]*)\s+(.+)$');

  /// The line of the todo [task] was parsed from, so a write asked to change
  /// one todo changes that one and not whichever line it happens to find:
  /// [TaskItem.line] when that line still holds this todo's text - whatever
  /// its state, since a row may be tapped twice while the first tap is being
  /// written - or, the file having moved since the row was read, the first
  /// todo that says the same and is in the state the row showed. -1 when the
  /// day holds no such todo, which is what a synced folder does to a screen.
  static int _todoIndex(List<String> lines, TaskItem task) {
    bool isTask(int i, {bool anyState = false}) {
      final parsed = MarkdownParser.parseTasks(lines[i]);
      return parsed.length == 1 &&
          parsed.single.text == task.text &&
          (anyState || parsed.single.isCompleted == task.isCompleted);
    }

    var index = task.line;
    if (index < 0 || index >= lines.length ||
        !isTask(index, anyState: true)) {
      index = Iterable<int>.generate(lines.length)
          .firstWhere(isTask, orElse: () => -1);
    }
    return index;
  }

  /// Checks ([done]) or unchecks the todo [task] was parsed from: the one
  /// at [TaskItem.line] if it still has that text (whatever its state, so
  /// repeated taps on a row only keep the last one), or if the file changed
  /// since, the first todo with the same text and state. [content] is
  /// returned unchanged when no such todo is left. Only the checkbox
  /// changes.
  static String setTodoDone(String content, TaskItem task, bool done) =>
      _keepingLineEndings(content, (c) {
        final lines = c.split('\n');
        final index = _todoIndex(lines, task);
        if (index < 0) return c;
        lines[index] = lines[index].replaceFirstMapped(
            _checkbox, (m) => '${m[1]}${done ? 'x' : ' '}${m[2]}');
        return lines.join('\n');
      });

  /// Removes one undone todo per entry of [todoTexts], matched on the parsed
  /// task text: `* [ ]` bullets or extra spaces still match. Checked todos
  /// are left alone, and so is a nested todo whose todo around it stays: what
  /// is indented under a removed todo goes with it, being its description.
  ///
  /// A day that says the same todo twice gives up the first one, unless
  /// [last] asks for the one nearest its end - which is what taking back a
  /// todo written into a day asks for, a write that appends.
  static String removeUndoneTodos(String content, List<String> todoTexts,
          {bool last = false}) =>
      _keepingLineEndings(content, (c) {
        final remaining = <String, int>{};
        for (final text in todoTexts) {
          remaining[text] = (remaining[text] ?? 0) + 1;
        }
        final lines = c.split('\n');
        final dropped = List.filled(lines.length, false);
        final found = MarkdownParser.parseTasks(c).toList();
        for (final task in last ? found.reversed : found) {
          if (task.isCompleted || task.line < 0 || task.line >= lines.length) {
            continue;
          }
          final left = remaining[task.text] ?? 0;
          if (left == 0) continue;
          remaining[task.text] = left - 1;
          // The todo's own line and the block it holds: what the day showed
          // under it travels with it. A todo written inside another's
          // description takes its own block with it and leaves the rest of the
          // block around it to the todo there, which is why the todo's own
          // text decides: a todo nobody asked for keeps its description.
          for (var j = task.line;
              j < MarkdownParser.ownBlockEnd(lines, task.line);
              j++) {
            dropped[j] = true;
          }
        }
        return [
          for (var i = 0; i < lines.length; i++) //
            if (!dropped[i]) lines[i],
        ].join('\n');
      });

  /// Puts one undone todo per entry of [todoTexts] aside, matched as
  /// [removeUndoneTodos] matches them, by writing the line again behind `>>`:
  /// the item, all it holds and everything indented under it are out of the
  /// day's sight. The lines under it keep their own shape — `>>` reaches them
  /// by itself, and a mark on each of them would be a mark to keep for
  /// nothing. Checked todos are left alone, and a todo put aside already is
  /// no todo of the day's anymore, so it is never marked twice.
  ///
  /// What is put aside stays in the file to be read there and found by a
  /// search, which is the whole point of hiding a day's line rather than
  /// dropping it.
  static String hideUndoneTodos(String content, List<String> todoTexts) =>
      _keepingLineEndings(content, (c) {
        final remaining = <String, int>{};
        for (final text in todoTexts) {
          remaining[text] = (remaining[text] ?? 0) + 1;
        }
        final lines = c.split('\n');
        for (final task in MarkdownParser.parseTasks(c)) {
          if (task.isCompleted || task.line < 0 || task.line >= lines.length) {
            continue;
          }
          final left = remaining[task.text] ?? 0;
          if (left == 0) continue;
          remaining[task.text] = left - 1;
          lines[task.line] = _aside(lines[task.line]);
        }
        return lines.join('\n');
      });

  /// [line] behind one more mark, which stands behind the line's own
  /// indentation so the todo keeps the place its nesting gave it.
  static String _aside(String line) {
    final at = line.length - line.trimLeft().length;
    return '${line.substring(0, at)}>> ${line.substring(at)}';
  }

  /// Puts one todo aside - the one [task] was parsed from, found as
  /// [setTodoDone] finds it - and nothing else of the day: the row a long
  /// press was opened on is the row that goes, when a day says the same todo
  /// twice. `>>` takes the todo and everything indented under it out of the
  /// day's sight; the file keeps both to read and to find.
  ///
  /// A todo the day has done is left standing: what a day is finished with is
  /// not put out of its sight by a menu meant for the todos still owed.
  /// [content] is returned unchanged when the day holds no such undone todo,
  /// which is what a todo carried away by a sync leaves a screen showing.
  static String hideTodo(String content, TaskItem task) =>
      _keepingLineEndings(content, (c) {
        final lines = c.split('\n');
        final index = _todoIndex(lines, task);
        if (index < 0 || !_isUndoneTodo(lines[index])) return c;
        lines[index] = _aside(lines[index]);
        return lines.join('\n');
      });

  /// Takes one todo back from behind the marks [hideTodo] wrote: the line
  /// becomes what stood there before they were put in front of it, so a day
  /// shows its todo again exactly as it did. Only a line that is that todo
  /// behind its marks is written, and a day that shows the todo openly -
  /// which is a line with nothing to look through - is left as it was.
  ///
  /// A todo the day put aside by hand, behind marks of somebody's own, is
  /// taken back the same way: the marks meant the same thing.
  static String showTodoAgain(String content, TaskItem task) =>
      _keepingLineEndings(content, (c) {
        final lines = c.split('\n');
        bool isMarked(int i) {
          final behind = MarkdownParser.lookThroughMarks(lines[i]);
          if (behind == lines[i]) return false;
          final parsed = MarkdownParser.parseTasks(behind);
          return parsed.length == 1 &&
              !parsed.single.isCompleted &&
              parsed.single.text == task.text;
        }

        var index = task.line;
        if (index < 0 || index >= lines.length || !isMarked(index)) {
          index = Iterable<int>.generate(lines.length)
              .firstWhere(isMarked, orElse: () => -1);
        }
        if (index < 0) return c;
        lines[index] = MarkdownParser.lookThroughMarks(lines[index]);
        return lines.join('\n');
      });

  /// Writes [content] with the group of signs of the todo [task] was parsed
  /// from replaced by [marks], found the way [setTodoDone] finds it, and
  /// nothing else of the day changed.
  ///
  /// The whole group is written rather than one sign toggled in place: the
  /// signs keep the single order the app writes them in, and a line written by
  /// hand as `?_` comes out saying what this tap meant rather than keeping a
  /// sign nobody could now account for. An empty [marks] takes the group off
  /// the line, which is what the last toggle of a todo asks for.
  static String setTodoMarks(
    String content,
    TaskItem task,
    Set<TodoMark> marks,
  ) =>
      _keepingLineEndings(content, (c) {
        final lines = c.split('\n');
        final index = _todoIndex(lines, task);
        if (index < 0) return c;
        final m = _signs.firstMatch(lines[index]);
        if (m == null) return c;
        final group = TodoMark.write(marks);
        lines[index] = [
          m[1]!,
          if (group.isNotEmpty) group,
          m[3]!,
        ].join(' ');
        return lines.join('\n');
      });

  /// Whether [content] still holds an undone todo [task] was parsed from, the
  /// way the writes above find it. Whoever is about to move a todo from one
  /// day to another asks this of the day the todo belongs to first: the
  /// screen that shows the row read the file a moment ago, and a folder that
  /// has carried the todo away since should stop the write rather than have a
  /// copy of it written into a day it was never in.
  static bool holdsUndoneTodo(String content, TaskItem task) {
    final lines = MarkdownParser.splitLines(content);
    final index = _todoIndex(lines, task);
    return index >= 0 && _isUndoneTodo(lines[index]);
  }

  /// Writes where [task] stood the note the day keeps for a todo it sent to
  /// [date] (`yyyyMMdd`), and nothing else: the note is one line, and what
  /// the todo held goes with it to the other day, because a day that no
  /// longer has the todo has no business showing its notes under it.
  ///
  /// See [MovedTodo] for the line and why it is written to be seen.
  static String markTodoMoved(String content, TaskItem task, String date) =>
      _keepingLineEndings(content, (c) {
        final lines = c.split('\n');
        final index = _todoIndex(lines, task);
        if (index < 0 || !_isUndoneTodo(lines[index])) return c;
        // The todo's line and the block it holds - the same block a move
        // takes - give way to the one line that says where they went.
        final end = MarkdownParser.ownBlockEnd(lines, index);
        return [
          ...lines.sublist(0, index),
          MovedTodo.write(lines[index], date),
          ...lines.sublist(end),
        ].join('\n');
      });

  /// Whether [line] is a todo the day still owes, which is what the two
  /// writes a todo's menu makes are about; a checked todo is a finished one
  /// and neither touches it.
  static bool _isUndoneTodo(String line) {
    final parsed = MarkdownParser.parseTasks(line);
    return parsed.length == 1 && !parsed.single.isCompleted;
  }

  /// Gives back the todo a [MovedTodo] note stands for, which is what undoing
  /// a postponed todo does to the day it was postponed from: the note becomes
  /// the todo's line again, as it was written, with [TaskItem.description]
  /// indented under it - the body the note dropped and the other day is
  /// giving back at the same moment.
  ///
  /// The note is looked for by what it says rather than by a line number: a
  /// note is one line where a block of several stood, so the lines below it
  /// moved when it was written. A day holding no such note is left alone,
  /// which is what makes this safe to run twice.
  static String restoreMovedTodo(String content, TaskItem task) =>
      _keepingLineEndings(content, (c) {
        final lines = c.split('\n');
        for (var i = 0; i < lines.length; i++) {
          final todo = MovedTodo.todoOf(lines[i]);
          if (todo == null) continue;
          final parsed = MarkdownParser.parseTasks(todo);
          if (parsed.length != 1 || parsed.single.text != task.text) continue;
          // The body goes deeper than the line it belongs to, which is four
          // from the margin for a todo of the day and further in for a todo
          // written inside another one's block.
          final at = MarkdownParser.indentOf(todo);
          lines.replaceRange(i, i + 1, [
            todo,
            ..._descriptionLines(task.description, at + 4),
          ]);
          return lines.join('\n');
        }
        return c;
      });

  /// [description] as the lines that go under an item's line, every one of
  /// them indented by [indent] so the reader gives it to that item. The
  /// parser trims a description, so the empty lines around one are its own
  /// and would only add blank lines to the file on each write; the ones
  /// between two paragraphs are kept, being what holds them apart.
  static List<String> _descriptionLines(String description, int indent) {
    if (description.isEmpty) return const [];
    final pad = ' ' * indent;
    return [
      for (final line in description.replaceAll('\r\n', '\n').split('\n')) //
        if (line.isNotEmpty) '$pad$line' else '',
    ];
  }

  /// [task] as the lines of a day: its checkbox, its group of signs and its
  /// words, with whatever it holds indented under it, so a todo written
  /// elsewhere keeps both its description and what it said about itself. A
  /// todo that arrives already ticked keeps that too: a day is told what the
  /// todo is, not asked to decide whether it is done.
  static String todoBlock(TaskItem task) => [
        task.asTodoLine,
        ..._descriptionLines(task.description, 4),
      ].join('\n');

  /// Inserts content at the end of a section (just before the next `#`
  /// header). If no matching section exists, appends to the end of the file.
  static String insertAtEndOfSection(
    String content,
    String newContent,
    String sectionHeaderRegex,
  ) =>
      _keepingLineEndings(content,
          (c) => _insertAtEndOfSection(c, newContent, sectionHeaderRegex));

  static String _insertAtEndOfSection(
    String content,
    String newContent,
    String sectionHeaderRegex,
  ) {
    if (sectionHeaderRegex.isEmpty) return _appendAtEnd(content, newContent);

    try {
      final regex = RegExp(sectionHeaderRegex, multiLine: true);
      final lines = content.split('\n');
      // No item predicate: walk until the next header/EOF, regardless of
      // line shape.
      final range = _findSection(lines, regex);
      if (!range.found) return _appendAtEnd(content, newContent);

      // Walk back from sectionEnd to find the last non-empty line.
      var lastContentIndex = range.endExclusive - 1;
      while (lastContentIndex > range.headerIndex &&
          lines[lastContentIndex].trim().isEmpty) {
        lastContentIndex--;
      }

      final insertIndex = lastContentIndex + 1;
      final before = lines.sublist(0, insertIndex).join('\n');
      final after = lines.sublist(insertIndex).join('\n');
      return after.isNotEmpty ? '$before\n$newContent\n$after' : '$before\n$newContent';
    } catch (e) {
      CoreLog.e('DailyContentHelper: error inserting at end of section',
          error: e);
      return _appendAtEnd(content, newContent);
    }
  }

  /// Rewrites what the chapter named by [sectionHeaderRegex] holds: the
  /// header stays, everything under it until the next header becomes
  /// [body]. An empty [body] leaves the chapter standing empty. A day
  /// without such a chapter sees [body] appended to its end, where a
  /// line that says what it is — a `- [ ]`, an `@`, a `!` or a `&` —
  /// keeps its meaning wherever it lies.
  static String replaceSection(
    String content,
    String body,
    String sectionHeaderRegex,
  ) =>
      _keepingLineEndings(
          content, (c) => _replaceSection(c, body, sectionHeaderRegex));

  static String _replaceSection(
    String content,
    String body,
    String sectionHeaderRegex,
  ) {
    final text = body.trim();
    if (sectionHeaderRegex.isEmpty) return _appendAtEnd(content, text);

    try {
      final regex = RegExp(sectionHeaderRegex, multiLine: true);
      final lines = content.split('\n');
      final range = _findSection(lines, regex);
      if (!range.found) return _appendAtEnd(content, text);
      return [
        // The header, then the new body between blank lines, so the
        // chapter keeps the shape the template gives it.
        ...lines.sublist(0, range.headerIndex + 1),
        if (text.isNotEmpty) ...['', text],
        '',
        ...lines.sublist(range.endExclusive),
      ].join('\n');
    } catch (e) {
      CoreLog.e('DailyContentHelper: error replacing a section', error: e);
      return content;
    }
  }
}
