import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/services/widget_service.dart';

const _date = '20261212';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WidgetService.widgetEvents', () {
    test('lists the events with no time first, then by hour', () {
      const content = '''
# Events
- @18:00 dinner
- @ birthday
  call mum
- @09:30 standup
''';

      expect(WidgetService.widgetEvents(_date, content),
          ['birthday', '09:30 standup', '18:00 dinner']);
    });

    test('sorts the hours it lists', () {
      const content = '# Events\n- @07:00 run\n- @06:45 wake up\n';

      expect(WidgetService.widgetEvents(_date, content),
          ['06:45 wake up', '07:00 run']);
    });

    test('holds to three events', () {
      const content =
          '# Events\n- @ birthday\n- @09:00 a\n- @10:00 b\n- @11:00 c\n';

      expect(WidgetService.widgetEvents(_date, content),
          ['birthday', '09:00 a', '10:00 b']);
    });

    test('leaves out what is no event', () {
      const content = '''
# Events
- @
- @alice is prose
meet me at @09:00
- [ ] a task
''';

      expect(WidgetService.widgetEvents(_date, content), isEmpty);
    });

    test('leaves out the event the day put aside', () {
      const content = '''
# Events
- @09:30 standup
> - @10:00 standup, again
''';

      expect(WidgetService.widgetEvents(_date, content), ['09:30 standup']);
    });
  });

  group('WidgetService.widgetTodos', () {
    test('draws the box of each todo as a mark', () {
      const content = '# Todos\n- [ ] buy milk\n- [x] call mom\n';

      expect(WidgetService.widgetTodos(content), ['○ buy milk', '✓ call mom']);
    });

    test('leaves out the todo the day put aside', () {
      // A line behind a `>` is no todo, so the home screen never sees it. What
      // the mark hides is prose, a quotation, which the widget never listed
      // either: it lists the day's boxes and nothing else.
      const content = '# Todos\n- [ ] buy milk\n> - [ ] hidden milk\n'
          '> Churchill said: buy milk\n';

      expect(WidgetService.widgetTodos(content), ['○ buy milk']);
    });

    test('the todo in hand leads the five, and the one that waits is not one',
        () {
      // Five lines beside the app's icon answer "what now", which is the
      // question a parked todo cannot answer. The one being worked on is put
      // first for the same reason, and what the day is done with last.
      const content = '# Todos\n- [ ] buy milk\n- [ ] ? wait for Ana\n'
          '- [ ] _ fix the gate\n- [ ] ! call the plumber\n'
          '- [x] water the plants\n';

      expect(WidgetService.widgetTodos(content), [
        '○ fix the gate',
        '○ buy milk',
        '○ call the plumber',
        '✓ water the plants',
      ]);
    });

    test('the signs are read and not printed, unless they are the words', () {
      // A `?` on a home screen is a character whose meaning is a legend away, so
      // the signs are said by a line's place in the list rather than written
      // out. Words that only happen to begin with a sign are said as written.
      const content = '# Todos\n- [ ] !important thing\n- [ ] !\n'
          '- [ ] !_ fix the gate\n';

      expect(WidgetService.widgetTodos(content), [
        '○ fix the gate',
        '○ !important thing',
        '○ !',
      ]);
    });
  });
}
