import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A button the framework wraps in a Hero of its own has to be told apart from
/// an equal button, and in this app the two are always mounted together: the
/// tabs of the one screen are kept alive so a draft of a note survives a visit
/// to the calendar. The telling therefore belongs on each button, where the
/// other cannot make it untrue, rather than in the screen that shows them - the
/// person writing a tab cannot be expected to know which tabs exist.
///
/// A page transition is the only moment the clash is heard: that is when the
/// framework looks through everything mounted for a button to fly to, the tabs
/// nobody is looking at included.

/// Stands for a button left the tag the framework gives by default - which is
/// one tag for every button left that way, and so cannot be passed as a value.
const unset = Object();

/// A tab's floating button, floating as the app floats it: by hand at the
/// corner of a [Stack], not in the Scaffold's slot.
Widget _button({Object? tag = unset}) {
  // Two ways of building the same button, because being left the default can
  // only be being left out: the default is a private tag, and `null` is not it
  // - that takes the Hero away, which was never what the app did.
  if (tag == unset) {
    return FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add));
  }
  return FloatingActionButton(
    heroTag: tag,
    onPressed: () {},
    child: const Icon(Icons.add),
  );
}

/// The app's one screen: the tabs mounted together, one shown and the rest kept
/// alive offstage, each with its button and the tag it wears.
Widget _screen(List<Object?> tags) {
  return MaterialApp(
    home: Scaffold(
      body: IndexedStack(
        index: 0,
        children: [
          for (final tag in tags)
            Stack(
              children: [
                const SizedBox(height: 400, width: 400),
                Positioned(right: 16, bottom: 16, child: _button(tag: tag)),
              ],
            ),
        ],
      ),
    ),
  );
}

/// Both buttons, including the one of the tab that is not shown: a finder that
/// skips what is offstage cannot see it, and a page transition does not skip it.
final _buttons = find.byType(FloatingActionButton, skipOffstage: false);

/// Opens a page over the screen and leaves it there, returning the frame in
/// which the framework looks through everything mounted for a button to fly to.
/// The clash is not heard before this: a screen that merely holds two buttons
/// of one tag says nothing until a page begins to move.
Future<void> openAPage(WidgetTester tester) async {
  final navigator = Navigator.of(tester.element(find.byType(IndexedStack)));
  navigator.push(
    MaterialPageRoute(builder: (_) => const Scaffold(body: SizedBox())),
  );
  await tester.pump();
  // The screen below, with both of its buttons, is kept while the new page flies.
  expect(_buttons, findsNWidgets(2));
}

void main() {
  testWidgets('two floating buttons named apart survive a page opening',
      (tester) async {
    await tester.pumpWidget(_screen(const ['backlog-add', 'notes-add']));
    expect(_buttons, findsNWidgets(2));

    await openAPage(tester);
    Navigator.pop(tester.element(find.byType(IndexedStack)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('two floating buttons wearing one tag throw on a page opening',
      (tester) async {
    // What the app did until the buttons were named: each left the framework's
    // own default, which is one tag for both. Held to it, the same screen throws
    // the moment a page begins to move, and this is the throw to stay away from.
    await tester.pumpWidget(_screen(const [unset, unset]));
    expect(_buttons, findsNWidgets(2));

    await openAPage(tester);

    final exception = tester.takeException();
    expect(exception, isNotNull);
    expect(exception.toString(), contains('multiple heroes'));
    expect(exception.toString(), contains('default FloatingActionButton tag'));
  });

  testWidgets('two floating buttons wearing the same name throw as well',
      (tester) async {
    // Not only the default: any name worn twice in the one screen is the same
    // throw, so a new tab copying the code of another has to rename the button.
    await tester.pumpWidget(_screen(const ['add', 'add']));

    await openAPage(tester);

    final exception = tester.takeException();
    expect(exception, isNotNull);
    expect(exception.toString(), contains('multiple heroes'));
    expect(exception.toString(), contains('tag: add'));
  });
}
