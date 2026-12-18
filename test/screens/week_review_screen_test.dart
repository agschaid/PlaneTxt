import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/l10n/first_day_of_week.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/week_provider.dart';
import 'package:planetxt/screens/week_review_screen.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DailyFileProvider provider;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_week_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    final dailies = Directory('${root.path}/dailies')..createSync();
    File('${dailies.path}/20261005.md').writeAsStringSync('- [ ] call the bank');
    File('${dailies.path}/20261007.md').writeAsStringSync('- [ ] call the bank');
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    provider = DailyFileProvider();
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// The review as the app shows it: the days' provider, the device's word for
  /// where a week starts, and the localizations the app builds - which the
  /// review asks about rather than deciding for itself, so a test that means a
  /// Monday has to say so rather than trust the language of the machine running
  /// it.
  Future<void> open(WidgetTester tester,
      {WeekStart weekStart = WeekStart.locale,
      Locale? locale,
      bool openByNavigating = false}) async {
    await tester.runAsync(() => provider.loadDailyFiles());
    final week = WeekProvider();
    await week.setWeekStart(weekStart);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<DailyFileProvider>.value(value: provider),
        ChangeNotifierProvider<WeekProvider>.value(value: week),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: [
          WeekStartLocalizationsDelegate(
              firstDayOfWeek: weekStart.weekday),
          ...AppLocalizations.localizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => openByNavigating
              ? TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          WeekReviewScreen(day: DateTime(2026, 10, 8)))),
                  child: const Text('open'),
                )
              : WeekReviewScreen(day: DateTime(2026, 10, 8)),
        ),
      ),
    ));
    if (openByNavigating) {
      await tester.tap(find.text('open'));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('shows the week and opens a day in the calendar',
      (tester) async {
    // A Monday's week, because it is the week the days below are written in.
    await open(tester, weekStart: WeekStart.monday, openByNavigating: true);

    expect(find.text('5 Oct to 11 Oct 2026'), findsOneWidget);
    expect(find.text('Carried over'), findsOneWidget);
    expect(find.text('on 2 days'), findsOneWidget);

    await tester.tap(find.text('Wed 7 Oct'));
    await tester.pumpAndSettle();
    expect(provider.selectedDate, '20261007');
    expect(find.byType(WeekReviewScreen), findsNothing);
  });

  testWidgets('counts the week from the day the person chose', (tester) async {
    await open(tester, weekStart: WeekStart.sunday);

    // Sunday 4 to Saturday 10: the review holds the week the person counts,
    // which is the only promise this screen makes about dates.
    expect(find.text('4 Oct to 10 Oct 2026'), findsOneWidget);
  });

  testWidgets('asks the language where it does not know', (tester) async {
    // Nothing chosen, English answering: Sunday. The point of this test is that
    // the answer came from the language rather than from a Monday nobody asked
    // for, so it is the other half of the previous one.
    await open(tester);

    expect(find.text('4 Oct to 10 Oct 2026'), findsOneWidget);
  });

  testWidgets('speaks the language of the app, dates included (#6)',
      (tester) async {
    await open(tester, locale: const Locale('fr'));

    expect(find.text('Revue de la semaine'), findsOneWidget);
    // French begins its week on Monday, which is what nothing-chosen means.
    expect(find.text('Du 5 oct. au 11 oct. 2026'), findsOneWidget);
    expect(find.text('Reportées'), findsOneWidget);
    expect(find.text('sur 2 jours'), findsOneWidget);
    expect(find.text('mer. 7 oct.'), findsOneWidget);
  });

  testWidgets('a chosen day is the answer in another language too',
      (tester) async {
    await open(tester, weekStart: WeekStart.sunday, locale: const Locale('fr'));

    expect(find.text('Du 4 oct. au 10 oct. 2026'), findsOneWidget);
  });
}
