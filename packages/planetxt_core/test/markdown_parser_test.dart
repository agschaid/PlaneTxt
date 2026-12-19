import 'package:test/test.dart';
import 'package:planetxt_core/planetxt_core.dart';

const _date = '20261212';
const _logsPattern = r'^#{1,2}\s+.*(Journal|Logs?)';

/// The four helpers below serve the characterisation groups at the end of
/// this file: they render a whole parse as one readable line, so a test can
/// show what every line of a day file was attributed to.

/// One entry per event, as `hh:mm title|description`, or `@ title|...` for an
/// all-day one; `⏎` marks a newline the description carries.
List<String> _eventsOf(String content) =>
    MarkdownParser.parseEvents(_date, content)
        .map((e) =>
            '${e.isAllDay ? '@' : e.formattedTime} ${e.displayTitle}|'
            '${e.description.replaceAll('\n', '⏎')}')
        .toList();

/// One entry per task, as `line index:text` in the whole file; `|` shows a
/// description and `⏎` a newline it carries, as for an event.
List<String> _todosOf(String content) => MarkdownParser.parseTasks(content)
    .map((t) => '${t.line}:${t.text}${_suffix(t.description)}')
    .toList();

/// One entry per log or note, as its text, with `|` and `⏎` around a
/// description, as for an event.
List<String> _notesOf(String content) =>
    _linesOf(MarkdownParser.parseNotes(content));

List<String> _logsOf(String content) => _linesOf(MarkdownParser.parseFreeText(
      content,
      logHeaderRegex: _logsPattern,
    ).logs);

List<String> _linesOf(List<DayLine> lines) =>
    lines.map((l) => '${l.text}${_suffix(l.description)}').toList();

/// What the day keeps as logs and as notes, in the readable form of the
/// helpers above. [logHeaderRegex] decides which lines are logs; the pattern
/// the app ships with is the default, and `null` leaves the day with notes
/// only. [notesHeaderRegex] and [notesOnlyInNotesChapter] say which chapter
/// holds the lines that say nothing about themselves.
({List<String> logs, List<String> notes}) _freeText(
  String content, {
  String? logHeaderRegex = _logsPattern,
  String? notesHeaderRegex,
  bool notesOnlyInNotesChapter = false,
}) {
  final text = MarkdownParser.parseFreeText(content,
      logHeaderRegex: logHeaderRegex,
      notesHeaderRegex: notesHeaderRegex,
      notesOnlyInNotesChapter: notesOnlyInNotesChapter);
  return (logs: _linesOf(text.logs), notes: _linesOf(text.notes));
}

/// What the day shows under a line of its own, in the readable form the
/// helpers above use: nothing when there is none, so a pin says no more than
/// it has to.
String _suffix(String description) => description.isEmpty
    ? ''
    : '|${description.replaceAll('\n', '⏎')}';

