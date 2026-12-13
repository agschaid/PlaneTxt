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
  });
}
