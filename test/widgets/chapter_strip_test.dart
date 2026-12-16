import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/chapter_strip.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// The pattern of each chapter, read at the level a chapter stands at.
const h1 = {
  DayChapter.events: r'^#\s+.*Events?',
  DayChapter.todos: r'^#\s+.*Todos?',
  DayChapter.logs: r'^#\s+.*Logs?',
  DayChapter.notes: r'^#\s+.*Notes?',
};

const template = '# 📅 Events\n\n# ✅ Todos\n\n# 📝 Logs\n\n# 🗒️ Notes\n';

/// A day of this folder's shape, with the words of the settings that say it.
DayShape shape({
  String template = template,
  Map<DayChapter, String> patterns = h1,
}) =>
    DayShape(template: template, patterns: patterns);

Widget screen(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('ChapterStrip', () {
    testWidgets('is silent about a day that holds its chapters',
        (tester) async {
      final controller = TextEditingController(text: template.trimRight());
      await tester.pumpWidget(screen(ChapterStrip(
        shape: shape(),
        controller: controller,
        onFix: (_) => fail('nothing was missing'),
      )));

      // Four chips saying where four headers stand say nothing, and are a
      // row of chrome over every day the app opens.
      expect(find.text('Fix headers'), findsNothing);
      expect(find.text('Events · line 1'), findsNothing);
      expect(find.text('Notes · line 7'), findsNothing);
    });

    testWidgets('names the line each chapter of the text stands on',
        (tester) async {
      // Logs is gone from the day, so the chips come out and say where the
      // rest of them are.
      final controller = TextEditingController(
          text: '# 📅 Events\n- @09:00 Thing\n\n# 🗒️ Notes\na note\n');
      await tester.pumpWidget(screen(ChapterStrip(
        shape: shape(),
        controller: controller,
        onFix: (_) {},
      )));

      // The day's sections name the chapters; the number is the line a reader
      // will find the header on, in the text as it is being typed.
      expect(find.text('Events · line 1'), findsOneWidget);
      expect(find.text('Notes · line 4'), findsOneWidget);
      expect(find.text('Tasks · no header'), findsOneWidget);
      expect(find.text('Logs · no header'), findsOneWidget);
    });

    testWidgets('reads a header where the text puts it, at any depth',
        (tester) async {
      // A pattern is as lenient as its owner wrote it: this one reaches a
      // chapter at any depth, so the chip says where the readers find it,
      // which is where it is - not where the template would have preferred.
      final controller = TextEditingController(
          text: '# 📅 Events\n\n## ✅ Todos\n\n# 🗒️ Notes\n');
      await tester.pumpWidget(screen(ChapterStrip(
        shape: shape(patterns: {...h1, DayChapter.todos: 'Todos'}),
        controller: controller,
        onFix: (_) {},
      )));

      expect(find.text('Tasks · line 3'), findsOneWidget);
    });

    testWidgets('grows the chapters the text lost, and only those',
        (tester) async {
      DayRepair? grown;
      final controller =
          TextEditingController(text: '# 📅 Events\n- @09:00 Thing\n');
      await tester.pumpWidget(screen(ChapterStrip(
        shape: shape(),
        controller: controller,
        onFix: (repair) => grown = repair,
      )));

      expect(find.text('Fix headers'), findsOneWidget);
      await tester.tap(find.text('Fix headers'));

      expect(grown, isNotNull);
      expect(grown!.added, [
        DayChapter.todos,
        DayChapter.logs,
        DayChapter.notes,
      ]);
      expect(grown!.content, startsWith('# 📅 Events\n- @09:00 Thing\n'));
      // Headers only, in the template's order: nothing a template says in
      // prose has a place in a day someone lived.
      expect(
          grown!.content.split('\n').where((line) => line.trim().isNotEmpty),
          [
            '# 📅 Events',
            '- @09:00 Thing',
            '# ✅ Todos',
            '# 📝 Logs',
            '# 🗒️ Notes',
          ]);
    });

    testWidgets('keeps quiet about a chapter the template cannot say',
        (tester) async {
      // The settings say nothing of where Todos and Notes belong: this day
      // cannot be grown either, and a chip about it - with no button beside
      // it - would sit over every day the folder holds. The settings dialogs
      // are where that is said, and mended.
      final held = '# 📅 Events\n\n# 📝 Logs\n';
      final controller = TextEditingController(text: held);
      await tester.pumpWidget(screen(ChapterStrip(
        shape: shape(template: held),
        controller: controller,
        onFix: (_) => fail('nothing may be grown for Todos or Notes'),
      )));

      expect(find.text('Fix headers'), findsNothing);
      expect(find.text('Tasks · no header'), findsNothing);
      expect(find.text('Notes · no header'), findsNothing);
    });

    testWidgets('grows what it may, and says nothing of what it may not',
        (tester) async {
      // The day lost its todos, which the settings can grow, and its notes,
      // which they cannot: the one is offered, the other left to the settings.
      final controller = TextEditingController(
          text: '# 📅 Events\n\n# 📝 Logs\n');
      DayRepair? grown;
      await tester.pumpWidget(screen(ChapterStrip(
        shape: shape(patterns: {...h1, DayChapter.notes: r'^# Ideas$'}),
        controller: controller,
        onFix: (repair) => grown = repair,
      )));

      await tester.tap(find.text('Fix headers'));
      expect(grown!.added, [DayChapter.todos]);
      expect(grown!.skipped, [DayChapter.notes]);
      expect(grown!.content, contains('# ✅ Todos'));
      expect(grown!.content, isNot(contains('Notes')));
    });
  });

  group('ShapeCheckSummary', () {
    testWidgets('says nothing when the four stand where the patterns look',
        (tester) async {
      await tester.pumpWidget(screen(ShapeCheckSummary(shape: shape())));

      expect(
          find.text('These settings add up: a day that lost one of the four '
              'chapters is grown its header.'),
          findsOneWidget);
    });

    testWidgets('names the template line a chapter answers to', (tester) async {
      await tester.pumpWidget(screen(ShapeCheckSummary(
        shape: shape(template: '# Events\n\n## Todos\n'),
      )));

      expect(find.textContaining('line 3 of the template, ## Todos'),
          findsOneWidget);
      expect(
          find.textContaining('the template holds no header the pattern finds'),
          findsNWidgets(2));
    });

    testWidgets('says a header of the template is claimed by another chapter',
        (tester) async {
      await tester.pumpWidget(screen(ShapeCheckSummary(
        shape: shape(
          template: '# Events\n',
          patterns: {...h1, DayChapter.todos: r'^#\s+.*Events?'},
        ),
      )));

      expect(find.textContaining('answers to Events first'), findsOneWidget);
    });

    testWidgets('says a pattern that is no expression at all', (tester) async {
      await tester.pumpWidget(screen(ShapeCheckSummary(
        shape: shape(patterns: {...h1, DayChapter.logs: r'^#\s+(('}),
      )));

      expect(find.textContaining('no expression at all'), findsOneWidget);
    });
  });
}