void main() {
  group('MarkdownParser.parseTasks', () {
    test('parses unchecked and checked todos', () {
      const content = '''
# Tasks
- [ ] buy milk
- [x] call mom
* [ ] star bullet
+ [x] plus bullet
''';
      final tasks = MarkdownParser.parseTasks(content);
      expect(tasks.length, 4);
      expect(tasks[0].text, 'buy milk');
      expect(tasks[0].isCompleted, isFalse);
      expect(tasks[1].text, 'call mom');
      expect(tasks[1].isCompleted, isTrue);
      expect(tasks[2].isCompleted, isFalse);
      expect(tasks[3].isCompleted, isTrue);
    });

    test('tolerates indentation and spaces inside brackets', () {
      const content = '  - [ x ] indented done\n\t- [  ] tab todo';
      final tasks = MarkdownParser.parseTasks(content);
      expect(tasks.length, 2);
      expect(tasks[0].isCompleted, isTrue);
      expect(tasks[1].isCompleted, isFalse);
    });

    test('ignores non-todo lines and empty checkboxes without text', () {
      const content = '''
just a note
- a bullet
- [ ]
# header
''';
      expect(MarkdownParser.parseTasks(content), isEmpty);
    });

    test('returns empty list for empty content', () {
      expect(MarkdownParser.parseTasks(''), isEmpty);
    });
  });

  group('MarkdownParser.parseEvents', () {
    test('parses event lines with @HH:MM', () {
      const content = '''
## Events
- @09:30 standup meeting
- @14:05 dentist
''';
      final events = MarkdownParser.parseEvents('20260710', content);
      expect(events.length, 2);
      expect(events[0].title, 'standup meeting');
      expect(events[0].time, DateTime(2026, 7, 10, 9, 30));
      expect(events[1].time, DateTime(2026, 7, 10, 14, 5));
    });

    test('accepts single-digit hour', () {
      final events =
          MarkdownParser.parseEvents('20260710', '- @9:00 breakfast');
      expect(events.length, 1);
      expect(events[0].time!.hour, 9);
    });

    test('ignores @time mentions without a bullet', () {
      final events = MarkdownParser.parseEvents(
          '20260710', 'meet me at @9:00 tomorrow');
      expect(events, isEmpty);
    });

    test('collects following lines as description, stopping at blank/todo',
        () {
      const content = '''
- @10:00 review
  bring the notes
  room 4B

- @11:00 next
''';
      final events = MarkdownParser.parseEvents('20260710', content);
      expect(events.length, 2);
      expect(events[0].description, 'bring the notes\nroom 4B');
      expect(events[1].description, isEmpty);
    });

    test('returns empty list for an invalid date string', () {
      expect(MarkdownParser.parseEvents('not-a-date', '- @10:00 x'), isEmpty);
    });
  });

  group('all-day events', () {
    test('a bullet, an @ and a space: an event with no time', () {
      final events = MarkdownParser.parseEvents(_date, '- @ birthday');
      expect(events.length, 1);
      expect(events.single.title, 'birthday');
      expect(events.single.isAllDay, isTrue);
      expect(events.single.time, isNull);
    });

    test('is read in the order it was written, among the timed ones', () {
      const content = '''
- @10:00 dentist
- @ birthday
- @09:00 standup
''';
      final events = MarkdownParser.parseEvents(_date, content);
      expect(events.map((e) => e.title), ['dentist', 'birthday', 'standup']);
    });

    test('holds what is indented under it, as every item does', () {
      const content = '''
- @ birthday
  call mum

- @10:00 dentist
''';
      final events = MarkdownParser.parseEvents(_date, content);
      expect(events.first.description, 'call mum');
      expect(events.last.description, isEmpty);
    });

    test('is no event when the marker says nothing', () {
      expect(MarkdownParser.parseEvents(_date, '- @'), isEmpty);
      expect(MarkdownParser.parseEvents(_date, '- @ \n  indented'), isEmpty);
      // The bare marker is a line of the day, as any prose, and holds nothing.
      expect(_notesOf('- @\n  indented'), ['@', 'indented']);
    });

    test('needs a space after the marker: @alice is prose', () {
      expect(MarkdownParser.parseEvents(_date, '- @alice'), isEmpty);
      expect(_notesOf('- @alice'), ['@alice']);
    });

    test('needs a bullet: a stray @ in prose is no event', () {
      expect(MarkdownParser.parseEvents(_date, 'meet @ bob later'), isEmpty);
    });

    test('BASELINE: a time after the marker is text, not a time', () {
      // `@ 10:00 x` is a marker with a space, so its whole text is `10:00 x`.
      final events = MarkdownParser.parseEvents(_date, '- @ 10:00 x');
      expect(events.single.isAllDay, isTrue);
      expect(events.single.title, '10:00 x');
    });

    test('is a line of its own and a description of the block around it', () {
      const content = '''
- @10:00 conference
  - @ lunch with Sam
''';
      final events = MarkdownParser.parseEvents(_date, content);
      expect(events.map((e) => e.title), ['conference', 'lunch with Sam']);
      // The block holds the line as it was written, marker and all, as it
      // does for any item written inside another one's description.
      expect(events.first.description, '- @ lunch with Sam');
    });
  });

  group('isEventLine', () {
    test('answers for a timed event and for an all-day one', () {
      expect(MarkdownParser.isEventLine('- @10:00 a'), isTrue);
      expect(MarkdownParser.isEventLine('- @ a'), isTrue);
      expect(MarkdownParser.isEventLine('  - @ a'), isTrue);
      expect(MarkdownParser.isEventLine('- @'), isFalse);
      expect(MarkdownParser.isEventLine('- @a'), isFalse);
      expect(MarkdownParser.isEventLine('@ a'), isFalse);
      expect(MarkdownParser.isEventLine('- [ ] a'), isFalse);
    });
  });

  group('the order the events of a day stand in', () {
    test('an event with no time stands before every time of the day', () {
      expect(MarkdownParser.eventOrderOf('- @ birthday'), -1);
      expect(MarkdownParser.eventOrderOf('- @00:00 x'), 0);
      expect(MarkdownParser.eventOrderOf('- @09:05 x'), 545);
      expect(MarkdownParser.eventOrderOf('- @23:59 x'), 1439);
    });

    test('an event line and an event read agree on where it stands', () {
      for (final line in ['- @ birthday', '- @00:00 x', '- @14:05 x']) {
        final event = MarkdownParser.parseEvents(_date, line).single;
        expect(MarkdownParser.eventOrderOf(line), event.orderMinutes,
            reason: line);
      }
    });

    test('a block is sorted by its event line, not by its description', () {
      final ordered = MarkdownParser.sortedEventBlocks([
        '- @10:00 dentist\n  bring the card',
        '- @ birthday\n  call mum',
      ]);
      expect(ordered, [
        '- @ birthday\n  call mum',
        '- @10:00 dentist\n  bring the card',
      ]);
    });

    test('events sharing a place keep the order they were written in', () {
      final ordered = MarkdownParser.sortedEventBlocks([
        '- @10:00 dentist',
        '- @ birthday',
        '- @10:00 standup',
        '- @ holiday',
        '- @08:00 run',
      ]);
      expect(ordered, [
        '- @ birthday',
        '- @ holiday',
        '- @08:00 run',
        '- @10:00 dentist',
        '- @10:00 standup',
      ]);
    });
  });

  group('MarkdownParser.parseNotes', () {
    test('keeps free text and plain bullets, strips markers', () {
      const content = '''
# Header
- [ ] a todo
- @10:00 an event
- plain bullet note
free text line
''';
      final notes = _notesOf(content);
      expect(notes, ['plain bullet note', 'free text line']);
    });
  });

  group('line classifiers', () {
    test('isTodoLine', () {
      expect(MarkdownParser.isTodoLine('- [ ] x'), isTrue);
      expect(MarkdownParser.isTodoLine('- [x] x'), isTrue);
      expect(MarkdownParser.isTodoLine('- x'), isFalse);
    });

    test('isDoneTodoLine', () {
      expect(MarkdownParser.isDoneTodoLine('- [x] x'), isTrue);
      expect(MarkdownParser.isDoneTodoLine('- [X] x'), isTrue);
      expect(MarkdownParser.isDoneTodoLine('  - [x] x'), isTrue);
      expect(MarkdownParser.isDoneTodoLine('- [ ] x'), isFalse);
      expect(MarkdownParser.isDoneTodoLine('- x'), isFalse);
    });

    test('isEventLine', () {
      expect(MarkdownParser.isEventLine('- @10:00 x'), isTrue);
      expect(MarkdownParser.isEventLine('- 10:00 x'), isFalse);
      expect(MarkdownParser.isEventLine('@10:00 x'), isFalse);
    });
  });

  group('CRLF line endings', () {
    const crlf = '# Todos\r\n- [ ] buy milk\r\n- [x] call mom\r\n'
        '# Events\r\n- @09:30 Standup\r\n  room 4\r\n';

    test('parses tasks from a file edited on Windows', () {
      final tasks = MarkdownParser.parseTasks(crlf);
      expect(tasks.map((t) => t.text), ['buy milk', 'call mom']);
      expect(tasks.map((t) => t.isCompleted), [false, true]);
    });

    test('parses events and their descriptions', () {
      final events = MarkdownParser.parseEvents('20261011', crlf);
      expect(events.single.title, 'Standup');
      expect(events.single.time, DateTime(2026, 10, 11, 9, 30));
      expect(events.single.description, 'room 4');
    });

    test('keeps tasks and events out of the notes', () {
      final notes = _notesOf(crlf);
      expect(notes.where((n) => n.contains('milk') || n.contains('Standup')),
          isEmpty);
    });
  });
  group('uppercase X', () {
    test('a todo checked with [X] is done', () {
      final tasks = MarkdownParser.parseTasks('- [X] done\n- [ ] open');
      expect(tasks.map((t) => t.isCompleted), [true, false]);
      expect(MarkdownParser.isTodoLine('- [X] done'), isTrue);
    });

    test('a [X] todo stays out of the notes', () {
      expect(_notesOf('- [X] done'), isEmpty);
    });
  });

  group('MarkdownParser.parseTasks line index', () {
    test('records the line of each task', () {
      final tasks =
          MarkdownParser.parseTasks('# Todos\r\n- [ ] a\r\ntext\r\n- [x] b');
      expect(tasks.map((t) => t.line), [1, 3]);
    });
  });

  group('every line the day lists knows where it stands', () {
    // A screen that lists a line has to be able to take the person back to it,
    // which is the whole reason a parsed item carries its line at all.
    test('an event carries the line it was read from', () {
      final events = MarkdownParser.parseEvents(
          '20261011', '# Events\r\n- @09:00 standup\r\n\r\n- @10:00 review');
      expect(events.map((e) => e.line), [1, 3]);
    });

    test('a log and a note carry theirs, marked or not', () {
      final text = MarkdownParser.parseFreeText(
        '# Logs\nran 5 km\n\n# Notes\n- & idea\n',
        logHeaderRegex: r'^#{1,2}\s+.*(Journal|Logs?)',
      );
      expect(text.logs.map((l) => l.line), [1]);
      expect(text.notes.map((l) => l.line), [4]);
    });

    test('an event no day was read from says so', () {
      expect(
          CalendarEvent(
                  title: 'imported',
                  time: null,
                  description: '',
                  date: '20261011')
              .line,
          -1);
    });
  });

  group('event descriptions', () {
    test('are not repeated in the notes', () {
      const content = '''
# Events
- @10:00 review
  bring the notes

# Notes
call the bank
''';
      expect(_notesOf(content), ['call the bank']);
    });

    test('stop at the next header', () {
      const content = '# Events\n- @10:00 review\n# Todos\n- [ ] a';
      final events = MarkdownParser.parseEvents('20261011', content);
      expect(events.single.description, isEmpty);
    });

    test('keep every indented line, but at most 4 loose ones', () {
      final indented = List.generate(6, (i) => '  line $i').join('\n');
      final loose = List.generate(6, (i) => 'line $i').join('\n');

      final long =
          MarkdownParser.parseEvents('20261011', '- @10:00 a\n$indented');
      final short = MarkdownParser.parseEvents('20261011', '- @10:00 a\n$loose');

      expect(long.single.description.split('\n'), hasLength(6));
      expect(short.single.description.split('\n'), hasLength(4));
      expect(_notesOf('- @10:00 a\n$loose'), ['line 4', 'line 5']);
    });

    test('blockEnd points past the description', () {
      final lines = ['- @10:00 a', '  desc', '- @11:00 b', '', 'text'];
      expect(MarkdownParser.blockEnd(lines, 0), 2);
      expect(MarkdownParser.blockEnd(lines, 2), 3);
    });
  });

  group('MarkdownParser.parseFreeText', () {
    const logHeader = r'^#{1,2}\s+.*(Journal|Logs?)';
    const content = '''
# 📅 Events
- @09:30 Standup
  room 4

# ✅ Todos
- [ ] book train

# 📝 Logs
- 08:10 morning run
felt good

# 🗒️ Notes
idea: plain text
''';

    test('puts the logs section apart from the notes', () {
      final text = _freeText(content, logHeaderRegex: logHeader);
      expect(text.logs, ['08:10 morning run', 'felt good']);
      expect(text.notes, ['idea: plain text']);
    });

    test('without a logs pattern, everything is a note', () {
      final text = _freeText(content, logHeaderRegex: null);
      expect(text.logs, isEmpty);
      expect(text.notes,
          ['08:10 morning run', 'felt good', 'idea: plain text']);
    });

    test('an invalid pattern falls back to notes only', () {
      final text = _freeText(content, logHeaderRegex: '(');
      expect(text.logs, isEmpty);
      expect(text.notes, hasLength(3));
    });
  });

  group('how far a chapter reaches', () {
    const logHeader = r'^#{1,2}\s+.*(Journal|Logs?)';

    test('a sub-chapter is part of the chapter above it', () {
      final text = _freeText('''
# 📝 Logs
a line of the chapter
## Yesterday
a line of a sub-chapter
''', logHeaderRegex: logHeader);
      expect(text.logs, [
        'a line of the chapter',
        'a line of a sub-chapter',
      ]);
      expect(text.notes, isEmpty);
    });

    test('a chapter as deep as the chapter is the next one', () {
      final text = _freeText('''
## Journal
a log
## Todos
prose of the todos chapter
''', logHeaderRegex: logHeader);
      expect(text.logs, ['a log']);
      expect(text.notes, ['prose of the todos chapter']);
    });

    test('a shallower header closes the chapter', () {
      final text = _freeText('''
## Journal
a log
### deep in the logs
still a log
# Something else
prose again
''', logHeaderRegex: logHeader);
      expect(text.logs, ['a log', 'still a log']);
      expect(text.notes, ['prose again']);
    });

    test('only the first chapter the pattern names holds the logs', () {
      final text = _freeText('''
# 📝 Logs
the logs
# 🗒️ Notes
a note
# 📝 Logs
prose of a second chapter of the same name
''', logHeaderRegex: logHeader);
      expect(text.logs, ['the logs']);
      expect(text.notes, [
        'a note',
        'prose of a second chapter of the same name',
      ]);
    });

    test('a sub-chapter named by the pattern is no second chapter', () {
      final text = _freeText('''
# 📝 Logs
the logs
### 📝 Logs
a log under a sub-chapter of the same name
''', logHeaderRegex: logHeader);
      expect(text.logs, [
        'the logs',
        'a log under a sub-chapter of the same name',
      ]);
    });

    test('a marker still says what a line is inside a sub-chapter', () {
      final text = _freeText('''
# 📝 Logs
## Yesterday
- ! a log says so
- & and a note says so
prose
''', logHeaderRegex: logHeader);
      expect(text.logs, ['a log says so', 'prose']);
      expect(text.notes, ['and a note says so']);
    });
  });

  group('MarkdownParser.headerLevel', () {
    test('counts the hashes of a header', () {
      expect(MarkdownParser.headerLevel('# One'), 1);
      expect(MarkdownParser.headerLevel('###### Six'), 6);
      expect(MarkdownParser.headerLevel('   ## Indented'), 2);
    });

    test('is nothing for a line that is no header', () {
      expect(MarkdownParser.headerLevel('plain prose'), 0);
      expect(MarkdownParser.headerLevel('#nospace'), 0);
      expect(MarkdownParser.headerLevel('####### Seven'), 0);
      expect(MarkdownParser.headerLevel(''), 0);
    });
  });

  group('the notes chapter as the only home of an unmarked line', () {
    const notesPattern = r'^#{1,2}\s+.*Notes?';

    const day = '''
prose above every chapter

# ✅ Todos
- [ ] buy milk
prose of the todos chapter

# 📝 Logs
a line of the logs

# 🗒️ Notes
an idea
### Ideas
a line of a sub-chapter

- & a note says what it is, wherever it sits
- ! a log says what it is, wherever it sits
''';

    test('says nothing while the day is not asked to', () {
      // The pattern is there, the switch is off: the day reads as it always
      // did, and every prose line is a note.
      final text = _freeText(day, notesHeaderRegex: notesPattern);
      expect(text.logs, [
        'a line of the logs',
        'a log says what it is, wherever it sits',
      ]);
      expect(text.notes, [
        'prose above every chapter',
        'prose of the todos chapter',
        'an idea',
        'a line of a sub-chapter',
        'a note says what it is, wherever it sits',
      ]);
    });

    test('holds the unmarked lines of its own, and nobody else’s', () {
      final text = _freeText(day,
          notesHeaderRegex: notesPattern, notesOnlyInNotesChapter: true);
      // A line that is prose is in neither list: the day reads it and keeps it
      // to itself.
      expect(text.logs, [
        'a line of the logs',
        'a log says what it is, wherever it sits',
      ]);
      expect(text.notes, [
        'an idea',
        'a line of a sub-chapter',
        'a note says what it is, wherever it sits',
      ]);
    });

    test('leaves no implicit note to a day that has no such chapter', () {
      final text = _freeText('''
# ✅ Todos
- [ ] buy milk
prose of the todos chapter

# 📝 Logs
a line of the logs

- & a note says what it is
''', notesHeaderRegex: notesPattern, notesOnlyInNotesChapter: true);
      expect(text.logs, ['a line of the logs']);
      expect(text.notes, ['a note says what it is']);
    });

    test('is every day’s chapter when the pattern says nothing', () {
      // A setting the reader cannot read hides no note: the day keeps its
      // unmarked lines as notes, as it always did.
      for (final pattern in [null, '', '(']) {
        final text = _freeText('# Notes\nan idea\n\nprose elsewhere\n',
            notesHeaderRegex: pattern, notesOnlyInNotesChapter: true);
        expect(text.logs, isEmpty);
        expect(text.notes, ['an idea', 'prose elsewhere']);
      }
    });
  });

  group('an explicit marker says what a line is', () {
    ({List<String> logs, List<String> notes}) freeText(String content) =>
        _freeText(content);

    // The same two lines, one of each marker, in the places a day has for
    // them: inside an event's description, in the logs chapter, in the notes
    // chapter, and among the logs with no chapter to help it.
    const day = '''
# 📅 Events
- @09:30 Standup
    - ! stood up

# ✅ Todos
- [x] Review pull request

# 📝 Logs
- ! bought the milk
- & a note among the logs
a line without a marker

# 🗒️ Notes
- & one idea
plain prose
''';

    test('a marker says log or note wherever the line sits', () {
      // `- &` in the logs chapter is a note, prose in it is still a log: the
      // marker is said, so the chapter has nothing left to decide.
      expect(freeText(day).logs, [
        'stood up',
        'bought the milk',
        'a line without a marker',
      ]);
      expect(freeText(day).notes, [
        'a note among the logs',
        'one idea',
        'plain prose',
      ]);
      expect(_todosOf(day), ['5:Review pull request']);
    });

    test('a marker in a description is the event text and a line of the day',
        () {
      // Dual membership, as for a task or another event written there.
      expect(_eventsOf(day), ['09:30 Standup|- ! stood up']);
      expect(freeText(day).logs.first, 'stood up');
    });

    test('placement still decides for a line that has no marker', () {
      const content = '''
# 📝 Logs
a log by placement
# 🗒️ Notes
a note by placement
''';
      expect(freeText(content).logs, ['a log by placement']);
      expect(freeText(content).notes, ['a note by placement']);
    });

    test('the marker needs a bullet, and a space or nothing after it', () {
      // Prose that only looks like a marker is left alone.
      expect(freeText('- !bought the milk').notes, ['!bought the milk']);
      expect(freeText('- !! shouted').notes, ['!! shouted']);
      expect(freeText('& no bullet').notes, ['& no bullet']);
      expect(freeText('- !no space & nor one').notes,
          ['!no space & nor one']);
      expect(freeText('* ! star').logs, ['star']);
      expect(freeText('\t- ! tabbed').logs, ['tabbed']);
    });

    test('a marker without its text says nothing at all', () {
      // Like an empty checkbox, which is neither a task nor a note. Inside a
      // description the line stays the event's own text.
      expect(freeText('- !').logs, isEmpty);
      expect(freeText('- !').notes, isEmpty);
      expect(freeText('- & ').logs, isEmpty);
      expect(freeText('- & ').notes, isEmpty);
      const block = '- @10:00 a\n    - !\n    tail';
      expect(freeText(block).logs, isEmpty);
      expect(freeText(block).notes, isEmpty);
      expect(_eventsOf(block), ['10:00 a|- !⏎tail']);
    });

    test('the marker is the outermost thing on its line', () {
      // `- ! @10:00 ten` is a log about ten o'clock, not the ten o'clock
      // event, and its text keeps whatever shape comes after the marker.
      expect(freeText('- ! @10:00 ten').logs, ['@10:00 ten']);
      expect(_eventsOf('- ! @10:00 ten'), isEmpty);
      expect(freeText('- ! [ ] bracket').logs, ['[ ] bracket']);
      expect(_todosOf('- ! [ ] bracket'), isEmpty);
      expect(_eventsOf('- @10:00 ! ten'), ['10:00 ! ten|']);
      expect(freeText('- @10:00 ! ten').logs, isEmpty);
    });

    test('a marker ends a description as any other item does', () {
      // It is a line of the day at the event's own level, not lazy prose, so
      // 10:00 keeps nothing and the marker keeps its own meaning.
      const content = '- @10:00 a\n- ! a log\n- @23:59 marker';
      expect(_eventsOf(content), ['10:00 a|', '23:59 marker|']);
      expect(freeText(content).logs, ['a log']);
    });

    test('a marker deeper than its event belongs to the block around it too',
        () {
      const content = '''
- @10:00 a
    prose
    - & deep note
    more prose
''';
      expect(_eventsOf(content), ['10:00 a|prose⏎- & deep note⏎more prose']);
      expect(freeText(content).notes, ['deep note']);
    });

    test('both line endings read their markers', () {
      expect(freeText('- ! one\r\n- & two').logs, ['one']);
      expect(freeText('- ! one\r\n- & two').notes, ['two']);
    });

    test('isLogLine and isNoteLine know the shapes', () {
      expect(MarkdownParser.isLogLine('- ! a log'), isTrue);
      expect(MarkdownParser.isLogLine('- !'), isTrue);
      expect(MarkdownParser.isLogLine('* ! star'), isTrue);
      expect(MarkdownParser.isLogLine('- !no space'), isFalse);
      expect(MarkdownParser.isLogLine('- & a note'), isFalse);
      expect(MarkdownParser.isLogLine('- [ ] a task'), isFalse);
      expect(MarkdownParser.isNoteLine('- & a note'), isTrue);
      expect(MarkdownParser.isNoteLine('& no bullet'), isFalse);
      expect(MarkdownParser.isNoteLine('- &no space'), isFalse);
      expect(MarkdownParser.isNoteLine('- ! a log'), isFalse);
    });
  });

  // --- Characterisation groups -------------------------------------------
  //
  // What the parser does TODAY, including the corners that are plainly wrong,
  // so that changing the rules for description blocks, todos and notes stays a
  // deliberate act. Expectations were taken from the current implementation,
  // not from the intended design, and each test name carries the verdict:
  //
  //   BUG:      text is silently attributed to something else than where the
  //             user put it, or disappears from where it is rendered.
  //   QUIRK:    defensible, but not what a reader of the file would expect.
  //   BASELINE: intended behaviour, pinned here to protect a refactor.
  //
  // One of these failing means behaviour changed on purpose: re-read the
  // comment and update the expectation, never the implementation, to fix it.

  group('what joins a description, and what does not', () {
    test('BASELINE: indented lines join the description, however many', () {
      final content = '- @10:00 a\n'
          '${List.generate(6, (i) => '    l$i').join('\n')}';
      expect(_eventsOf(content), ['10:00 a|l0⏎l1⏎l2⏎l3⏎l4⏎l5']);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: at most 4 unindented lines keep a description alive', () {
      final content = '- @10:00 a\n'
          '${List.generate(6, (i) => 'l$i').join('\n')}';
      expect(_eventsOf(content), ['10:00 a|l0⏎l1⏎l2⏎l3']);
      expect(_notesOf(content), ['l4', 'l5']);
    });

    test('BASELINE: only unindented lines spend the budget', () {
      // The 4-line budget is for the lazy lines of the loose rule; a line that
      // reaches deeper than the event is its description however many there
      // have been, so it leaves that budget untouched.
      const content = '''
- @10:00 a
    d0
    d1
    d2
loose0
loose1
''';
      expect(_eventsOf(content), ['10:00 a|d0⏎d1⏎d2⏎loose0⏎loose1']);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: four unindented lines are the whole budget', () {
      const content = '''
- @10:00 a
    d0
loose0
loose1
loose2
loose3
loose4
''';
      expect(_eventsOf(content), ['10:00 a|d0⏎loose0⏎loose1⏎loose2⏎loose3']);
      expect(_notesOf(content), ['loose4']);
    });

    test('BASELINE: the budget restarts at every event line', () {
      const content = '''
- @10:00 a
l0
l1
l2
l3
- @11:00 b
l4
''';
      expect(_eventsOf(content), ['10:00 a|l0⏎l1⏎l2⏎l3', '11:00 b|l4']);
    });

    test('QUIRK: a bullet at the event indent ends the block, joins the notes',
        () {
      const content = '- @10:00 a\n- plain sibling\n- @11:00 b';
      expect(_eventsOf(content), ['10:00 a|', '11:00 b|']);
      expect(_notesOf(content), ['plain sibling']);
    });

    test('QUIRK: prose at the event indent belongs to the event above it', () {
      // `prose` reads like a sentence between two events, and 11:00 is the
      // one that owns it, because the loose rule looks upwards.
      const content = '''
- @10:00 a
    d1
- @11:00 b
prose
- @12:00 c
''';
      expect(_eventsOf(content), ['10:00 a|d1', '11:00 b|prose', '12:00 c|']);
      expect(_notesOf(content), isEmpty);
    });
  });

  group('a block holds whatever is indented under its event', () {
    test('BASELINE: the outer event takes the whole block, the nested one its '
        'own lines', () {
      // The shape a user writes: one long note about the 10:00 event that
      // happens to mention 11:00 as a sub-item. Both are events of the day,
      // and each holds what is written under it — 10:00 everything, 11:00 the
      // line indented deeper than itself.
      const content = '''
- @10:00 text
    paragraph
    - @11:00 the end
       maybe grab some food
    end text
''';
      expect(_eventsOf(content), [
        '10:00 text|paragraph⏎- @11:00 the end⏎maybe grab some food⏎end text',
        '11:00 the end|maybe grab some food',
      ]);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: an indented event is its parent text and an event', () {
      // The example from the design discussion: the indented run is one note
      // about the 10:00 event, so every line of it stays with 10:00 — the
      // `@11:00` line as text — while the day still lists 11:00 as an event
      // and the checkbox as a task of its own.
      const content = '''
- @10:00 lots of stuff
    Additional text
    - @11:00 this could be the end
    - [ ] this is what I'll need to do
    Additional text 2
''';
      expect(_eventsOf(content), [
        '10:00 lots of stuff|Additional text'
            '⏎- @11:00 this could be the end'
            "⏎- [ ] this is what I'll need to do"
            '⏎Additional text 2',
        '11:00 this could be the end|',
      ]);
      expect(_todosOf(content), ["3:this is what I'll need to do"]);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: a nested event holds the lines deeper than it', () {
      // The block of the event that opened it keeps everything, so the two
      // descriptions overlap: `nested desc` is both events' text, and
      // `outer tail`, no deeper than the nested event, is only the outer one's.
      const content = '''
- @10:00 outer
    - @11:00 nested
        nested desc
    outer tail
''';
      expect(_eventsOf(content), [
        '10:00 outer|- @11:00 nested⏎nested desc⏎outer tail',
        '11:00 nested|nested desc',
      ]);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: a nested event holds its paragraphs, empty line and all',
        () {
      const content = '''
- @10:00 a
    - @11:00 b
        one

        two
    outer tail
''';
      expect(_eventsOf(content), [
        '10:00 a|- @11:00 b⏎one⏎⏎two⏎outer tail',
        '11:00 b|one⏎⏎two',
      ]);
    });

    test('BASELINE: prose that stops at the nested event is the outer one\'s',
        () {
      // The forgiving rule for unindented prose belongs to the day's own
      // items: a line that does not reach into a nested event is text of the
      // block around it, not of the nested one.
      const content = '''
- @10:00 a
    - @11:00 b
    loose prose
''';
      expect(_eventsOf(content), [
        '10:00 a|- @11:00 b⏎loose prose',
        '11:00 b|',
      ]);
    });

    test('BASELINE: three levels, each holding what is written under it', () {
      const content = '''
- @10:00 a
        both
    - @11:00 b
            mid
        - @12:00 c
            deep
''';
      expect(_eventsOf(content), [
        '10:00 a|both⏎- @11:00 b⏎mid⏎- @12:00 c⏎deep',
        '11:00 b|mid⏎- @12:00 c⏎deep',
        '12:00 c|deep',
      ]);
    });

    test('BASELINE: a header ends a nested block as it ends any other', () {
      const content = '''
- @10:00 a
    - @11:00 b
        mine
# ✅ Tasks
- [ ] t
''';
      expect(_eventsOf(content), ['10:00 a|- @11:00 b⏎mine', '11:00 b|mine']);
      expect(_todosOf(content), ['4:t']);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: a nested todo leaves the block in one piece', () {
      const content = '''
- @10:00 a
    keep
    - [ ] deep todo
    after todo
''';
      expect(_eventsOf(content), ['10:00 a|keep⏎- [ ] deep todo⏎after todo']);
      expect(_todosOf(content), ['2:deep todo']);
      expect(_notesOf(content), isEmpty);
    });

    test('QUIRK: a deeper bullet joins the description, marker included', () {
      // A sub-list is absorbed whole, and the `- ` survives into the
      // description text the day view renders.
      const content = '''
- @10:00 a
    - deep bullet
    deep prose
''';
      expect(_eventsOf(content), ['10:00 a|- deep bullet⏎deep prose']);
      expect(_notesOf(content), isEmpty);
    });

    test('QUIRK: a dedented line is still deeper than the event line', () {
      const content = '''
  - @10:00 indented event
      desc
    less indented
  - @11:00 sibling
''';
      expect(_eventsOf(content), [
        '10:00 indented event|desc⏎less indented',
        '11:00 sibling|',
      ]);
    });

    test('QUIRK: an indented header ends the block but is no chapter start',
        () {
      // `    # Logs` satisfies MarkdownParser.headerLine (leading whitespace
      // allowed) but not the logs pattern (which starts with `^#{1,2}`), so
      // the lines below it are notes and not logs.
      const content = '''
# Events
- @10:00 a
    prose
    # Logs
    more prose
- @11:00 b
''';
      expect(_eventsOf(content), ['10:00 a|prose', '11:00 b|']);
      expect(_logsOf(content), isEmpty);
      expect(_notesOf(content), ['more prose']);
    });

    test('BASELINE: "#nospace" is not a header, so it is description text', () {
      // DailyContentHelper ends a section on any trimmed line starting with
      // `#`; the parser needs whitespace after it. The two disagree here.
      const content = '- @10:00 a\n#nospace\n  after';
      expect(_eventsOf(content), ['10:00 a|#nospace⏎after']);
      expect(_notesOf(content), isEmpty);
    });
  });

  group('a task, a log or a note holds what is indented under it', () {
    test('a task holds what is written under it', () {
      const content = '''
# ✅ Todos
- [ ] book the train
    the 08:15 from platform 3
''';
      expect(_todosOf(content), ['1:book the train|the 08:15 from platform 3']);
      // The line went with its task: the day has no note left to show.
      expect(_notesOf(content), isEmpty);
    });

    test('a log and a note hold theirs, in their chapter or anywhere', () {
      const content = '''
# 📝 Logs
- ! morning run
    6 km along the river
- & one idea
    worth keeping
''';
      expect(_logsOf(content), ['morning run|6 km along the river']);
      expect(_notesOf(content), ['one idea|worth keeping']);
    });

    test('the unindented line under a task is still a line of the day', () {
      // An event has always reached the unindented line under it — see
      // "keep every indented line, but at most 4 loose ones" — and it is the
      // only one: what the day has to say for itself stays the day's.
      const content = '''
# ✅ Todos
- [ ] book the train
call the agency
''';
      expect(_todosOf(content), ['1:book the train']);
      expect(_notesOf(content), ['call the agency']);
    });

    test('several paragraphs, and an empty line that ends the block', () {
      // An empty line followed by an indented line is one paragraph more; one
      // followed by a line no deeper is the end, markdown knowing no lazy
      // paragraph.
      const content = '''
- ! morning run
    6 km along the river

    faster than last week

- & next
''';
      expect(_logsOf(content), [
        'morning run|6 km along the river⏎⏎faster than last week',
      ]);
      expect(_notesOf(content), ['next']);
    });

    test('a line that does not say what it is holds nothing', () {
      // A plain bullet is prose, so nothing opens a block here and every line
      // stays a note of the day — indented or not.
      const content = '''
# 🗒️ Notes
- a plain bullet
    indented prose under it
- another bullet
''';
      expect(_notesOf(content), [
        'a plain bullet',
        'indented prose under it',
        'another bullet',
      ]);
    });

    test('an item with nothing to say holds nothing', () {
      // An empty checkbox or marker is no item, and the lines under it belong
      // to the day rather than to an item nothing shows.
      expect(_todosOf('- [ ]\n    call the agency'), isEmpty);
      expect(_notesOf('- [ ]\n    call the agency'), ['call the agency']);
      expect(_logsOf('- !\n    6 km along the river'), isEmpty);
      expect(_notesOf('- !\n    6 km along the river'),
          ['6 km along the river']);
      expect(_notesOf('- &\n    an idea'), ['an idea']);
    });

    test('blocks nest, so a task in a log is a task of the day besides', () {
      const content = '''
- ! morning run
    - [ ] stretch afterwards
        hamstrings especially
    cold water
''';
      expect(_logsOf(content), [
        'morning run|- [ ] stretch afterwards⏎hamstrings especially'
            '⏎cold water',
      ]);
      expect(_todosOf(content), ['1:stretch afterwards|hamstrings especially']);
    });

    test('and a note in a task is a note of the day besides', () {
      const content = '''
- [ ] book the train
    - & the 08:15 is enough
        second class
    call the agency
''';
      expect(_todosOf(content), [
        '0:book the train|- & the 08:15 is enough⏎second class'
            '⏎call the agency',
      ]);
      expect(_notesOf(content), ['the 08:15 is enough|second class']);
    });

    test('every item is a block the writer steps over whole', () {
      final task = ['- [ ] a', '  desc', '- [ ] b'];
      expect(MarkdownParser.blockEnd(task, 0), 2);
      final log = ['- ! a', '  desc', '- & b'];
      expect(MarkdownParser.blockEnd(log, 0), 2);
      // A note takes the indented line and no loose one.
      final note = ['- & a', '  desc', 'tail'];
      expect(MarkdownParser.blockEnd(note, 0), 2);
    });

    test('both line endings carry a description', () {
      expect(_todosOf('- [ ] a\r\n  the 08:15'), ['0:a|the 08:15']);
      expect(_logsOf('- ! a\r\n  6 km'), ['a|6 km']);
    });
  });

  group('paragraphs: an indented line carries a block over empty lines', () {
    test('BASELINE: a description spans paragraphs, empty line and all', () {
      // What a description is made of: while the lines reach deeper than the
      // event, empty lines are part of its block, not the end of it.
      const content = '''
- @10:00 a
    para one

    para two
- @12:00 b
''';
      expect(_eventsOf(content), ['10:00 a|para one⏎⏎para two', '12:00 b|']);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: a whitespace-only line bridges a paragraph like a blank',
        () {
      const content = '- @10:00 a\n    one\n    \t \n    two';
      expect(_eventsOf(content), ['10:00 a|one⏎⏎two']);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: a run of blanks is bridged the same way', () {
      const content = '- @10:00 a\n\n\n    after blanks';
      expect(_eventsOf(content), ['10:00 a|after blanks']);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: an empty line is not bridged to an unindented line', () {
      // The lines the loose rule accepts are lazy continuation lines, and
      // markdown has no lazy paragraph: only real indentation crosses a blank.
      const content = '- @10:00 a\n\nplain after blank\n- @23:59 marker';
      expect(_eventsOf(content), ['10:00 a|', '23:59 marker|']);
      expect(_notesOf(content), ['plain after blank']);
    });

    test('BASELINE: a blank run before a header belongs to nobody', () {
      const content = '- @10:00 a\n    desc\n\n\n# Next';
      expect(_eventsOf(content), ['10:00 a|desc']);
      expect(_notesOf(content), isEmpty);
    });

    test('BASELINE: only a header or a dedent ends a bridged paragraph', () {
      // A task or another event found under an empty line is deeper than the
      // block's event, so it is the block's own text — and a task or an event
      // of the day besides. A header is a chapter boundary and ends it.
      expect(_eventsOf('- @10:00 a\n\n    - @11:00 b'), [
        '10:00 a|- @11:00 b',
        '11:00 b|',
      ]);
      expect(_eventsOf('- @10:00 a\n\n    # header'), ['10:00 a|']);
      expect(_eventsOf('  - @10:00 a\n      desc\n\n  level again'), [
        '10:00 a|desc',
      ]);
      expect(_todosOf('- @10:00 a\n\n    - [ ] task'), ['2:task']);
    });

    test('BASELINE: CRLF files behave exactly like LF ones', () {
      const content = '- @10:00 a\r\n    one\r\n\r\n    two\r\n- @11:00 b\r\n';
      expect(_eventsOf(content), ['10:00 a|one⏎⏎two', '11:00 b|']);
      expect(_notesOf(content), isEmpty);
    });
  });

  group('the chapter a line sits in is invisible to the parser', () {
    test('QUIRK: an event in the logs chapter eats the continuation lines', () {
      // The only reason this is visible at all is that logs and notes are
      // rendered from the same list the parser has to guess.
      const content = '''
# 📝 Logs
- @10:30 a logged event
      continuation
- 09:00 a log bullet
''';
      expect(_eventsOf(content), ['10:30 a logged event|continuation']);
      expect(_logsOf(content), ['09:00 a log bullet']);
    });

    test('QUIRK: the loose 4-line rule is live in every chapter', () {
      const content = '''
# 🗒️ Notes
- @10:30 noted event
loose one
loose two
- a note bullet
''';
      expect(_eventsOf(content), ['10:30 noted event|loose one⏎loose two']);
      expect(_notesOf(content), ['a note bullet']);
    });

    test('QUIRK: todos and events are found in every chapter alike', () {
      const content = '''
# ✅ Todos
- [ ] write the events
- @10:00 a stray event
    its description
''';
      expect(_todosOf(content), ['1:write the events']);
      expect(_eventsOf(content), ['10:00 a stray event|its description']);
    });

    test('what is indented under a todo is its description, not a note', () {
      const content = '''
# ✅ Todos
- [ ] first task
    continued task line
- [ ] second
''';
      expect(
          _todosOf(content), ['1:first task|continued task line', '3:second']);
      expect(_notesOf(content), isEmpty);
    });

    test('QUIRK: the logs chapter is only recognised at header level 1 or 2',
        () {
      // The default pattern is ^#{1,2}; a third level heading is a chapter
      // for the reader and plain text for the parser.
      const content = '### 📝 Logs\n- 08:00 woke\n# Notes\nidea';
      expect(_logsOf(content), isEmpty);
      expect(_notesOf(content), ['08:00 woke', 'idea']);
    });
  });

  group('notes text', () {
    test('QUIRK: only the first bullet marker is stripped', () {
      const content = '- - double bullet\n*   spaced star';
      expect(_notesOf(content), ['- double bullet', 'spaced star']);
    });

    test('BASELINE: an @HH:MM mention inside a description stays text', () {
      const content = '- @10:00 a\n  see @11:30 note';
      expect(_eventsOf(content), ['10:00 a|see @11:30 note']);
    });
  });

  group('times', () {
    test('BUG: an out-of-range time moves the event to another day', () {
      // DateTime normalises instead of rejecting, so `@25:70` leaves the day
      // it was written on, and the row shows 02:10, not what the user typed.
      final parsed = MarkdownParser.parseEvents(_date, '- @25:70 late');
      expect(parsed.single.time, DateTime(2026, 12, 13, 2, 10));
      expect(_eventsOf('- @25:70 late'), ['02:10 late|']);
    });

    test('BUG: an out-of-range file date moves events to another month', () {
      final parsed = MarkdownParser.parseEvents('20261301', '- @10:00 a');
      expect(parsed.single.time, DateTime(2027, 1, 1, 10));
    });

    test('QUIRK: near-miss time formats stay in the notes', () {
      const content = '''
- @1:5 no match
- @10:005 tail
- @10:00x boundary
''';
      expect(_eventsOf(content), isEmpty);
      expect(_notesOf(content), [
        '@1:5 no match',
        '@10:005 tail',
        '@10:00x boundary',
      ]);
    });

    test('BASELINE: two events at the same time are both kept', () {
      const content = '- @10:00 first\n- @10:00 second';
      expect(_eventsOf(content), ['10:00 first|', '10:00 second|']);
    });

    test('QUIRK: an event without a title survives with an empty one', () {
      const content = '- @10:00\n  desc only';
      expect(_eventsOf(content), ['10:00 |desc only']);
    });

    test('BASELINE: a line that is a todo and looks like an event is a todo',
        () {
      const content = '- [ ] call @10:00 now\n- @10:00 [ ] bracket';
      expect(_todosOf(content), ['0:call @10:00 now']);
      expect(_eventsOf(content), ['10:00 [ ] bracket|']);
    });
  });

  group('indentation is counted in characters', () {
    test('QUIRK: a tab is one indent level, so a tab block can overflow', () {
      // The event sits at two spaces, every tab line is one character wide:
      // none of them is "deeper", all of them run on the loose budget, and
      // the fifth one falls out of the description into the notes.
      final content = '  - @10:00 a\n'
          '${List.generate(5, (i) => '\tt$i').join('\n')}';
      expect(_eventsOf(content), ['10:00 a|t0⏎t1⏎t2⏎t3']);
      expect(_notesOf(content), ['t4']);
    });

    test('BASELINE: a tab is deeper than nothing', () {
      const content = '- @10:00 a\n\tdesc with tab\n  two spaces';
      expect(_eventsOf(content), ['10:00 a|desc with tab⏎two spaces']);
    });
  });

  group('MATRIX: one shape under an event, in every combination', () {
    // Each row puts `inner` between an event and a marker event, so a rule
    // that reaches too far shows up as the marker losing its own line. Every
    // future description rule has to say what each row does.
    final rows = <({
      String name,
      String inner,
      List<String> events,
      List<String> todos,
      List<String> notes,
    })>[
      (
        name: 'plain text at the event indent: description (loose rule)',
        inner: 'plain',
        events: ['10:00 a|plain', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'plain text indented: description',
        inner: '    deep',
        events: ['10:00 a|deep', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'plain text indented far more: description',
        inner: '        deeper',
        events: ['10:00 a|deeper', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'QUIRK: a bullet at the event indent: a note',
        inner: '- bullet',
        events: ['10:00 a|', '23:59 marker|'],
        todos: [],
        notes: ['bullet'],
      ),
      (
        name: 'a bullet indented: description, marker kept',
        inner: '    - bullet',
        events: ['10:00 a|- bullet', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'a star bullet indented: description too',
        inner: '    * star',
        events: ['10:00 a|* star', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'a todo at the event indent: a task',
        inner: '- [ ] task',
        events: ['10:00 a|', '23:59 marker|'],
        todos: ['1:task'],
        notes: [],
      ),
      (
        name: 'BASELINE: a todo indented: a task of the day and block text',
        inner: '    - [ ] task',
        events: ['10:00 a|- [ ] task', '23:59 marker|'],
        todos: ['1:task'],
        notes: [],
      ),
      (
        name: 'QUIRK: an empty checkbox is neither task, note nor description',
        inner: '- [ ]',
        events: ['10:00 a|', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'an event at the event indent: a second event',
        inner: '- @11:00 inner',
        events: ['10:00 a|', '11:00 inner|', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'BASELINE: an event indented: a second event and block text',
        inner: '    - @11:00 inner',
        events: ['10:00 a|- @11:00 inner', '11:00 inner|', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'a header at the event indent: ends the block',
        inner: '# Notes',
        events: ['10:00 a|', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'a header indented: ends the block as well',
        inner: '    # Notes',
        events: ['10:00 a|', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'a tab-indented line: deeper than the event, so description',
        inner: '\tprose',
        events: ['10:00 a|prose', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'BASELINE: one empty line then indented text: a second paragraph',
        inner: '\n    prose',
        events: ['10:00 a|prose', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'BASELINE: two empty lines then text: still one block',
        inner: '\n\n    prose',
        events: ['10:00 a|prose', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'BASELINE: a whitespace-only line bridges a paragraph alike',
        inner: '   \n    prose',
        events: ['10:00 a|prose', '23:59 marker|'],
        todos: [],
        notes: [],
      ),
      (
        name: 'BASELINE: an empty line to unindented text: the block ends',
        inner: '\nplain',
        events: ['10:00 a|', '23:59 marker|'],
        todos: [],
        notes: ['plain'],
      ),
    ];

    for (final row in rows) {
      test(row.name, () {
        final content = '- @10:00 a\n${row.inner}\n- @23:59 marker\n';
        expect(_eventsOf(content), row.events, reason: row.name);
        expect(_todosOf(content), row.todos, reason: row.name);
        expect(_notesOf(content), row.notes, reason: row.name);
      });
    }

    test('BASELINE: there is no anchor indent, only "deeper than the event"',
        () {
      // Any indentation is fine as long as it beats the event line: a future
      // "paragraph resumes at the anchor indent" rule has to pick one and
      // would reject the second line here.
      const content = '- @10:00 a\n    one\n        two\n  three';
      expect(_eventsOf(content), ['10:00 a|one⏎two⏎three']);
    });

    test('BASELINE: the events chapter is not special in any way', () {
      const block = '- @10:00 a\n    deep\nplain\n- @23:59 marker';
      const expected = ['10:00 a|deep⏎plain', '23:59 marker|'];
      for (final header in ['# 📅 Events', '# ✅ Todos', '# 📝 Logs', '']) {
        final content = header.isEmpty ? block : '$header\n$block';
        expect(_eventsOf(content), expected, reason: 'chapter "$header"');
      }
    });
  });

  group('blockEnd, the index the writer inserts at', () {
    test('BASELINE: it points just past the description', () {
      final lines = ['- @10:00 a', '  desc', '- @11:00 b', '  d2'];
      expect(MarkdownParser.blockEnd(lines, 0), 2);
      expect(MarkdownParser.blockEnd(lines, 2), 4);
    });

    test('BASELINE: it spans the empty lines of a multi-paragraph block', () {
      // The writer must not land inside a description: what the reader keeps,
      // the block end has to cover.
      final lines = ['- @10:00 a', '    para one', '', '    para two'];
      expect(MarkdownParser.blockEnd(lines, 0), 4);
    });

    test('BASELINE: it stops at the empty line that ends the block', () {
      final lines = ['- @10:00 a', '    para one', '', '- @11:00 b'];
      expect(MarkdownParser.blockEnd(lines, 0), 2);
    });

    test('QUIRK: it does not check that the index is an item line', () {
      final lines = ['# Events', '- @10:00 a', '  desc'];
      // A header index answers with the header's own next line ...
      expect(MarkdownParser.blockEnd(lines, 0), 1);
      // ... and a description index answers with the end of the block above.
      expect(MarkdownParser.blockEnd(lines, 2), 3);
    });
  });

  group('ownBlockEnd, the block a write removes with one item', () {
    test('an item inside a block takes its own lines and no more', () {
      const content = '- @10:00 outer\n    prose\n    - [ ] inner\n'
          '        its own\n    more prose';
      final lines = content.split('\n');
      // The inner task ends where its own description does ...
      expect(MarkdownParser.ownBlockEnd(lines, 2), 4);
      // ... while the writer's end steps over the block around it whole.
      expect(MarkdownParser.blockEnd(lines, 2), 5);
      // A line holding nothing of its own answers with the line after it.
      expect(MarkdownParser.ownBlockEnd(lines, 1), 2);
      expect(MarkdownParser.ownBlockEnd(lines, 3), 4);
    });
  });

  group('MarkdownParser.dedent, a block a Markdown reader may be handed', () {
    test('the indentation every line shares goes, the rest stays', () {
      final dedented = MarkdownParser.dedent([
        '    call the plumber',
        '    she takes cash only',
      ]);
      // Read as they stand these are an indented code block: four spaces are one
      // to Markdown, and a description is indented by about that much.
      expect(dedented, ['call the plumber', 'she takes cash only']);
    });

    test('a line deeper than its neighbours is still deeper', () {
      // This is the whole point of taking only what is shared: the extra step in
      // is the file saying one line sits inside the one above it.
      final dedented = MarkdownParser.dedent([
        '    - [ ] outer',
        '        - [ ] inner',
        '    back out',
      ]);
      expect(dedented, ['- [ ] outer', '    - [ ] inner', 'back out']);
    });

    test('spacing is answered empty and is never measured', () {
      // A blank line with a stray space on it would otherwise set the width
      // taken off every line of the block, and a paragraph would keep three
      // spaces of indentation it was never given.
      expect(MarkdownParser.dedent(['    prose', ' ', '    more']),
          ['prose', '', 'more']);
      expect(MarkdownParser.dedent(['\tprose', '  ', '\tmore']),
          ['prose', '', 'more']);
    });

    test('a block with nothing in it answers with nothing, line for line', () {
      expect(MarkdownParser.dedent([]), isEmpty);
      expect(MarkdownParser.dedent(['', '   ', '\t']), ['', '', '']);
    });

    test('a line with no indentation of its own is left where it stands', () {
      // The share of a block that has one line at the margin is nothing, which
      // is the honest answer: there is no indentation here to take away.
      expect(MarkdownParser.dedent(['prose', '    deeper']),
          ['prose', '    deeper']);
    });

    test('a tab is one step in, as it is everywhere the parser counts', () {
      // A Markdown reader would count a tab as four, but this parser counts
      // indentation in characters everywhere, and a body indented the same way
      // throughout dedents the same under either count.
      expect(MarkdownParser.dedent(['\tprose', '\t\tdeeper']),
          ['prose', '\tdeeper']);
    });
  });

  group('a line set aside behind >', () {
    test('no kind of line is in the day once it is set aside', () {
      const content = '''
- [ ] a todo, open
- [x] a todo, done
> - [ ] a todo, set aside
> - [x] a todo, set aside and done
- @10:00 an event
> - @11:00 an event, set aside
- @ an all day event
> - @ an all day event, set aside
- ! a log
> - ! a log, set aside
- & a note
> - & a note, set aside
''';
      expect(_todosOf(content), ['0:a todo, open', '1:a todo, done']);
      expect(_eventsOf(content), ['10:00 an event|', '@ an all day event|']);
      expect(_logsOf(content), ['a log']);
      expect(_notesOf(content), ['a note']);
    });

    test('the mark counts as one whatever spaces stand between the marks', () {
      for (final depth in ['>>', '> >', '>>>', '>  >']) {
        const body = '    - & a nested note';
        final content = '$depth - [ ] a todo\n$body';
        expect(_todosOf(content), isEmpty, reason: depth);
        expect(_notesOf(content), isEmpty, reason: depth);
      }
    });

    test('the prose a set-aside item holds goes with it, and stays held', () {
      // The trap this pins: were the line no longer the owner of its block,
      // its two prose lines would walk out of it as notes of their own.
      const content = '> - ! The meeting was wrong\n'
          '    Nothing they said held up\n'
          '    Especially the second part';
      expect(_logsOf(content), isEmpty);
      expect(_notesOf(content), isEmpty);
    });

    test('... and it goes with it from inside a shown item as well', () {
      // The body of a hidden line is that line's own: a hidden event written
      // inside a live todo leaves no prose in the todo's body.
      const content = '- [ ] Book tickets\n'
          '    Compare prices\n'
          '    > - @10:00 Call the agency\n'
          '            and what it was about\n'
          '    Finish the sheet';
      expect(_todosOf(content),
          ['0:Book tickets|Compare prices⏎Finish the sheet']);
    });

    test('what is nested in a set-aside item is the day’s and stays', () {
      const content = '> - [ ] Call the garage\n'
          '    Ask about the brakes\n'
          '    - & Bring the old part';
      expect(_todosOf(content), isEmpty);
      expect(_notesOf(content), ['Bring the old part']);
    });

    test('... until it is set aside as well, one line at a time', () {
      const content = '> - [ ] Call the garage\n'
          '    Ask about the brakes\n'
          '    > - & Bring the old part';
      expect(_todosOf(content), isEmpty);
      expect(_notesOf(content), isEmpty);
    });

    test('> > sets the whole block aside, the nested note included', () {
      const content = '>> - [ ] Call the garage\n'
          '    Ask about the brakes\n'
          '    - & Bring the old part\n'
          '        and what was written under it';
      expect(_todosOf(content), isEmpty);
      expect(_notesOf(content), isEmpty);
    });

    test('a set-aside line keeps the place its indentation gave it', () {
      // Behind the indentation ...
      const behind = '- [ ] Book tickets\n'
          '    Compare prices\n'
          '    - & The agency one\n'
          '    > - @10:00 Call the agency\n'
          '    >> - @11:00 Send the file\n'
          '            and the attachment\n'
          '- [ ] The next todo';
      expect(
          _todosOf(behind),
          [
            '0:Book tickets|Compare prices⏎- & The agency one',
            '6:The next todo',
          ]);
      expect(_eventsOf(behind), isEmpty);
      expect(_notesOf(behind), ['The agency one']);
      // ... and in front of it, with the indentation kept behind the mark,
      // the very same line is read in the very same place.
      const inFront = '- [ ] Book tickets\n'
          '    Compare prices\n'
          '    - & The agency one\n'
          '        > - @10:00 Call the agency\n'
          '    >> - @11:00 Send the file\n'
          '            and the attachment\n'
          '- [ ] The next todo';
      expect(_todosOf(inFront), _todosOf(behind));
      expect(_notesOf(inFront), _notesOf(behind));
    });

    test('a mark written over the margin spends the space it stands on', () {
      // The form to write: behind the indentation, so the line keeps the depth
      // it had while it showed.
      expect(MarkdownParser.indentBehind('    > - @10:00 a'), 4);
      // This one says the same: the mark stands in front, but the indentation
      // it left behind still counts.
      expect(MarkdownParser.indentBehind('>     - @10:00 a'), 4);
      // And this is the form to avoid: what the mark spends is exactly the
      // space that counted, so the line stands two deep instead of four.
      expect(MarkdownParser.indentBehind('>   - @10:00 a'), 2);
      // The day shows the line as little either way — but which block it then
      // belongs to is decided by those spaces, and that is what a write that
      // removes or inserts a line asks.
      const content = '- [ ] Book tickets\n'
          '    - & The agency one\n'
          '>   - @10:00 Call the agency\n'
          '        and what it was about';
      expect(_eventsOf(content), isEmpty);
      expect(_todosOf(content), ['0:Book tickets|- & The agency one']);
    });

    test('dead is dead: a set-aside line is no part of a description', () {
      const content = '- [ ] Book tickets\n'
          '    Compare prices\n'
          '    > - @10:00 Call the agency\n'
          '    Finish the sheet';
      expect(_todosOf(content),
          ['0:Book tickets|Compare prices⏎Finish the sheet']);
      expect(_eventsOf(content), isEmpty);
    });

    test('a quotation is no comment, and keeps its mark', () {
      const content = '> Churchill said it\n>\n> and so he did';
      expect(_notesOf(content),
          ['> Churchill said it', '>', '> and so he did']);
      expect(_todosOf(content), isEmpty);
    });

    test('an item behind a quotation is an item, and is set aside', () {
      const content = '> The checklist they sent:\n> - [ ] Sign the form';
      expect(_notesOf(content), ['> The checklist they sent:']);
      expect(_todosOf(content), isEmpty);
    });

    test('a set-aside header opens no chapter', () {
      const content = '## Anything\n> ## Logs\njust prose';
      expect(_freeText(content).logs, isEmpty);
      expect(_freeText(content).notes, ['> ## Logs', 'just prose']);
    });

    test('... and ends no block: it is a line of the description', () {
      const content = '- @09:00 meeting\n    notes\n    > ## later\n    more';
      expect(_eventsOf(content), ['09:00 meeting|notes⏎> ## later⏎more']);
    });

    test('the reader tells a comment from a quotation', () {
      // An item behind a mark is a line the day shows nowhere; prose behind it
      // is a quotation, which the day shows.
      expect(MarkdownParser.isSetAsideItemLine('- [ ] a todo'), isFalse);
      expect(MarkdownParser.isSetAsideItemLine('> - [ ] a todo'), isTrue);
      expect(MarkdownParser.isSetAsideItemLine('    >> - [ ] a todo'), isTrue);
      expect(MarkdownParser.isSetAsideItemLine('> just prose'), isFalse);
      expect(MarkdownParser.isSetAsideItemLine('> - a bullet'), isFalse);
      expect(MarkdownParser.isSetAsideItemLine('> ## Logs'), isFalse);
      // Where a line stands is where it stood before it was set aside.
      expect(MarkdownParser.indentBehind('    > - [ ] a todo'), 4);
      expect(MarkdownParser.indentBehind('>     - [ ] a todo'), 4);
      expect(MarkdownParser.indentBehind('>> - [ ] a todo'), 0);
    });
  });
}
