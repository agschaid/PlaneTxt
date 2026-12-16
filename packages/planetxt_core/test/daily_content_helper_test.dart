import 'package:test/test.dart';

import 'package:planetxt_core/planetxt_core.dart';

const todoHeader = r'^#{1,2}\s+.*Tasks?';
const eventHeader = r'^#{1,2}\s+.*Events?';

// The characterisation groups at the end use a `# ✅ Todos` section and the
// logs chapter, so they need the two wider app-default patterns.
const todosHeader = r'^#{1,2}\s+.*(Todos?|Tasks?)';
const logsHeader = r'^#{1,2}\s+.*(Journal|Logs?)';

const _date = '20261212';

/// The helpers below serve the characterisation groups at the end of this
/// file: they run one of the three insertion paths on a fixture and render a
/// re-parse as one readable line, so a test can show what every line of the
/// resulting file was attributed to.

/// One entry per event, as `hh:mm title|description`; `⏎` marks a newline the
/// description carries.
List<String> _eventsOf(String content) =>
    MarkdownParser.parseEvents(_date, content)
        .map((e) =>
            '${e.formattedTime} ${e.displayTitle}|'
            '${e.description.replaceAll('\n', '⏎')}')
        .toList();

/// One entry per todo, as `line index:text` in the whole file, with `|` and
/// `⏎` around a description the todo holds.
List<String> _todosOf(String content) =>
    MarkdownParser.parseTasks(content)
        .map((t) => '${t.line}:${t.text}${_shown(t.description)}')
        .toList();

List<String> _notesOf(String content) =>
    MarkdownParser.parseNotes(content)
        .map((n) => '${n.text}${_shown(n.description)}')
        .toList();

/// What an item holds under its line, in the readable form of the helpers
/// above: nothing when it holds none, so a pin says no more than it has to.
String _shown(String description) => description.isEmpty
    ? ''
    : '|${description.replaceAll('\n', '⏎')}';

/// The events section of [content] after a quick-add of `- @12:00 new`.
String _addEvent(String content) => DailyContentHelper.insertAfterLastEvent(
    content, '- @12:00 new', eventHeader);

/// The events section of [content] after importing `- @14:00 imported`.
String _importEvent(String content) =>
    DailyContentHelper.insertEventsChronologically(
        content, ['- @14:00 imported'], eventHeader);

/// The tasks section of [content] after a quick-add of `- [ ] brand new`.
String _addTodo(String content) => DailyContentHelper.insertAfterLastTodo(
    content, '- [ ] brand new', todosHeader);

/// The event lines of [content], as the file has them.
List<String> _eventLines(String content) => MarkdownParser.splitLines(content)
    .where(MarkdownParser.isEventLine)
    .toList();

