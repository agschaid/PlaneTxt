import 'package:planetxt_cli/src/config.dart';
import 'package:planetxt_cli/src/day_date.dart';
import 'package:test/test.dart';

void main() {
  group('DayDate', () {
    final today = DateTime(2026, 12, 14);

    test('no date is today', () {
      expect(DayDate.resolve(null, today: today).key, '20261214');
    });

    test('an absolute date is that day', () {
      expect(DayDate.resolve('2025-01-05', today: today).key, '20250105');
    });

    test('numbers count days from today, both ways', () {
      expect(DayDate.resolve('0', today: today).key, '20261214');
      expect(DayDate.resolve('3', today: today).key, '20261217');
      expect(DayDate.resolve('-1', today: today).key, '20261213');
    });

    test('the count crosses months and years', () {
      expect(DayDate.resolve('20', today: today).key, '20270103');
      expect(DayDate.resolve('-350', today: today).key, '20251229');
    });

    test('a real calendar date, not a rolling one', () {
      expect(() => DayDate.resolve('2026-02-30'), throwsA(isA<CliFailure>()));
      expect(() => DayDate.resolve('2026-13-01'), throwsA(isA<CliFailure>()));
    });

    test('nonsense fails the way an impossible date does', () {
      expect(() => DayDate.resolve('yesterday'),
          throwsA(isA<CliFailure>()));
      expect(() => DayDate.resolve('14-12-2026'),
          throwsA(isA<CliFailure>()));
    });

    test('the display puts dashes in the key', () {
      expect(DayDate('20261214').display, '2026-12-14');
    });
  });
}
