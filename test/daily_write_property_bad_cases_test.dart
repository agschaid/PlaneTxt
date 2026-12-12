// The days that daily_write_property_test.dart cannot assert a property for.
//
// Every test here started as a generated day that broke a property: read the
// day, write to it, and the day came back changed in a way the write was never
// about. They are written as positive tests — the input produces exactly this
// output — so they say what the code does today, not what it should do, and so
// that fixing the writer fails the test instead of silently widening the gap
// between the two files.
//
// When one of these starts failing because the writer behaves properly, delete
// the case and put the write path back into the property it was excluded from;
// the comment in daily_write_property_test.dart points at the case by name.

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/models/calendar_event.dart';
import 'package:planetxt/utils/daily_content_helper.dart';
import 'package:planetxt/utils/markdown_parser.dart';

const date = '20261212';
const eventHeader = AppConstants.defaultEventHeaderRegex;
const todoHeader = AppConstants.defaultTodoHeaderRegex;
const logHeader = AppConstants.defaultLogHeaderRegex;

const newEvent = '- @12:34 quiet newt';
const newTodo = '- [ ] quiet newt';
const newLog = '- 12:34 quiet newt';

/// One entry per event, as `hh:mm title|description`.
List<String> events(String content) =>
    MarkdownParser.parseEvents(date, content)
        .map((e) =>
            '${e.formattedTime} ${e.displayTitle}|${e.description}')
        .toList();

List<String> notes(String content) => MarkdownParser.parseNotes(content);

CalendarEvent imported({String description = ''}) => CalendarEvent(
      title: 'quiet newt',
      time: DateTime(2026, 12, 12, 12, 34),
      description: description,
      date: date,
    );

void main() {
  group('sharing calendar events into a day rewrites more than it adds', () {
    // The path DailyFileProvider uses for events shared from a calendar app.
    // It bounds the events chapter at the first line that is not an event
    // line, which is where a description starts, so everything below the last
    // bare event line is out of the chapter as far as this writer is
    // concerned.
    const day = '''
# 📅 Events
- @09:00 morning run
  easy pace, right knee
''';

    test('BUG: an import lands between an event and its description', () {
      expect(
        DailyContentHelper.insertEventsChronologically(
            day, [newEvent], eventHeader),
        '''
# 📅 Events
- @09:00 morning run
$newEvent
  easy pace, right knee
''',
      );
      // The event the user wrote loses its description to the imported one.
      expect(events(day), ['09:00 morning run|easy pace, right knee']);
      expect(events(DailyContentHelper.insertEventsChronologically(
          day, [newEvent], eventHeader)), [
        '09:00 morning run|',
        '12:34 quiet newt|easy pace, right knee',
      ]);
    });

    test('BUG: an import of nothing still rewrites the day', () {
      // Nothing to add, and the chapter is still re-sorted and the empty line
      // that separated it from the next chapter is eaten: an import has to be
      // a no-op here, and the caller cannot tell it was not one.
      const unordered = '''
# 📅 Events

- @12:45 late
- @10:15 early

# 🗒️ Notes
- x
''';
      expect(
        DailyContentHelper.insertEventsChronologically(
            unordered, [], eventHeader),
        '''
# 📅 Events


- @10:15 early
- @12:45 late
# 🗒️ Notes
- x
''',
      );
    });

    test('BUG: sharing the same events twice into a day without an events '
        'chapter adds them twice', () {
      // Without a chapter to look inside, the deduplication has nothing to
      // compare against, and each share appends below the last: the second
      // copy also loses the empty line that keeps it off the previous line.
      const noChapter = '# 🗒️ Notes\n- a note\n';
      final once = DailyContentHelper.insertEventsChronologically(
          noChapter, [newEvent], eventHeader);
      expect(once, '# 🗒️ Notes\n- a note\n$newEvent');
      expect(
        DailyContentHelper.insertEventsChronologically(
            once, [newEvent], eventHeader),
        '# 🗒️ Notes\n- a note\n$newEvent\n\n$newEvent',
      );
    });
  });

  group('an event write beside an indented event steals the line below', () {
    // Both event writes walk the chapter looking for event lines and ignore
    // indentation, so an event that is indented and the prose under it count
    // as one block for the reader and two positions for the writer.
    test('BUG: a quick-added event steals the note under an indented event',
        () {
      const day = '''
## Events
    - @12:15 indented event
  - the note under it
''';
      expect(
        DailyContentHelper.insertAfterLastEvent(day, newEvent, eventHeader),
        '''
## Events
    - @12:15 indented event
$newEvent
  - the note under it
''',
      );
      // The note becomes the new event's description: the line is deeper than
      // the event line the write just inserted at the left margin.
      expect(events(day), ['12:15 indented event|']);
      expect(notes(day), ['the note under it']);
      expect(
        events(DailyContentHelper.insertAfterLastEvent(
            day, newEvent, eventHeader)),
        ['12:15 indented event|', '12:34 quiet newt|- the note under it'],
      );
      expect(
          notes(DailyContentHelper.insertAfterLastEvent(
              day, newEvent, eventHeader)),
          isEmpty);
    });

    test('BUG: an ics import steals the line under an indented event', () {
      const day = '''
# 📅 Events
    - @10:00 indented event
	- the note under it
''';
      expect(
        DailyContentHelper.insertEvents(day, [imported()], eventHeader).content,
        '''
# 📅 Events
    - @10:00 indented event
$newEvent
	- the note under it
''',
      );
      expect(
        events(DailyContentHelper.insertEvents(day, [imported()], eventHeader)
            .content),
        ['10:00 indented event|', '12:34 quiet newt|- the note under it'],
      );
    });
  });

  group('a write into one chapter changes what another chapter lines are', () {
    test('BUG: a quick-added log cuts an event off from its description', () {
      // The event sits in the Logs chapter, which the parser ignores: it sees
      // an event with a description. The writer ends a chapter at any line
      // that starts with `#` after trimming, the parser needs whitespace
      // after it, so `#nospace` is the last line of the chapter for one and
      // description text for the other, and the new log line lands between
      // them: the event is left without the description it had.
      const day = '''
# 📝 Logs
  - @10:15 echo
#nospace
''';
      final withLog =
          DailyContentHelper.insertAtEndOfSection(day, newLog, logHeader);
      expect(withLog, '''
# 📝 Logs
  - @10:15 echo
$newLog
#nospace
''');
      expect(events(day), ['10:15 echo|#nospace']);
      expect(events(withLog), ['10:15 echo|']);
      expect(notes(withLog), ['12:34 quiet newt', '#nospace']);
    });
  });

  group('quick-adding then carrying a todo away is not quite reversible', () {
    test('BUG: the empty line the insertion brought stays behind', () {
      // Quick-adding into an empty Todos chapter separates the new item from
      // the chapter that follows; carrying the todo over to the next day
      // removes the item and leaves the separator, so a day that is only ever
      // quick-added to and carried over from grows an empty line a day.
      const day = '''
# ✅ Todos

# 🗒️ Notes
- note
''';
      final added =
          DailyContentHelper.insertAfterLastTodo(day, newTodo, todoHeader);
      expect(added, '''
# ✅ Todos
$newTodo


# 🗒️ Notes
- note
''');
      expect(
        DailyContentHelper.removeUndoneTodos(added, ['quiet newt']),
        '''
# ✅ Todos


# 🗒️ Notes
- note
''',
      );
    });
  });
}
