import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

const day = '''# 📅 Events

- @09:30 Standup

# ✅ Todos

- [ ] Old one
- [ ] Another old one

# 📝 Logs

- ! Called the council
''';

const todos = r'^#{1,2}\s+.*(Todos?|Tasks?)';

void main() {
  group('replaceSection', () {
    test('the chapter holds the new lines and nothing else', () {
      final out = DailyContentHelper.replaceSection(
          day, '- [ ] New one\n- [ ] Another', todos);
      expect(out, '''# 📅 Events

- @09:30 Standup

# ✅ Todos

- [ ] New one
- [ ] Another

# 📝 Logs

- ! Called the council
''');
    });

    test('an empty body leaves the chapter standing empty', () {
      final out = DailyContentHelper.replaceSection(day, '', todos);
      expect(out, contains('# ✅ Todos\n\n# 📝 Logs'));
      expect(out, isNot(contains('Old one')));
    });

    test('a description goes with its item', () {
      final out = DailyContentHelper.replaceSection(
          day, '- [ ] New one\n    with breath', todos);
      expect(out, contains('- [ ] New one\n    with breath'));
    });

    test('a day without the chapter takes the lines at its end', () {
      final out = DailyContentHelper.replaceSection(
          '# 📝 Logs\n\n- Only a log\n', '- ! Out of place', todos);
      expect(out, endsWith('- ! Out of place'));
    });

    test('CRLF files keep their line endings', () {
      final out = DailyContentHelper.replaceSection(
          day.replaceAll('\n', '\r\n'), '- [ ] New one', todos);
      expect(out, contains('- [ ] New one\r\n\r\n# 📝 Logs'));
      expect(out.replaceAll('\r\n', ''), isNot(contains('\n')));
    });

    test('a broken pattern leaves the day as it was', () {
      final out = DailyContentHelper.replaceSection(day, '- [ ] x', '((');
      expect(out, day);
    });
  });
}
