import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/body_markdown.dart';
import 'package:planetxt/widgets/inline_markdown.dart';

void main() {
  /// One body, on a screen of its own, with the answer to whether it is open
  /// kept by [FoldableBody] the way a day's row keeps it. Four lines is where a
  /// day starts folding; the pile folds at two, and a test that wants the
  /// difference says so.
  Future<void> pumpBody(WidgetTester tester, String data,
      {int foldFrom = 4}) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
            child: FoldableBody(data: data, indent: 22, foldFrom: foldFrom)),
      ),
    ));
    await tester.pumpAndSettle();
  }

  group('BodyMarkdown', () {
    testWidgets('a body shorter than the fold is shown whole and says nothing',
        (tester) async {
      await pumpBody(tester, 'one line\nand another');

      // All of it, in one go: nothing hidden and nothing to tap.
      expect(find.textContaining('one line'), findsOneWidget);
      expect(find.textContaining('and another'), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsNothing);
      expect(find.byIcon(Icons.expand_less), findsNothing);
    });

    testWidgets('a body of the fold\'s length opens and shuts', (tester) async {
      await pumpBody(tester, 'one\n\ntwo\n\nthree\n\nfour');

      // One line of it, and the mark that says there is more.
      expect(find.text('one'), findsOneWidget);
      expect(find.textContaining('four'), findsNothing);
      await tester.tap(find.text('one'));
      await tester.pumpAndSettle();
      expect(find.textContaining('four'), findsOneWidget);
      await tester.tap(find.textContaining('four'));
      await tester.pumpAndSettle();
      expect(find.textContaining('four'), findsNothing);
    });

    testWidgets('the fold is shut by a body that is not the one it was given',
        (tester) async {
      // A day's rows are matched with their widgets by where they stand, so a
      // line taken out of a day leaves the next one's fold standing where it was.
      await pumpBody(tester, 'one\n\ntwo\n\nthree\n\nfour');
      await tester.tap(find.text('one'));
      await tester.pumpAndSettle();
      expect(find.textContaining('four'), findsOneWidget);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
              child: FoldableBody(data: 'nine\n\nten\n\neleven\n\ntwelve')),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('twelve'), findsNothing);
      expect(find.text('nine'), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('a body is quiet while part of it is hidden, and not after',
        (tester) async {
      await pumpBody(tester, 'one\n\ntwo\n\nthree\n\nfour');
      final theme = Theme.of(tester.element(find.byType(FoldableBody)));
      Color shown() => tester
          .widget<InlineMarkdown>(find.byType(InlineMarkdown))
          .style!
          .color!;

      expect(shown(), theme.colorScheme.onSurfaceVariant);
      await tester.tap(find.text('one'));
      await tester.pumpAndSettle();
      expect(shown(), theme.colorScheme.onSurface);
    });

    testWidgets('a body of nothing but spacing is no body at all',
        (tester) async {
      await pumpBody(tester, '\n   \n\t\n');

      expect(find.byType(InlineMarkdown), findsNothing);
      expect(find.byIcon(Icons.expand_more), findsNothing);
    });
  });
}