void main() {
  group('DailyContentHelper.insertAfterLastTodo', () {
    test('inserts after the last todo in the section', () {
      const content = '''
## Tasks
- [ ] first
- [x] second

## Notes
something''';
      final result = DailyContentHelper.insertAfterLastTodo(
          content, '- [ ] third', todoHeader);
      final lines = result.split('\n');
      final idx = lines.indexOf('- [ ] third');
      expect(idx, greaterThan(lines.indexOf('- [x] second')));
      expect(idx, lessThan(lines.indexOf('## Notes')));
    });

    test('inserts right after the header when the section is empty', () {
      const content = '''
## Tasks

## Notes''';
      final result = DailyContentHelper.insertAfterLastTodo(
          content, '- [ ] new', todoHeader);
      final lines = result.split('\n');
      expect(lines[lines.indexOf('## Tasks') + 1], '- [ ] new');
    });

    test('an empty line left at the end of the file does not stay under it',
        () {
      // A template ends with one, so this is the shape of a fresh day.
      const content = '# Todos\n- [ ] first\n';
      expect(DailyContentHelper.insertAfterLastTodo(
          content, '- [ ] second', todoHeader),
          '# Todos\n- [ ] first\n- [ ] second');
    });

    test('a multi-line item keeps its block whole under it', () {
      // Several lines written at once: the second one is indented, so the
      // reader keeps it with the item rather than listing it as its own.
      const content = '# Todos\n- [ ] first\n';
      final result = DailyContentHelper.insertAfterLastTodo(
          content, '- [ ] second\n    under it', todoHeader);
      expect(result, '# Todos\n- [ ] first\n- [ ] second\n    under it');
      expect(_todosOf(result), ['1:first', '2:second|under it']);
    });

    test('appends at end when no header matches', () {
      final result = DailyContentHelper.insertAfterLastTodo(
          'just text', '- [ ] new', todoHeader);
      expect(result.trim().endsWith('- [ ] new'), isTrue);
    });

    test('appends at end when regex is empty', () {
      final result =
          DailyContentHelper.insertAfterLastTodo('text', '- [ ] new', '');
      expect(result.contains('- [ ] new'), isTrue);
    });
  });

  group('DailyContentHelper.insertAfterLastEvent', () {
    test('inserts after the last event of the section', () {
      const content = '''
## Events
- @09:00 standup

## Tasks''';
      final result = DailyContentHelper.insertAfterLastEvent(
          content, '- @10:00 review', eventHeader);
      final lines = result.split('\n');
      expect(lines.indexOf('- @10:00 review'),
          lines.indexOf('- @09:00 standup') + 1);
    });

    test('inserts after the description of the last event', () {
      const content = '## Events\n- @09:00 standup\n  room 4\n\n## Tasks';
      final result = DailyContentHelper.insertAfterLastEvent(
          content, '- @10:00 review', eventHeader);
      expect(result,
          '## Events\n- @09:00 standup\n  room 4\n- @10:00 review\n\n## Tasks');
      final events = MarkdownParser.parseEvents('20261011', result);
      expect(events.first.description, 'room 4');
    });

    test('puts an event with no time above the timed ones', () {
      const content = '## Events\n- @09:00 standup\n  room 4\n- @18:00 dinner';
      final result = DailyContentHelper.insertAfterLastEvent(
          content, '- @ birthday\n  call mum', eventHeader);
      expect(result,
          '## Events\n- @ birthday\n  call mum\n- @09:00 standup\n  room 4\n'
          '- @18:00 dinner');
    });

    test('puts it under the events with no time the day already has', () {
      const content =
          '## Events\n- @ birthday\n- @ holiday\n  the 1st\n- @09:00 standup';
      final result = DailyContentHelper.insertAfterLastEvent(
          content, '- @ bins', eventHeader);
      expect(result,
          '## Events\n- @ birthday\n- @ holiday\n  the 1st\n- @ bins\n'
          '- @09:00 standup');
    });

    test('a timed event goes after the events with no time', () {
      const content = '## Events\n- @ birthday\n- @09:00 standup';
      final result = DailyContentHelper.insertAfterLastEvent(
          content, '- @11:00 x', eventHeader);
      expect(result,
          '## Events\n- @ birthday\n- @09:00 standup\n- @11:00 x');
    });
  });

  group('DailyContentHelper.insertEventsChronologically', () {
    test('merges new events sorted by time, skipping duplicates', () {
      const content = '''
## Events
- @12:00 lunch
''';
      final result = DailyContentHelper.insertEventsChronologically(
        content,
        ['- @15:00 coffee', '- @08:00 gym', '- @12:00 lunch'],
        eventHeader,
      );
      final lines =
          result.split('\n').where((l) => l.startsWith('- @')).toList();
      // Existing events are preserved first, new ones merged in time order;
      // the duplicate lunch is not added twice.
      expect(lines.where((l) => l.contains('lunch')).length, 1);
      expect(lines.indexWhere((l) => l.contains('gym')),
          lessThan(lines.indexWhere((l) => l.contains('coffee'))));
    });

    test('appends a fresh block when no events section exists', () {
      final result = DailyContentHelper.insertEventsChronologically(
          'notes only', ['- @08:00 gym'], eventHeader);
      expect(result.contains('- @08:00 gym'), isTrue);
    });

    test('puts the events with no time above the timed ones', () {
      const content = '''
## Events
- @12:00 lunch
''';
      final result = DailyContentHelper.insertEventsChronologically(
        content,
        ['- @ birthday', '- @15:00 coffee', '- @08:00 gym'],
        eventHeader,
      );

      expect(_eventLines(result), [
        '- @ birthday',
        '- @08:00 gym',
        '- @12:00 lunch',
        '- @15:00 coffee',
      ]);
    });

    test('keeps the events with no time in the order they came', () {
      const content = '''
## Events
- @12:00 lunch
''';
      final result = DailyContentHelper.insertEventsChronologically(
        content,
        ['- @ alpha', '- @ bravo', '- @ charlie'],
        eventHeader,
      );

      expect(_eventLines(result), [
        '- @ alpha',
        '- @ bravo',
        '- @ charlie',
        '- @12:00 lunch',
      ]);
    });

    test('skips an event the day has, whether either of them has a time', () {
      expect(
          DailyContentHelper.insertEventsChronologically(
              '## Events\n- @12:00 lunch\n', ['- @ lunch'], eventHeader),
          '## Events\n- @12:00 lunch\n');
      expect(
          DailyContentHelper.insertEventsChronologically(
              '## Events\n- @ lunch\n', ['- @12:00 lunch'], eventHeader),
          '## Events\n- @ lunch\n');
    });
  });

  group('DailyContentHelper.insertAtEndOfSection', () {
    test('inserts before the next header', () {
      const content = '''
## Log
first entry

## Notes
note''';
      final result = DailyContentHelper.insertAtEndOfSection(
          content, '- 10:00 did things', r'^#{1,2}\s+.*Log');
      final lines = result.split('\n');
      expect(lines.indexOf('- 10:00 did things'),
          lines.indexOf('first entry') + 1);
    });
  });

  group('DailyContentHelper.insertAfterHeader', () {
    test('inserts right after the matching header', () {
      const content = '''
## Tasks
- [ ] existing''';
      final result = DailyContentHelper.insertAfterHeader(
          content, '- [ ] new', todoHeader);
      final lines = result.split('\n');
      expect(lines[lines.indexOf('## Tasks') + 1], '- [ ] new');
    });

    test('falls back to append on invalid regex', () {
      final result =
          DailyContentHelper.insertAfterHeader('text', 'new', r'([');
      expect(result.contains('new'), isTrue);
    });
  });

  group('CRLF line endings', () {
    const crlf = '## Tasks\r\n- [ ] first\r\n\r\n## Events\r\n'
        '- @10:00 Late\r\n\r\n## Notes\r\nsomething\r\n';

    void expectOnlyCrlf(String result) {
      expect(result.replaceAll('\r\n', '').contains('\n'), isFalse,
          reason: 'mixed line endings in:\n$result');
    }

    test('inserts a todo without mixing line endings', () {
      final result = DailyContentHelper.insertAfterLastTodo(
          crlf, '- [ ] second', todoHeader);
      expect(result, contains('- [ ] first\r\n- [ ] second\r\n'));
      expectOnlyCrlf(result);
    });

    test('finds the events section and keeps chronological order', () {
      final result = DailyContentHelper.insertEventsChronologically(
          crlf, ['- @08:00 Early'], eventHeader);
      expect(result, contains('## Events\r\n'));
      expect(result.indexOf('Early'), lessThan(result.indexOf('Late')));
      expectOnlyCrlf(result);
    });

    test('leaves LF files untouched', () {
      final result = DailyContentHelper.insertAfterLastTodo(
          '## Tasks\n- [ ] first', '- [ ] second', todoHeader);
      expect(result, '## Tasks\n- [ ] first\n- [ ] second');
    });
  });

  group('DailyContentHelper.removeUndoneTodos', () {
    test('matches the task text whatever the bullet and spacing', () {
      const content = '## Tasks\n* [ ] star bullet\n-  [ ]  wide spaces\n'
          '- [ ] stays';
      final result = DailyContentHelper.removeUndoneTodos(
          content, ['star bullet', 'wide spaces']);
      expect(result, '## Tasks\n- [ ] stays');
    });

    test('leaves a checked todo with the same text alone', () {
      const content = '- [x] call mom\n- [ ] call mom';
      expect(DailyContentHelper.removeUndoneTodos(content, ['call mom']),
          '- [x] call mom');
    });

    test('removes only as many occurrences as requested', () {
      const content = '- [ ] water plants\n- [ ] water plants';
      expect(DailyContentHelper.removeUndoneTodos(content, ['water plants']),
          '- [ ] water plants');
    });

    test('keeps CRLF line endings', () {
      const content = '- [ ] a\r\n- [ ] b\r\n';
      expect(DailyContentHelper.removeUndoneTodos(content, ['a']),
          '- [ ] b\r\n');
    });

    test('what the todo holds goes with it', () {
      // The line indented under a todo is its description, so it is not left
      // in the day as an orphan — which is to say a note — of a todo that is
      // gone.
      const content = '# ✅ Todos\n- [ ] book the train\n'
          '    the 08:15 from platform 3\n- [ ] stay\n';
      expect(
          DailyContentHelper.removeUndoneTodos(content, ['book the train']),
          '# ✅ Todos\n- [ ] stay\n');
    });

    test('a nested todo goes with the todo that holds it, block and all', () {
      // Dual membership cuts both ways here: the sub-task is leaving with the
      // todo around it, and it would make no sense in a day that kept nothing
      // of the block it was written in.
      const content = '# ✅ Todos\n- [ ] outer\n    - [ ] inner\n        note\n'
          '- [ ] stay\n';
      expect(DailyContentHelper.removeUndoneTodos(content, ['outer']),
          '# ✅ Todos\n- [ ] stay\n');
    });

    test('a todo asked for on its own leaves the todo around it alone', () {
      // The nested todo is a line of the outer one's description as much as a
      // todo of the day: asked for by name it goes, the rest stays.
      const content = '# ✅ Todos\n- [ ] outer\n    - [ ] inner\n        note\n'
          '    prose\n';
      expect(DailyContentHelper.removeUndoneTodos(content, ['inner']),
          '# ✅ Todos\n- [ ] outer\n    prose\n');
    });

    test('the prose under a todo is the day\'s and stays', () {
      // A plain line is no item, so it never was a description: the todo
      // leaving takes nothing of it.
      const content = '# ✅ Todos\n- [ ] gone\nwhat the day has to say\n';
      expect(DailyContentHelper.removeUndoneTodos(content, ['gone']),
          '# ✅ Todos\nwhat the day has to say\n');
    });
  });
  group('DailyContentHelper.setTodoDone', () {
    TaskItem taskAt(String content, int index) =>
        MarkdownParser.parseTasks(content)[index];

    test('checks the todo at its line, keeping its bullet', () {
      const content = '# Todos\n* [ ] a\n- [ ] b';
      final updated =
          DailyContentHelper.setTodoDone(content, taskAt(content, 0), true);
      expect(updated, '# Todos\n* [x] a\n- [ ] b');
    });

    test('unchecks a todo checked with an uppercase X', () {
      const content = '- [X] a';
      expect(DailyContentHelper.setTodoDone(content, taskAt(content, 0), false),
          '- [ ] a');
    });

    test('picks the right one among identical todos', () {
      const content = '- [ ] call\n- [ ] call';
      expect(DailyContentHelper.setTodoDone(content, taskAt(content, 1), true),
          '- [ ] call\n- [x] call');
    });

    test('follows the todo when lines moved since it was read', () {
      const before = '- [ ] a\n- [ ] b';
      final task = taskAt(before, 1);
      const now = '# Synced meanwhile\n- [ ] a\n- [ ] b';
      expect(DailyContentHelper.setTodoDone(now, task, true),
          '# Synced meanwhile\n- [ ] a\n- [x] b');
    });

    test('repeated taps on a row end in the last state asked', () {
      const content = '- [ ] a';
      final task = taskAt(content, 0);
      final checked = DailyContentHelper.setTodoDone(content, task, true);
      expect(DailyContentHelper.setTodoDone(checked, task, false), '- [ ] a');
      expect(DailyContentHelper.setTodoDone(checked, task, true), '- [x] a');
    });

    test('leaves the file alone when the todo is gone', () {
      final task = taskAt('- [ ] a', 0);
      expect(DailyContentHelper.setTodoDone('- [x] a', task, true), '- [x] a');
    });

    test('keeps CRLF line endings', () {
      const content = '- [ ] a\r\n- [ ] b\r\n';
      expect(DailyContentHelper.setTodoDone(content, taskAt(content, 1), true),
          '- [ ] a\r\n- [x] b\r\n');
    });
  });
  group('DailyContentHelper.insertEvents', () {
    CalendarEvent event(int hour, String title, [String description = '']) =>
        CalendarEvent(
          title: title,
          time: DateTime(2026, 10, 11, hour),
          description: description,
          date: '20261011',
        );

    test('writes an event with no time without a time', () {
      const content = '# Events\n- @09:00 standup\n\n# Todos\n- [ ] a';
      final result = DailyContentHelper.insertEvents(
          content,
          [
            CalendarEvent(
              title: 'Birthday',
              time: null,
              description: 'call mum',
              date: '20261011',
            )
          ],
          eventHeader);

      expect(result.content,
          '# Events\n- @ Birthday\n  call mum\n- @09:00 standup\n\n'
          '# Todos\n- [ ] a');
      expect(result.added, 1);
    });

    test('keeps the events with no time in the order the file brought them',
        () {
      CalendarEvent allDay(String title) => CalendarEvent(
            title: title,
            time: null,
            description: '',
            date: '20261011',
          );
      const content = '# Events\n- @09:00 standup';

      final result = DailyContentHelper.insertEvents(
          content, [allDay('Alpha'), event(8, 'Run'), allDay('Bravo')],
          eventHeader);

      expect(_eventLines(result.content), [
        '- @ Alpha',
        '- @ Bravo',
        '- @08:00 Run',
        '- @09:00 standup',
      ]);
    });

    test('skips an event with no time the day already has', () {
      const content = '# Events\n- @ Birthday\n  call mum';
      final result = DailyContentHelper.insertEvents(
          content,
          [
            CalendarEvent(
              title: 'Birthday',
              time: null,
              description: 'call mum',
              date: '20261011',
            )
          ],
          eventHeader);

      expect(result.content, content);
      expect(result.added, 0);
    });

    test('puts the description right under its event', () {
      const content = '# Events\n- @09:00 standup\n\n# Todos\n- [ ] a';
      final result = DailyContentHelper.insertEvents(
          content, [event(14, 'Dentist', 'Bring the card\nFloor 2')],
          eventHeader);

      expect(result.content,
          '# Events\n- @09:00 standup\n- @14:00 Dentist\n  Bring the card\n'
          '  Floor 2\n\n# Todos\n- [ ] a');
      expect(result.added, 1);
      final parsed = MarkdownParser.parseEvents('20261011', result.content);
      expect(parsed.last.description, 'Bring the card\nFloor 2');
    });

    test('keeps the day in time order, around descriptions', () {
      const content = '# Events\n- @08:00 run\n  river loop\n- @18:00 dinner';
      final result = DailyContentHelper.insertEvents(
          content, [event(12, 'Lunch'), event(7, 'Wake up')], eventHeader);

      expect(result.content,
          '# Events\n- @07:00 Wake up\n- @08:00 run\n  river loop\n'
          '- @12:00 Lunch\n- @18:00 dinner');
    });

    test('skips the events the day already has', () {
      const content = '# Events\n- @14:00 Dentist\n  Bring the card';
      final result = DailyContentHelper.insertEvents(
          content,
          [event(14, 'Dentist', 'Bring the card'), event(16, 'Call')],
          eventHeader);

      expect(result.content,
          '# Events\n- @14:00 Dentist\n  Bring the card\n- @16:00 Call');
      expect(result.added, 1);
    });

    test('fills an empty section, keeping a blank line before the next',
        () {
      const content = '# Events\n# Todos';
      final result =
          DailyContentHelper.insertEvents(content, [event(9, 'A')], eventHeader);
      expect(result.content, '# Events\n- @09:00 A\n\n# Todos');
    });

    test('appends when there is no events section', () {
      final result = DailyContentHelper.insertEvents(
          'free text', [event(9, 'A', 'desc')], eventHeader);
      expect(result.content, 'free text\n\n- @09:00 A\n  desc');
    });

    test('keeps CRLF line endings', () {
      final result = DailyContentHelper.insertEvents(
          '# Events\r\n- @08:00 a\r\n', [event(9, 'B', 'x')], eventHeader);
      expect(result.content, '# Events\r\n- @08:00 a\r\n- @09:00 B\r\n  x\r\n');
    });

    test('writes paragraphs a day apart in the description keeps them', () {
      // An ICS description of two paragraphs: the empty line goes in as an
      // empty line, and the reader finds both paragraphs again.
      const description = 'para one\n\npara two';
      final result = DailyContentHelper.insertEvents(
          '# Events\n', [event(9, 'Long', description)], eventHeader);

      expect(
          result.content, '# Events\n- @09:00 Long\n  para one\n\n  para two\n');
      final written =
          MarkdownParser.parseEvents('20261011', result.content).single;
      expect(written.description, description);
    });

    test('does not pad a description with empty lines around it', () {
      // The reader trims a description, so writing the empty lines it dropped
      // would grow the file on every import.
      final result = DailyContentHelper.insertEvents(
          '# Events\n', [event(9, 'A', '\n\nonly\n\n')], eventHeader);
      expect(result.content, '# Events\n- @09:00 A\n  only\n');
    });
  });

  // --- Characterisation groups -------------------------------------------
  //
  // Where an insertion lands once a daily file holds indented multi-line
  // blocks, and what the reader makes of the result. That a write takes
  // nothing away is the business of daily_write_property_test.dart, which says
  // it for every day a generator can produce; what is pinned here is the shape
  // of the result line by line. The name carries the verdict: BUG (the file is
  // silently rewritten to the user's disadvantage), QUIRK (surprising but
  // defensible), BASELINE (intended, pinned to protect a refactor). Together
  // with the characterisation groups of markdown_parser_test.dart these are
  // the specification for making description blocks survive a read/write cycle.

  group('inserting into an events section that holds an indented block', () {
    // One human-readable note about the 10:00 event, whose third line happens
    // to be an event and whose fourth happens to be a bullet.
    const blockWithBullet = '''
# 📅 Events
- @10:00 outer
    Additional text
    - @11:00 nested event
    - deep bullet ends it
    deep prose follows
''';

    test('a quick-added event goes below the block it follows', () {
      // The writer used to stop at the first line that was not an event line,
      // so the new event landed in the middle of the block. It goes at the end
      // of the section, and the whole block stays the 10:00 event's: the
      // nested event is one of its lines and an event of the day besides.
      expect(_notesOf(blockWithBullet), isEmpty);
      expect(
        _addEvent(blockWithBullet),
        '''
# 📅 Events
- @10:00 outer
    Additional text
    - @11:00 nested event
    - deep bullet ends it
    deep prose follows
- @12:00 new
''',
      );
      expect(_eventsOf(_addEvent(blockWithBullet)), [
        '10:00 outer|Additional text'
            '⏎- @11:00 nested event⏎- deep bullet ends it'
            '⏎deep prose follows',
        '11:00 nested event|',
        '12:00 new|',
      ]);
      expect(_notesOf(_addEvent(blockWithBullet)), isEmpty);
    });

    test('an import goes below the block rather than above its description',
        () {
      // The path the ICS import and the share intent both use. It used to stop
      // at the first non event line, so the imported event was placed right
      // after `- @10:00` and the description below it belonged to the import
      // afterwards: the outer event silently lost it.
      expect(
        _importEvent(blockWithBullet),
        '''
# 📅 Events
- @10:00 outer
    Additional text
    - @11:00 nested event
    - deep bullet ends it
    deep prose follows
- @14:00 imported
''',
      );
      expect(_eventsOf(_importEvent(blockWithBullet)), [
        '10:00 outer|Additional text'
            '⏎- @11:00 nested event⏎- deep bullet ends it'
            '⏎deep prose follows',
        '11:00 nested event|',
        '14:00 imported|',
      ]);
      expect(_notesOf(_importEvent(blockWithBullet)), isEmpty);
    });

    test('a nested event with a description of its own keeps the block whole',
        () {
      // `- @11:00` is a line of the 10:00 event's description and an event
      // with a description of its own at the same time. Neither of the two
      // blocks is a place to insert, so the new event goes below both.
      const nestedBlock = '''
# 📅 Events
- @10:00 outer
    Additional text
    - @11:00 nested
        nested description
    outer tail
''';
      const written = '''
# 📅 Events
- @10:00 outer
    Additional text
    - @11:00 nested
        nested description
    outer tail
- @12:00 new
''';
      expect(_addEvent(nestedBlock), written);
      expect(_eventsOf(_addEvent(nestedBlock)), [
        '10:00 outer|Additional text⏎- @11:00 nested⏎nested description'
            '⏎outer tail',
        '11:00 nested|nested description',
        '12:00 new|',
      ]);
      expect(
        _importEvent(nestedBlock),
        written.replaceAll('- @12:00 new', '- @14:00 imported'),
      );
      expect(_notesOf(_importEvent(nestedBlock)), isEmpty);
    });

    test('BASELINE: an empty line of a description is inside the block', () {
      // The reader keeps both paragraphs of the 10:00 event, so the writer has
      // to step over the empty line too: landing on it would put the new
      // event between the two paragraphs.
      const paragraphs = '''
# 📅 Events
- @10:00 outer
    para one

    para two
''';
      expect(_eventsOf(paragraphs), ['10:00 outer|para one⏎⏎para two']);
      expect(
        _addEvent(paragraphs),
        '''
# 📅 Events
- @10:00 outer
    para one

    para two
- @12:00 new
''',
      );
      expect(
        _importEvent(paragraphs),
        '''
# 📅 Events
- @10:00 outer
    para one

    para two
- @14:00 imported
''',
      );
    });

    test('BASELINE: an empty line that ends the block is not inside it', () {
      // Nothing indented follows, so the description is over: the new event
      // goes above the empty line, where it keeps the chapters apart.
      const trailing = '''
# 📅 Events
- @10:00 outer
    only para

''';
      expect(
        _addEvent(trailing),
        '''
# 📅 Events
- @10:00 outer
    only para
- @12:00 new

''',
      );
    });

    test('QUIRK: the flat event list keeps file order, not time order', () {
      // Nothing sorts what the parser reads, so a view that relies on it shows
      // 14:00 before 10:00. A write only lands where its own time puts it
      // among the events it finds, which in a chapter typed out of order is
      // not the front of the list.
      const outOfOrder = '''
# 📅 Events
- @14:00 late
- @10:00 early
''';
      expect(
        _eventsOf(outOfOrder).map((e) => e.split(' ')[0]),
        ['14:00', '10:00'],
      );
      expect(
        _eventsOf(DailyContentHelper.insertEventsChronologically(
                outOfOrder, ['- @12:00 middle'], eventHeader))
            .map((e) => e.split(' ')[0]),
        ['12:00', '14:00', '10:00'],
      );
    });

    test('BASELINE: a block holding a nested event is skipped as a whole', () {
      // The line under the nested event belongs to the outer block, so the
      // walk finds the end of that block and inserts after it: the new event
      // never lands between two lines the reader reads as one description.
      const blockWithProse = '''
# 📅 Events
- @10:00 outer
    Additional text
    - @11:00 nested event
    deep prose after nested
''';
      expect(
        _addEvent(blockWithProse),
        '''
# 📅 Events
- @10:00 outer
    Additional text
    - @11:00 nested event
    deep prose after nested
- @12:00 new
''',
      );
      expect(_eventsOf(_addEvent(blockWithProse)), [
        '10:00 outer|Additional text⏎- @11:00 nested event'
            '⏎deep prose after nested',
        '11:00 nested event|',
        '12:00 new|',
      ]);
    });

    test('QUIRK: an indented header ends the section for the writer too', () {
      const content = '''
# 📅 Events
- @10:00 a
    prose
    # Logs
    more
''';
      expect(
        _addEvent(content),
        '''
# 📅 Events
- @10:00 a
    prose
- @12:00 new
    # Logs
    more
''',
      );
      expect(_notesOf(_addEvent(content)), ['more']);
    });

    test('BASELINE: CRLF files keep their line endings and block ends', () {
      final result = DailyContentHelper.insertAfterLastEvent(
          '# 📅 Events\r\n- @10:00 a\r\n    desc\r\n', '- @12:00 new', eventHeader);
      expect(result, '# 📅 Events\r\n- @10:00 a\r\n    desc\r\n- @12:00 new\r\n');
    });
  });

  group('inserting into a tasks section that holds a continuation line', () {
    const oneTask = '''
# ✅ Todos
- [ ] first task
    continued task line
''';
    const twoTasks = '''
# ✅ Todos
- [ ] first task
    continued task line
- [ ] second task
''';

    test('a new todo goes below the description of the last task', () {
      // The empty line that ended the section does not survive: appending at
      // its end has always dropped it.
      expect(
        _addTodo(oneTask),
        '''
# ✅ Todos
- [ ] first task
    continued task line
- [ ] brand new''',
      );
      // The description stayed with its task, and the new todo is a todo of
      // its own with nothing under it.
      expect(_todosOf(_addTodo(oneTask)),
          ['1:first task|continued task line', '3:brand new']);
      expect(_notesOf(_addTodo(oneTask)), isEmpty);
    });

    test('the same in the middle of a longer list', () {
      expect(
        _addTodo(twoTasks),
        '''
# ✅ Todos
- [ ] first task
    continued task line
- [ ] second task
- [ ] brand new''',
      );
    });

    test('a carried task takes its description with it', () {
      // refillTodos/removeUndoneTodos work on the todo's block, so the moved
      // todo keeps what was written under it and the day keeps no orphan.
      final result =
          DailyContentHelper.removeUndoneTodos(oneTask, ['first task']);
      expect(result, '# ✅ Todos\n');
      expect(_todosOf(result), isEmpty);
      expect(_notesOf(result), isEmpty);
    });

    test('an indented sub-task is the outer task and a todo of the day', () {
      // Dual membership: the sub-task reads as the outer task's description
      // and stays a todo the day lists. The new top-level todo still goes
      // after both, at indent 0, outside the block.
      const nested = '''
# ✅ Todos
- [ ] outer task
    - [ ] sub task
''';
      expect(_todosOf(nested), ['1:outer task|- [ ] sub task', '2:sub task']);
      expect(
        _addTodo(nested),
        '# ✅ Todos\n- [ ] outer task\n    - [ ] sub task\n- [ ] brand new',
      );
      expect(_todosOf(_addTodo(nested)),
          ['1:outer task|- [ ] sub task', '2:sub task', '3:brand new']);
    });

    test('BASELINE: toggling a todo only touches its checkbox', () {
      const content = '# ✅ Todos\n- [x] done task\n    note about it\n';
      final task = MarkdownParser.parseTasks(content).single;
      expect(DailyContentHelper.setTodoDone(content, task, false),
          content.replaceFirst('- [x]', '- [ ]'));
    });

    test('QUIRK: appending at the end of a section drops the final newline',
        () {
      const logs = '''
# 📝 Logs
- 08:00 woke up
    felt great
- 09:00 ran
''';
      expect(
        DailyContentHelper.insertAtEndOfSection(
            logs, '- 10:00 swam', logsHeader),
        '# 📝 Logs\n- 08:00 woke up\n    felt great\n- 09:00 ran\n- 10:00 swam',
      );
    });
  });

  group('hideUndoneTodos, the write that puts a todo aside', () {
    const day = '# ✅ Todos\n'
        '- [ ] Pay the invoice\n'
        '- [ ] Call the garage\n'
        '- [x] Done one\n';

    test('the todo asked for is written again behind two marks', () {
      expect(
        DailyContentHelper.hideUndoneTodos(day, ['Pay the invoice']),
        '# ✅ Todos\n'
        '>> - [ ] Pay the invoice\n'
        '- [ ] Call the garage\n'
        '- [x] Done one\n',
      );
    });

    test('a todo put aside is no todo of the day’s anymore', () {
      final hidden = DailyContentHelper.hideUndoneTodos(day, [
        'Pay the invoice',
        'Call the garage',
      ]);
      expect(_todosOf(hidden), ['3:Done one']);
    });

    test('what it held stays in the file and out of the day', () {
      const withBody = '# ✅ Todos\n'
          '- [ ] Call the garage\n'
          '    Ask about the brakes\n'
          '    - & Bring the old part\n'
          '- [ ] The next todo\n';
      final hidden =
          DailyContentHelper.hideUndoneTodos(withBody, ['Call the garage']);
      expect(
          hidden,
          '# ✅ Todos\n'
          '>> - [ ] Call the garage\n'
          '    Ask about the brakes\n'
          '    - & Bring the old part\n'
          '- [ ] The next todo\n');
      // `>>` sets the block aside on its own: nothing under the todo needed a
      // mark of its own to disappear, the nested note included.
      expect(_todosOf(hidden), ['4:The next todo']);
      expect(_notesOf(hidden), isEmpty);
    });

    test('a todo put aside already is not put aside again', () {
      final once = DailyContentHelper.hideUndoneTodos(day, ['Pay the invoice']);
      expect(DailyContentHelper.hideUndoneTodos(once, ['Pay the invoice']),
          once);
    });

    test('a checked todo is left as it stands', () {
      expect(DailyContentHelper.hideUndoneTodos(day, ['Done one']), day);
    });

    test('one todo is put aside per time its text was asked for', () {
      const twice = '# ✅ Todos\n- [ ] Same text\n- [ ] Same text\n';
      expect(DailyContentHelper.hideUndoneTodos(twice, ['Same text']),
          '# ✅ Todos\n>> - [ ] Same text\n- [ ] Same text\n');
      expect(
          DailyContentHelper.hideUndoneTodos(twice, ['Same text', 'Same text']),
          '# ✅ Todos\n>> - [ ] Same text\n>> - [ ] Same text\n');
    });

    test('the mark stands behind the indentation, so depth is kept', () {
      const nested = '# ✅ Todos\n- [ ] outer task\n    - [ ] sub task\n';
      expect(DailyContentHelper.hideUndoneTodos(nested, ['sub task']),
          '# ✅ Todos\n- [ ] outer task\n    >> - [ ] sub task\n');
    });

    test('a file written with CRLF keeps it', () {
      const crlf = '# ✅ Todos\r\n- [ ] Pay the invoice\r\n';
      expect(DailyContentHelper.hideUndoneTodos(crlf, ['Pay the invoice']),
          '# ✅ Todos\r\n>> - [ ] Pay the invoice\r\n');
    });

    test('nothing toggles a todo the day no longer shows', () {
      const only = '# ✅ Todos\n>> - [ ] Pay the invoice\n';
      // The line is no todo, so a toggle asked for its text finds no todo at
      // all and the file stays as it is.
      const task = TaskItem(text: 'Pay the invoice', isCompleted: false);
      expect(DailyContentHelper.setTodoDone(only, task, true), only);
      expect(DailyContentHelper.removeUndoneTodos(only, ['Pay the invoice']),
          only);
    });

    test('a line put aside is no anchor to write after', () {
      const trailing = '# ✅ Todos\n- [ ] one\n>> - [ ] hidden\n    its body\n';
      // The last todo of the day is the shown one, so the new todo takes the
      // place right after it.
      expect(
          _addTodo(trailing),
          '# ✅ Todos\n- [ ] one\n- [ ] brand new\n>> - [ ] hidden\n'
          '    its body\n');
    });

    test('... and a write steps over a hidden block whole', () {
      const held = '# ✅ Todos\n- [ ] one\n    body\n    >> - [ ] hidden\n';
      // The hidden line is part of the shown todo's block, so the new todo
      // goes past it whole — and, as the QUIRK test above records, a write at
      // the end of a section leaves no final newline behind.
      expect(
          _addTodo(held),
          '# ✅ Todos\n- [ ] one\n    body\n'
          '    >> - [ ] hidden\n- [ ] brand new');
    });

    test('the last of two that say the same gives itself up, when asked', () {
      const twice = '# ✅ Todos\n- [ ] same\n    the one kept\n- [ ] same\n';
      // A copy the app wrote stands at the end of the day, so the undo of a
      // postponement asks for that one and leaves the older todo's body be.
      expect(DailyContentHelper.removeUndoneTodos(twice, ['same'], last: true),
          '# ✅ Todos\n- [ ] same\n    the one kept\n');
      // Asked without that word it takes the first, as it always has.
      expect(
          DailyContentHelper.removeUndoneTodos(twice, ['same']),
          '# ✅ Todos\n- [ ] same\n');
    });
  });

  group('the writes a long press on one todo makes', () {
    // The menu is opened on a row, not on a text: a day may say the same
    // todo twice, and the row that was pressed is the row that changes.
    const day = '# ✅ Todos\n'
        '- [ ] Call the plumber\n'
        '    Ask for the morning\n'
        '- [ ] Buy milk\n';

    /// The todo of [content] that stands on [line].
    TaskItem todoAt(String content, int line) => MarkdownParser.parseTasks(
        content).firstWhere((t) => t.line == line);

    /// [content] with the todo on [line] sent to [date] (tomorrow, unless a
    /// test cares which day).
    String movedTo(String content, int line, [String date = '20261218']) =>
        DailyContentHelper.markTodoMoved(content, todoAt(content, line), date);

    group('hideTodo, one todo put aside', () {
      test('the row pressed goes, not the twin that says the same', () {
        const twice = '# ✅ Todos\n- [ ] Same text\n- [ ] Same text\n';
        expect(DailyContentHelper.hideTodo(twice, todoAt(twice, 2)),
            '# ✅ Todos\n- [ ] Same text\n>> - [ ] Same text\n');
      });

      test('what the todo held goes out of the day along with it', () {
        final hidden = DailyContentHelper.hideTodo(day, todoAt(day, 1));
        expect(
            hidden,
            '# ✅ Todos\n'
            '>> - [ ] Call the plumber\n'
            '    Ask for the morning\n'
            '- [ ] Buy milk\n');
        // `>>` reaches into the block on its own, and a todo the day does not
        // show has no description to show either.
        expect(_todosOf(hidden), ['3:Buy milk']);
        expect(_notesOf(hidden), isEmpty);
      });

      test('a todo the day is done with is left standing', () {
        const done = '# ✅ Todos\n- [x] Mow the shed\n';
        // The menu says so before the write is asked for; the write says it
        // too, so no caller has to remember to.
        expect(DailyContentHelper.hideTodo(done, todoAt(done, 1)), done);
      });

      test('a todo the day no longer holds leaves the day alone', () {
        // The row on the screen outlived its line: a sync carried the todo
        // off to another device, and nothing is written over that.
        const gone = '# ✅ Todos\n- [ ] Something else\n';
        expect(DailyContentHelper.hideTodo(gone, TaskItem(
            text: 'Call the plumber', isCompleted: false, line: 1)), gone);
      });

      test('a file written with CRLF keeps it', () {
        const crlf = '# ✅ Todos\r\n- [ ] Pay the invoice\r\n';
        expect(DailyContentHelper.hideTodo(crlf, todoAt(crlf, 1)),
            '# ✅ Todos\r\n>> - [ ] Pay the invoice\r\n');
      });
    });

    group('showTodoAgain, the way back', () {
      test('the marks come off and the day is what it was', () {
        final hidden = DailyContentHelper.hideTodo(day, todoAt(day, 1));
        expect(DailyContentHelper.showTodoAgain(hidden, todoAt(day, 1)), day);
      });

      test('a todo put aside by hand is taken back the same way', () {
        // Whoever wrote the mark meant the todo out of the day's sight, which
        // is what taking it back undoes.
        const held = '# ✅ Todos\n    >> - [ ] Buy milk\n';
        expect(
            DailyContentHelper.showTodoAgain(
                held, TaskItem(text: 'Buy milk', isCompleted: false)),
            '# ✅ Todos\n    - [ ] Buy milk\n');
      });

      test('a day that shows its todo openly writes nothing', () {
        expect(DailyContentHelper.showTodoAgain(day, todoAt(day, 1)), day);
      });
    });

    group('markTodoMoved, the note a day keeps', () {
      test('the todo’s block gives way to the line that says where it went',
          () {
        final moved = movedTo(day, 1);
        expect(
            moved,
            '# ✅ Todos\n'
            '>> moved to 18.12.2026 - [ ] Call the plumber\n'
            '- [ ] Buy milk\n');
        // The body went with the todo rather than being left to stand under a
        // todo this day no longer has.
        expect(_todosOf(moved), ['2:Buy milk']);
        expect(moved, isNot(contains('Ask for the morning')));
        // And the note is prose behind a mark, which is a quotation: the day
        // shows it, being the answer to where the todo went.
        expect(_notesOf(moved),
            ['>> moved to 18.12.2026 - [ ] Call the plumber']);
      });

      test('a nested todo keeps the place its nesting gave it', () {
        const nested = '# ✅ Todos\n- [ ] outer task\n    - [ ] sub task\n';
        expect(movedTo(nested, 2, '20260107'),
            '# ✅ Todos\n- [ ] outer task\n'
            '    >> moved to 07.01.2026 - [ ] sub task\n');
      });

      test('the note is read back whole, by whoever asks', () {
        const note = '>> moved to 18.12.2026 - [ ] Call the plumber';
        expect(MovedTodo.dateOf(note), '20261218');
        expect(MovedTodo.todoOf(note), '- [ ] Call the plumber');
        expect(MovedTodo.dateOf('- [ ] Call the plumber'), isNull);
        expect(MovedTodo.todoOf('- note, no date in it'), isNull);
      });

      test('a checked todo is not sent to another day', () {
        const done = '# ✅ Todos\n- [x] Mow the shed\n';
        expect(movedTo(done, 1), done);
      });

      test('a file written with CRLF keeps it', () {
        const crlf = '# ✅ Todos\r\n- [ ] Pay the invoice\r\n';
        expect(movedTo(crlf, 1),
            '# ✅ Todos\r\n'
            '>> moved to 18.12.2026 - [ ] Pay the invoice\r\n');
      });
    });

    group('restoreMovedTodo, the way back', () {
      test('the day has the todo it gave up, body included', () {
        final moved = movedTo(day, 1);
        expect(DailyContentHelper.restoreMovedTodo(moved, todoAt(day, 1)), day);
      });

      test('the line comes back as it was written, bullet and all', () {
        // Whoever writes `*` for their bullets keeps them: the note held the
        // line itself, not a todo the app would have written.
        const asterisk = '# ✅ Todos\n*  [ ] Call the plumber\n'
            '    Ask for the morning\n';
        final moved = movedTo(asterisk, 1);
        expect(moved, '# ✅ Todos\n'
            '>> moved to 18.12.2026 *  [ ] Call the plumber\n');
        expect(
            DailyContentHelper.restoreMovedTodo(moved, todoAt(asterisk, 1)),
            asterisk);
      });

      test('the body goes deeper than the line it belongs to', () {
        const nested = '# ✅ Todos\n- [ ] outer task\n'
            '    - [ ] sub task\n        why it waits\n';
        final sub = todoAt(nested, 2);
        final moved = movedTo(nested, 2);
        expect(
            moved,
            '# ✅ Todos\n- [ ] outer task\n'
            '    >> moved to 18.12.2026 - [ ] sub task\n');
        expect(DailyContentHelper.restoreMovedTodo(moved, sub), nested);
      });

      test('a day holding no such note is left as it was', () {
        // Undo pressed twice, or a day whose note was merged away meanwhile.
        expect(DailyContentHelper.restoreMovedTodo(day, todoAt(day, 1)), day);
        final moved = movedTo(day, 1);
        final back = DailyContentHelper.restoreMovedTodo(moved, todoAt(day, 1));
        expect(DailyContentHelper.restoreMovedTodo(back, todoAt(day, 1)), back);
      });
    });
  });
}
