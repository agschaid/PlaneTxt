import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/undo_snack_bar.dart';

void main() {
  test('an offer is made for ten seconds and ends by itself', () {
    final bar =
        undoSnackBar(message: 'x', undoLabel: 'Undo', onPressed: () {});
    expect(bar.duration, undoOfferDuration);
    // Flutter's own default for a snack bar carrying an action is to stand
    // until the button is pressed, which would leave a strip of the screen
    // given to yesterday's change of mind.
    expect(bar.persist, isFalse);
  });

  testWidgets('an Undo is offered for ten seconds rather than four',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return TextButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              undoSnackBar(
                message: 'Created ideas/winter.md',
                undoLabel: 'Undo',
                onPressed: () {},
              ),
            ),
            child: const Text('show'),
          );
        }),
      ),
    ));

    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);

    // Six seconds in - past the four seconds a snack bar speaks for by default,
    // which is the length of reading the sentence and not of weighing what it
    // offers to undo.
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Undo'), findsOneWidget);

    // And it does go away: the offer is a change of mind's window, not a
    // fixture of the screen. The timeout is counted from the end of the
    // entrance, so the window is the ten seconds plus the animation.
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });
}
