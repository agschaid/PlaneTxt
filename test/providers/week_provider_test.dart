import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/week_provider.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The device's memory of where a week starts, which is a name in the settings
/// and an enum everywhere else. The interesting part is what is *not* written: a
/// device that never chose and a device that chose to ask the language mean the
/// same thing, and a settings file is a poor place to keep a distinction nobody
/// can see.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
  });

  test('a device that never chose asks its language', () {
    expect(WeekProvider().weekStart, WeekStart.locale);
  });

  test('the chosen day is remembered by name', () async {
    await WeekProvider().setWeekStart(WeekStart.saturday);

    expect(SharedPrefsService.instance.getString(AppConstants.weekStartKey),
        'saturday');
    expect(WeekProvider().weekStart, WeekStart.saturday,
        reason: 'a fresh provider reads the same answer back');
  });

  test('letting the language answer leaves nothing behind', () async {
    final provider = WeekProvider();
    await provider.setWeekStart(WeekStart.sunday);
    await provider.setWeekStart(WeekStart.locale);

    expect(SharedPrefsService.instance.getString(AppConstants.weekStartKey),
        isNull,
        reason: 'the default is the absence of a choice, not a word for it');
    expect(WeekProvider().weekStart, WeekStart.locale);
  });

  test('a name the app no longer offers is no answer at all', () async {
    // Settings outlive the versions that wrote them.
    SharedPreferences.setMockInitialValues({AppConstants.weekStartKey: 'tuesday'});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());

    expect(WeekProvider().weekStart, WeekStart.locale);
  });

  test('the screen looking at the day hears the moment it moves', () async {
    final provider = WeekProvider();
    var heard = 0;
    provider.addListener(() => heard++);

    await provider.setWeekStart(WeekStart.monday);
    expect(heard, 1);
    expect(provider.weekStart, WeekStart.monday);

    await provider.setWeekStart(WeekStart.monday);
    expect(heard, 1, reason: 'nothing moved, so nothing to rebuild for');
  });

  test('the days a person can choose name themselves', () {
    expect(WeekStart.locale.weekday, isNull);
    expect(WeekStart.monday.weekday, DateTime.monday);
    expect(WeekStart.saturday.weekday, DateTime.saturday);
    expect(WeekStart.sunday.weekday, DateTime.sunday);
  });
}
