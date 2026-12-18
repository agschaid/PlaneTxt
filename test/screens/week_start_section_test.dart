import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/first_day_of_week.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/week_provider.dart';
import 'package:planetxt/screens/preferences/week_start_section.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The settings row for the week's first day, and the dialog behind it. This is
/// where the difference between the day in use and the setting behind it has to
/// be made plain: a person comes here because the calendar broke their week in
/// the wrong place, and the row has to say both what the answer is and where it
/// came from before they can change it to something else.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The row inside the app's own localizations, wrapped as `main.dart` wraps
  /// them: the delegate is built beside the setting and rebuilt whenever it
  /// moves, so a choice made on screen is the answer the next frame speaks.
  Widget app(WeekProvider week, {Locale? locale}) => MultiProvider(
        providers: [ChangeNotifierProvider<WeekProvider>.value(value: week)],
        child: Consumer<WeekProvider>(
          builder: (context, weekProvider, child) => MaterialApp(
            locale: locale,
            localizationsDelegates: [
              WeekStartLocalizationsDelegate(
                  firstDayOfWeek: weekProvider.weekStart.weekday),
              ...AppLocalizations.localizationsDelegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: WeekStartTile()),
          ),
        ),
      );

  Future<WeekProvider> open(WidgetTester tester,
      {String? stored, Locale? locale}) async {
    SharedPreferences.setMockInitialValues(
        stored == null ? {} : {AppConstants.weekStartKey: stored});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    final week = WeekProvider();
    await tester.pumpWidget(app(week, locale: locale));
    await tester.pumpAndSettle();
    return week;
  }

  testWidgets('the row says the day, and that the language chose it',
      (tester) async {
    await open(tester);

    expect(find.text('Week Starts On'), findsOneWidget);
    expect(find.text('Sunday, where the language says'), findsOneWidget,
        reason: 'English answering, and the row not hiding where it came from');
  });

  testWidgets('a chosen day is said plain', (tester) async {
    await open(tester, stored: 'monday');

    expect(find.text('Monday'), findsOneWidget);
    expect(find.textContaining('where the language says'), findsNothing);
  });

  testWidgets('the row speaks the day in the language of the app',
      (tester) async {
    await open(tester, stored: 'monday', locale: const Locale('fr'));

    expect(find.text('Début de la semaine'), findsOneWidget);
    expect(find.text('lundi'), findsOneWidget);
  });

  testWidgets('choosing a day writes it, says it, and answers with it',
      (tester) async {
    final week = await open(tester);

    await tester.tap(find.text('Week Starts On'));
    await tester.pumpAndSettle();
    expect(find.text('The month grid, the week review and the date pickers all '
        'begin a week on this day.'), findsOneWidget);

    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Saturday')));
    await tester.pumpAndSettle();

    expect(week.weekStart, WeekStart.saturday);
    expect(SharedPrefsService.instance.getString(AppConstants.weekStartKey),
        'saturday');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Saturday'), findsOneWidget,
        reason: 'the row speaks the new answer, without the language in front');

    // The row and everything that groups days ask the same door, and the door
    // moves with the choice because the delegate is rebuilt beside it: the row
    // being right is the calendar's first column being right.
    expect(tester.element(find.byType(WeekStartTile)).firstDayOfWeek,
        DateTime.saturday);
  });

  testWidgets('choosing to ask the language again forgets the day',
      (tester) async {
    final week = await open(tester, stored: 'saturday');
    expect(find.text('Saturday'), findsOneWidget);

    await tester.tap(find.text('Week Starts On'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Where the language says')));
    await tester.pumpAndSettle();

    expect(week.weekStart, WeekStart.locale);
    expect(SharedPrefsService.instance.getString(AppConstants.weekStartKey),
        isNull);
    expect(find.text('Sunday, where the language says'), findsOneWidget,
        reason: 'the answer moved back to the language with the choice');
  });

  testWidgets('the dialog is the question and the three days, in the language',
      (tester) async {
    await open(tester, locale: const Locale('fr'));

    await tester.tap(find.text('Début de la semaine'));
    await tester.pumpAndSettle();

    expect(find.text('Selon la langue'), findsOneWidget);
    // The three days are the calendar's own names for them, not strings of the
    // app's, which is what makes them read like the columns they name.
    for (final day in ['lundi', 'samedi', 'dimanche']) {
      expect(find.descendant(of: find.byType(AlertDialog), matching: find.text(day)),
          findsOneWidget,
          reason: day);
    }
    // And the row underneath already answers with the language's day.
    expect(find.text('lundi, selon la langue'), findsOneWidget);
  });

  testWidgets('the settled answer is what the row spoke', (tester) async {
    // The row reads the same door the calendar does, so a row saying Saturday
    // means `context.firstDayOfWeek` says seven wherever it is asked.
    await open(tester, stored: 'saturday');
    final context = tester.element(find.text('Week Starts On'));
    expect(context.firstDayOfWeek, DateTime.saturday);
  });
}
