import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/quick_add_modal.dart';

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
}
