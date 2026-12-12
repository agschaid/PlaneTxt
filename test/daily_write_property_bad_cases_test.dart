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
// The five cases of the first round that came from the writer bounding a
// chapter where the reader does not went that way and are properties now.

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/utils/daily_content_helper.dart';

const eventHeader = AppConstants.defaultEventHeaderRegex;
const todoHeader = AppConstants.defaultTodoHeaderRegex;

const newEvent = '- @12:34 quiet newt';
const newTodo = '- [ ] quiet newt';

void main() {
  group('sharing calendar events looks for duplicates in one chapter', () {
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
