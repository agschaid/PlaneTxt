import 'config.dart';

/// Turns the `--date` of a command into the `yyyyMMdd` key a day lives by.
class DayDate {
  /// The day as the days' files key it, `20261214`.
  final String key;

  const DayDate(this.key);

  /// The day `--date` asks for: `YYYY-MM-DD`, an integer counted from
  /// today (0 today, 1 tomorrow, -1 yesterday), or today when no value
  /// was given.
  factory DayDate.resolve(String? value, {DateTime? today}) {
    final from = today ?? DateTime.now();
    if (value == null || value.isEmpty) {
      return DayDate(_key(from.year, from.month, from.day));
    }
    final relative = int.tryParse(value.trim());
    if (relative != null) {
      final day = DateTime(from.year, from.month, from.day)
          .add(Duration(days: relative));
      return DayDate(_key(day.year, day.month, day.day));
    }
    final absolute =
        RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
    if (absolute != null) {
      final year = int.parse(absolute.group(1)!);
      final month = int.parse(absolute.group(2)!);
      final day = int.parse(absolute.group(3)!);
      final date = DateTime(year, month, day);
      if (date.year == year &&
          date.month == month &&
          date.day == day) {
        return DayDate(_key(year, month, day));
      }
    }
    throw CliFailure('"$value" is no date: give YYYY-MM-DD or a number '
        'of days from today');
  }

  /// The day as a reader writes it, `2026-12-14`.
  String get display =>
      '${key.substring(0, 4)}-${key.substring(4, 6)}-${key.substring(6)}';

  static String _key(int year, int month, int day) =>
      '$year${month.toString().padLeft(2, '0')}'
      '${day.toString().padLeft(2, '0')}';
}
