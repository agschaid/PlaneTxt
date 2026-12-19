import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/quick_add_modal.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  /// The quick add of an event, on a phone: what it writes ends up in [added].
  /// The dialog scrolls when the screen is short, so [tap] scrolls to whatever
  /// a test reaches for.
  Future<void> pumpQuickAdd(
    WidgetTester tester,
    List<String> added,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: QuickAddModal(
          selectedDate: DateTime(2026, 10, 11),
          onAdd: (line, _) => added.add(line),
        ),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'quiet newt');
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.tap(what);
    await tester.pump();
  }

  Finder timeButton() => find.widgetWithIcon(OutlinedButton, Icons.access_time);

  testWidgets('an event is written at the hour the button shows',
      (tester) async {
    final added = <String>[];
    await pumpQuickAdd(tester, added);

    final label =
        find.descendant(of: timeButton(), matching: find.byType(Text));
    final shown = tester.widget<Text>(label).data;
    await tap(tester, find.text('Add Event'));

    expect(shown, matches(RegExp(r'^\d{2}:\d{2}$')));
    expect(added.single, '- @$shown quiet newt');
  });

  testWidgets('ticking "All day" asks for no hour and writes none',
      (tester) async {
    final added = <String>[];
    await pumpQuickAdd(tester, added);

    await tap(tester, find.text('All day'));
    expect(tester.widget<OutlinedButton>(timeButton()).onPressed, isNull);

    await tap(tester, find.text('Add Event'));

    expect(added.single, '- @ quiet newt');
    expect(tester.takeException(), isNull);
  });

  testWidgets('the hour comes back when the box is unticked', (tester) async {
    await pumpQuickAdd(tester, []);

    await tap(tester, find.text('All day'));
    await tap(tester, find.byType(Checkbox));

    expect(tester.widget<OutlinedButton>(timeButton()).onPressed, isNotNull);
  });

  testWidgets('no other choice is offered an hour, so none is shown',
      (tester) async {
    await pumpQuickAdd(tester, []);

    await tap(tester, find.text('Todo'));

    expect(timeButton(), findsNothing);
    expect(find.text('All day'), findsNothing);
  });

  testWidgets('a log is written with the hour it was added at', (tester) async {
    final added = <String>[];
    await pumpQuickAdd(tester, added);

    await tap(tester, find.text('Log'));
    // Which hour is never asked for: the log is offered the hour, not a picker
    // to choose one, because the person is writing down a thing that happened.
    expect(timeButton(), findsNothing);
    expect(find.text('All day'), findsNothing);

    await tap(tester, find.text('Add Log'));

    expect(added.single, matches(RegExp(r'^- @\d{2}:\d{2} quiet newt$')));
  });

  testWidgets('a log asked for without its hour says it is a log and no more',
      (tester) async {
    final added = <String>[];
    await pumpQuickAdd(tester, added);

    await tap(tester, find.text('Log'));
    await tap(tester, find.text('With the hour it happened at'));
    await tap(tester, find.text('Add Log'));

    expect(added.single, '- ! quiet newt');
  });

  // The decision the shape takes, pinned where it is taken. A line of a day is
  // read by its mark and not by the chapter it stands in, so the quick add's
  // timed log is an event on the day's screen while staying in the logs chapter
  // of the file: the file keeps a log, the screen shows an agenda. Both halves
  // are wanted, so both are asserted here - if the reader ever changes which of
  // the two wins, this says the shape was written with that in mind.
  group('a logged thing that is an event', () {
    const day = '''
# Events
- @10:00 stand-up

# Logs
- @14:32 plumber came and went
- ! plumber came and went
''';

    test('the hour is read, and the chapter is not asked', () {
      final events = MarkdownParser.parseEvents('20261218', day);

      expect(events.map((event) => event.title),
          containsAll(<String>['stand-up', 'plumber came and went']));
      expect(
          events
              .firstWhere((event) => event.title == 'plumber came and went')
              .time
              ?.hour,
          14,
          reason: 'the log kept its hour when the day read it');
    });

    test('the one with an hour is on the agenda and the other is in the logs',
        () {
      final logs =
          MarkdownParser.parseFreeText(day, logHeaderRegex: 'Logs').logs;

      // The timed line is gone from the logs the day lists: it is an event now.
      // The hour is not invented for the other, which stays where it was written.
      expect(logs.map((log) => log.text), ['plumber came and went']);
    });
  });
}
