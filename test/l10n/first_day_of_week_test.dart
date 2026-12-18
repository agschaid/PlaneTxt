import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/l10n/first_day_of_week.dart';
import 'package:planetxt/l10n/l10n.dart';

/// The door a week's first day is written in at: a delegate in front of Flutter's
/// own, changing the one number a date picker asks and leaving the other 156
/// strings to the language.
///
/// What is worth testing here is that nothing else came with the number. The
/// month grid and the week review ask [WeekStartContext.firstDayOfWeek] and so
/// cannot disagree with a picker by construction; what could go wrong is the
/// picker answering another question - the locale's, because the delegate did not
/// arrive in front, or the previous one's, because a delegate that changed was
/// never reloaded - and both of those are only visible in what the picker draws.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A widget saying the settled answer, inside the localizations the app builds:
  /// this delegate first, the app's own behind it, as `main.dart` arranges them.
  ///
  /// Reading the answer on the first frame is part of the test. A delegate whose
  /// `load` returned a Future of its own would leave the first frame with no
  /// [MaterialLocalizations] at all, and the assertion inside
  /// `MaterialLocalizations.of` is the loudest way to hear about that.
  Widget probe({int? firstDayOfWeek, Locale locale = const Locale('en')}) =>
      MaterialApp(
        locale: locale,
        localizationsDelegates: [
          WeekStartLocalizationsDelegate(firstDayOfWeek: firstDayOfWeek),
          ...AppLocalizations.localizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) =>
              Text('${context.firstDayOfWeek}', key: const Key('answer')),
        ),
      );

  testWidgets('the language answers when nothing was chosen', (tester) async {
    await tester.pumpWidget(probe());
    expect(find.text('${DateTime.sunday}'), findsOneWidget,
        reason: 'English begins its week on Sunday');

    await tester.pumpWidget(probe(locale: const Locale('fr')));
    expect(find.text('${DateTime.monday}'), findsOneWidget,
        reason: 'French begins its week on Monday');
  });

  testWidgets('a chosen day answers instead of the language', (tester) async {
    for (final chosen in [
      DateTime.monday,
      DateTime.saturday,
      DateTime.sunday,
    ]) {
      for (final locale in [const Locale('en'), const Locale('fr')]) {
        await tester.pumpWidget(probe(firstDayOfWeek: chosen, locale: locale));
        await tester.pumpAndSettle();
        expect(find.text('$chosen'), findsOneWidget,
            reason: '$locale was asked for the week starting $chosen');
      }
    }
  });

  testWidgets('a changed choice is the answer, not the one before it',
      (tester) async {
    // The same delegate class with another number in it. [Localizations] keeps
    // what it loaded until a delegate says it should reload, so a `shouldReload`
    // that answered falsely would leave the old day in place quietly, which is a
    // setting that does nothing and looks like a broken app.
    await tester.pumpWidget(probe(firstDayOfWeek: DateTime.monday));
    expect(find.text('${DateTime.monday}'), findsOneWidget);

    await tester.pumpWidget(probe(firstDayOfWeek: DateTime.sunday));
    await tester.pumpAndSettle();
    expect(find.text('${DateTime.sunday}'), findsOneWidget);

    await tester.pumpWidget(probe());
    await tester.pumpAndSettle();
    expect(find.text('${DateTime.sunday}'), findsOneWidget,
        reason: 'nothing chosen again: English, Sunday');
  });

  /// The narrow day letters a date picker's header row shows, left to right.
  Future<List<String>> pickerHeader(
    WidgetTester tester, {
    int? firstDayOfWeek,
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      localizationsDelegates: [
        WeekStartLocalizationsDelegate(firstDayOfWeek: firstDayOfWeek),
        ...AppLocalizations.localizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showDatePicker(
            context: context,
            initialDate: DateTime(2026, 10, 8),
            firstDate: DateTime(2026),
            lastDate: DateTime(2027),
          ),
          child: const Text('pick'),
        ),
      ),
    ));
    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();

    // A letter rather than a digit keeps the day cells out: this is the row
    // above them, which is where the week's first day is drawn.
    return tester
        .widgetList<Text>(find.descendant(
            of: find.byType(CalendarDatePicker),
            matching: find.byWidgetPredicate((widget) => widget is Text &&
                widget.data != null &&
                RegExp('^[A-ZÀ-Ü]\$').hasMatch(widget.data!))))
        .map((day) => day.data!)
        .toList();
  }

  testWidgets('a date picker opens its week where the app does',
      (tester) async {
    // This is the whole reason for the delegate: the picker has no parameter for
    // the first day of the week, so the only way to agree with the calendar
    // beside it is to answer its question about the locale differently.
    expect(await pickerHeader(tester, firstDayOfWeek: DateTime.monday),
        ['M', 'T', 'W', 'T', 'F', 'S', 'S']);

    expect(await pickerHeader(tester), ['S', 'M', 'T', 'W', 'T', 'F', 'S'],
        reason: 'nothing chosen: English, Sunday');

    expect(
        await pickerHeader(tester,
            firstDayOfWeek: DateTime.saturday, locale: const Locale('fr')),
        ['S', 'D', 'L', 'M', 'M', 'J', 'V'],
        reason: 'Saturday first, in French, with the day names to match');
  });
}
