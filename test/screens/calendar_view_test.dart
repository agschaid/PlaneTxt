import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/first_day_of_week.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/calendar_view.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  late Directory tempDir;
  late DailyFileProvider provider;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_calendar_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    Directory('${root.path}/dailies').createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    // The day's screen reads the settings - among them which program opens a
    // file - from the device, as it does in the app.
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    provider = DailyFileProvider();
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  // The providers the screen is opened under in the app: the days, and the
  // settings beside them, which say what the day's chapters are and what
  // program opens a file.
  Widget calendar() => MultiProvider(
        providers: [
          ChangeNotifierProvider<DailyFileProvider>.value(value: provider),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: const MaterialApp(home: Scaffold(body: CalendarView())),
      );

  testWidgets('shows a day selected from outside, like an ICS import',
      (tester) async {
    await tester.pumpWidget(calendar());

    provider.setSelectedDate('20271225');
    await tester.pumpAndSettle();

    expect(find.text('December 2027'), findsOneWidget);
  });

  testWidgets('opens on the day selected before it was built',
      (tester) async {
    provider.setSelectedDate('20271225');

    await tester.pumpWidget(calendar());
    await tester.pumpAndSettle();

    expect(find.text('December 2027'), findsOneWidget);
  });
  testWidgets('ignores a day the calendar cannot show', (tester) async {
    await tester.pumpWidget(calendar());
    final shown = find.textContaining(RegExp(r'\d{4}$'));
    final before = (tester.widget(shown.first) as Text).data;

    provider.setSelectedDate('21500101'); // past the calendar's last day
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect((tester.widget(shown.first) as Text).data, before);
  });
  testWidgets('a swipe on the day moves to the next or previous day',
      (tester) async {
    provider.setSelectedDate('20271015');
    await tester.pumpWidget(calendar());
    await tester.pumpAndSettle();

    await tester.fling(find.text('Fri 15 Oct'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(provider.selectedDate, '20271016');

    await tester.fling(find.text('Sat 16 Oct'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    await tester.fling(find.text('Fri 15 Oct'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(provider.selectedDate, '20271014');
  });

  testWidgets('Today brings the calendar back to today', (tester) async {
    provider.setSelectedDate('20271015');
    await tester.pumpWidget(calendar());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    expect(provider.selectedDate,
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}');
    expect(find.text('Today'), findsNothing);
  });

  testWidgets('an empty day offers to start it', (tester) async {
    await tester.pumpWidget(calendar());
    await tester.pumpAndSettle();

    expect(find.text('Nothing planned yet today'), findsOneWidget);
    expect(find.text('Start the day'), findsOneWidget);
  });
  group('carry-over prompt', () {
    String dateOf(DateTime d) => '${d.year}'
        '${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

    Future<void> withYesterday(WidgetTester tester, String content) async {
      final now = DateTime.now();
      final yesterday = dateOf(DateTime(now.year, now.month, now.day - 1));
      File('${tempDir.path}/Org/dailies/$yesterday.md')
          .writeAsStringSync(content);
      await tester.runAsync(() => provider.loadDailyFiles());
    }

    testWidgets('offers yesterday\'s undone todos, until dismissed',
        (tester) async {
      await withYesterday(tester, '- [ ] call the bank\n- [x] done');
      await tester.pumpWidget(calendar());
      await tester.pumpAndSettle();

      expect(find.textContaining('1 todo left undone'), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.textContaining('left undone'), findsNothing);
    });

    testWidgets('opens the carry-over with those todos ticked',
        (tester) async {
      await withYesterday(tester, '- [ ] call the bank');
      await tester.pumpWidget(calendar());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Carry over'));
      await tester.pumpAndSettle();

      final tile = tester.widget<CheckboxListTile>(
          find.widgetWithText(CheckboxListTile, 'call the bank'));
      expect(tile.value, isTrue);
    });
    testWidgets('holds its tongue about a day whose todos are put aside',
        (tester) async {
      // The todo is in the file to read and to find by a search, and the day
      // is none the less quiet: no todo of the day's is left undone.
      await withYesterday(tester, '> - [ ] call the bank\n');
      await tester.pumpWidget(calendar());
      await tester.pumpAndSettle();

      expect(find.textContaining('left undone'), findsNothing);
    });
  });

  group('a long press on a todo', () {
    /// The day the row stands in, and the later one the picker was asked for.
    File day() => File('${tempDir.path}/Org/dailies/20271015.md');
    File later() => File('${tempDir.path}/Org/dailies/20271018.md');

    /// The calendar with the settings it reads to write a day it has not seen.
    Future<void> pumpDayWithTodo(WidgetTester tester) async {
      // Room for the whole screen and the snackbar under it: on the default
      // 800x600 of a widget test the bottom of a snackbar is off the surface,
      // and a press on its Undo lands on nothing.
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
      final theme = ThemeProvider();
      addTearDown(theme.dispose);
      day().writeAsStringSync(
          '# Todos\n- [ ] Call the plumber\n    ask for the morning\n');
      provider.setSelectedDate('20271015');
      await tester.runAsync(() => provider.ensureDailyFileLoaded('20271015'));
      await tester.pumpWidget(ChangeNotifierProvider<DailyFileProvider>.value(
        value: provider,
        child: ChangeNotifierProvider<ThemeProvider>.value(
          value: theme,
          child: const MaterialApp(home: Scaffold(body: CalendarView())),
        ),
      ));
      await tester.pumpAndSettle();
    }

    /// A press whose answer is a write, and the waiting such a write needs in
    /// a widget test: the file is a real one, which the fake clock lets
    /// finish only between a real wait and a frame, so those are given one
    /// after the other until the day answers [asked]. A few frames follow,
    /// and no more than a few: pumping until settled would run out the timer
    /// that dismisses the snackbar the write says its answer in.
    Future<void> pressed(WidgetTester tester, Finder button,
        bool Function() answered) async {
      // Frames first: a snackbar that is still sliding in is not yet where
      // its centre says it is, and a tap on it lands on nothing.
      await tester.pumpAndSettle();
      await tester.tap(button);
      // Eight turns of waiting after the days have answered, which is what a
      // write needs to get back to the screen and say what it did there.
      for (var turn = 0, waits = 0; turn < 40 && waits < 8; turn++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)));
        await tester.pump(const Duration(milliseconds: 10));
        if (answered()) waits++;
      }
    }

    testWidgets('hides the todo of the row, and Undo shows it again',
        (tester) async {
      await pumpDayWithTodo(tester);

      await tester.longPress(find.text('Call the plumber'));
      await tester.pumpAndSettle();
      await pressed(tester, find.text('Hide'),
          () => day().readAsStringSync().contains('>> - [ ] Call'));

      expect(day().readAsStringSync(),
          '# Todos\n>> - [ ] Call the plumber\n    ask for the morning\n');
      expect(find.text('Todo set aside in its day'), findsOneWidget);

      await pressed(tester, find.text('Undo'),
          () => !day().readAsStringSync().contains('>>'));

      expect(day().readAsStringSync(),
          '# Todos\n- [ ] Call the plumber\n    ask for the morning\n');
      // A write leaves the provider watching its own back for two seconds;
      // the frames run that out so no timer is left standing when the test
      // ends.
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('postpones it to the day the picker names, and back',
        (tester) async {
      await pumpDayWithTodo(tester);

      await tester.longPress(find.text('Call the plumber'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Postpone'));
      await tester.pumpAndSettle();

      // The picker opens on the day after the row's own: a todo is put off to
      // a day that has not gone by.
      expect(find.text('Which day should take it?'), findsOneWidget);
      final picker = find.byType(DatePickerDialog);
      await tester.tap(find.descendant(of: picker, matching: find.text('18')));
      await tester.pumpAndSettle();
      await pressed(tester, find.widgetWithText(TextButton, 'OK'),
          () => day().readAsStringSync().contains('>> moved to') &&
              later().readAsStringSync().contains('Call the plumber'));

      expect(day().readAsStringSync(),
          '# Todos\n>> moved to 18.10.2027 - [ ] Call the plumber\n');
      // The todo arrived with what was written under it, into a day that had
      // no file until it was asked for one.
      expect(later().readAsStringSync(),
          contains('- [ ] Call the plumber\n    ask for the morning'));
      expect(find.text('Postponed to 18/10/2027'), findsOneWidget);

      await pressed(tester, find.text('Undo'),
          () => !day().readAsStringSync().contains('>>') &&
              !later().readAsStringSync().contains('Call the plumber'));

      expect(day().readAsStringSync(),
          '# Todos\n- [ ] Call the plumber\n    ask for the morning\n');
      expect(later().readAsStringSync(), isNot(contains('Call the plumber')));
      await tester.pump(const Duration(seconds: 3));
    });
  });

  /// The calendar inside the localizations the app builds, which is where the
  /// week's first day is answered: the plain `MaterialApp` the tests above use
  /// carries no calendar data of a language at all, and so is no place to ask
  /// which column a month begins in.
  Widget calendarIn({int? firstDayOfWeek}) => MultiProvider(
        providers: [
          ChangeNotifierProvider<DailyFileProvider>.value(value: provider),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: MaterialApp(
          localizationsDelegates: [
            WeekStartLocalizationsDelegate(firstDayOfWeek: firstDayOfWeek),
            ...AppLocalizations.localizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: CalendarView()),
        ),
      );

  /// The month grid's row of day names, left to right.
  ///
  /// The grid is looked for by a predicate rather than `find.byType`, because the
  /// one in the tree is a `TableCalendar` of days and `byType` compares the type
  /// with its argument exactly, generics included.
  List<String> weekRow(WidgetTester tester) => [
        for (final text in tester.widgetList<Text>(find.descendant(
            of: find.byWidgetPredicate(
                (widget) => widget is TableCalendar<DailyFile>),
            matching: find.byType(Text))))
          if (_dayNames.contains(text.data)) text.data!,
      ];

  testWidgets('the month grid begins where the app says the week starts',
      (tester) async {
    await tester.pumpWidget(calendarIn(firstDayOfWeek: DateTime.monday));
    await tester.pumpAndSettle();
    expect(weekRow(tester),
        ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']);

    await tester.pumpWidget(calendarIn());
    await tester.pumpAndSettle();
    expect(weekRow(tester).first, 'Sun',
        reason: 'nothing chosen, English answering: the same answer the date '
            'pickers give, which is the point');

    await tester.pumpWidget(calendarIn(firstDayOfWeek: DateTime.saturday));
    await tester.pumpAndSettle();
    expect(weekRow(tester),
        ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri']);
  });

  testWidgets('the day is opened by the edit button it has always had, '
      'terminal editor or not', (tester) async {
    // Asked for before the screen is built, as it is on a machine where the
    // person wants the program of their own writing the day.
    SharedPreferences.setMockInitialValues({
      AppConstants.editInTerminalKey: true,
    });
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    File('${tempDir.path}/Org/dailies/20271015.md')
        .writeAsStringSync('# Todos\n- [ ] buy milk\n');
    provider.setSelectedDate('20271015');
    await tester.runAsync(() => provider.loadDailyFiles());

    await tester.pumpWidget(calendarIn());
    await tester.pumpAndSettle();

    // The same button as ever, and nothing between it and the file: no menu of
    // chapters to choose from on the way to a program that opens at a line.
    expect(find.byTooltip('Edit daily notes'), findsOneWidget);
    expect(find.byIcon(Icons.edit), findsOneWidget);
    expect(find.byIcon(Icons.terminal), findsNothing);
  });
}

/// The month grid spells its row of days out, three letters apiece, in English.
const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
