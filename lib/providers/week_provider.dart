import 'package:flutter/foundation.dart';

import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/services/shared_prefs_service.dart';

/// Where a week starts, as the person on this device said.
///
/// Only three days can be chosen because only three days a month can begin a
/// grid: `table_calendar` knows no other, and of the worlds' several weeks the
/// one a calendar has to pick between is Monday-first, Saturday-first or
/// Sunday-first.
///
/// [locale] chooses nothing and lets the app's language answer, which is what
/// Flutter's own date picker does while nobody tells it otherwise - Monday for
/// French, Sunday for American English. That is the default because a week is
/// rarely a matter of taste: it is the week a person was raised with, and the
/// language already knows it. The three named days are there because the
/// language is often only nearly right - a person reading English may have
/// counted Mondays their whole working life - and a calendar whose week breaks
/// on the wrong side of the weekend is wrong every month of the year.
enum WeekStart {
  locale,
  monday,
  saturday,
  sunday;

  /// The day as a `DateTime.weekday` number, or null where the language is the
  /// one asked to answer.
  int? get weekday => switch (this) {
        WeekStart.locale => null,
        WeekStart.monday => DateTime.monday,
        WeekStart.saturday => DateTime.saturday,
        WeekStart.sunday => DateTime.sunday,
      };

  /// A stored name read back. Anything the app no longer offers, or no name at
  /// all, is a machine that never chose, which is the same answer as [locale].
  static WeekStart named(String? stored) => WeekStart.values.firstWhere(
        (start) => start.name == stored,
        orElse: () => WeekStart.locale,
      );
}

/// The device's word for where a week starts, asked by the month grid, by the
/// week review and by the date pickers - see `first_day_of_week.dart` for how
/// the answer reaches the last of those, which Flutter gives no parameter for.
///
/// This says which day was *chosen*, which is not always the day in use: the
/// choice can be to let the language answer, and only the app's localizations
/// know what the language says. Everything that groups days asks them rather
/// than computing a week for itself, which is the only way the three can be
/// seen to agree.
class WeekProvider extends ChangeNotifier {
  WeekStart _start;

  WeekProvider()
      : _start = WeekStart.named(SharedPrefsService.instance
            .getString(AppConstants.weekStartKey));

  WeekStart get weekStart => _start;

  /// Chooses [start] and remembers it. Letting the language answer is stored as
  /// nothing at all rather than as the word `locale`: a device that never chose
  /// and a device that chose to ask the language mean the same thing, and the
  /// settings should not keep a value to explain later.
  Future<void> setWeekStart(WeekStart start) async {
    if (start == _start) return;
    _start = start;
    notifyListeners();
    final prefs = SharedPrefsService.instance;
    if (start == WeekStart.locale) {
      await prefs.remove(AppConstants.weekStartKey);
    } else {
      await prefs.setString(AppConstants.weekStartKey, start.name);
    }
  }
}
