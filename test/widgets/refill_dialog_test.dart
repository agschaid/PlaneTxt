import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/refill_dialog.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  final todos = [
    RefillTodo(text: 'a', sourceDate: '20261010', sourceDateDisplay: 'Sat 10'),
    RefillTodo(text: 'b', sourceDate: '20261010', sourceDateDisplay: 'Sat 10'),
    RefillTodo(text: 'a', sourceDate: '20261009', sourceDateDisplay: 'Fri 9'),
  ];
  late List<String> refilled;
  late CarryOver? carried;

  Future<void> pumpDialog(WidgetTester tester, {Set<int> selected = const {}}) {
    refilled = [];
    carried = null;
    return tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RefillDialog(
          undoneTodos: todos,
          initiallySelected: selected,
          onRefill: (chosen, {required carryOver}) {
            refilled = [for (final t in chosen) '${t.sourceDate}:${t.text}'];
            carried = carryOver;
          },
        ),
      ),
    ));
  }

  testWidgets('groups the todos under their day', (tester) async {
    await pumpDialog(tester);

    expect(find.text('Sat 10'), findsOneWidget);
    expect(find.text('Fri 9'), findsOneWidget);
    expect(find.text('a'), findsNWidgets(2));
  });

  testWidgets('shows the markdown of a todo rendered', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RefillDialog(
          undoneTodos: [
            RefillTodo(
                text: '**call** the bank',
                sourceDate: '20261010',
                sourceDateDisplay: 'Sat 10'),
          ],
          onRefill: (_, {required carryOver}) {},
        ),
      ),
    ));

    expect(find.text('call the bank'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
  });

  testWidgets('a day header selects all of its todos', (tester) async {
    await pumpDialog(tester);

    await tester.tap(find.text('Sat 10'));
    await tester.pump();
    await tester.tap(find.text('Move here'));

    expect(refilled, ['20261010:a', '20261010:b']);
    // Moving is what the dialog offers first, and what it does when nothing
    // was chosen beside it.
    expect(carried, CarryOver.move);
  });

  testWidgets('opens with a day ticked and can copy instead', (tester) async {
    await pumpDialog(tester, selected: {2});

    await tester.tap(find.text('Copy'));
    await tester.pump();
    await tester.tap(find.text('Copy here'));

    expect(refilled, ['20261009:a']);
    expect(carried, CarryOver.copy);
  });

  testWidgets('copies and hides, when asked to', (tester) async {
    await pumpDialog(tester, selected: {0});

    await tester.tap(find.text('Copy and hide'));
    await tester.pump();
    // The choice says what the day does with the todos it carries.
    expect(
      find.text('They appear on the selected one, and are put aside in '
          'their day, which keeps them to read and shows them nowhere.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Copy and hide here'));

    expect(refilled, ['20261010:a']);
    expect(carried, CarryOver.copyAndHide);
  });

  testWidgets('the three choices stand on a narrow screen', (tester) async {
    // A phone: three labels have to share the width of a dialog, and an
    // overflow here is a dialog nobody can answer.
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpDialog(tester, selected: {0});

    expect(find.text('Move'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Copy and hide'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
