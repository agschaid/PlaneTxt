import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/widgets/daily_content_view.dart';
import 'package:planetxt/widgets/inline_markdown.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  late Directory tempDir;
  late DailyFileProvider provider;
  late List<({String text, bool done})> toggles;
  late List<String> hides;
  late List<String> postpones;
  late List<int> edits;
  late List<({String text, String marks})> marksAsked;
  late int editorOpenings;

  const date = '20261011';
  const logHeader = r'^#{1,2}\s+.*(Journal|Logs?)';

  /// The rules the day is read with: the logs chapter the app ships with, and
  /// notes wherever a line says nothing about itself.
  const dayRules = (
    logHeaderRegex: logHeader,
    notesHeaderRegex: null,
    notesOnlyInNotesChapter: false,
  );

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_day_view_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    Directory('${root.path}/dailies').createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    File('${root.path}/dailies/$date.md').writeAsStringSync(
        '# Todos\n- [ ] buy milk\n- [x] call mom\n\n# Logs\nran 5 km\n\n'
        '# Notes\nidea');
    provider = DailyFileProvider();
    toggles = [];
    hides = [];
    postpones = [];
    edits = [];
    marksAsked = [];
    editorOpenings = 0;
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// The day, with or without the asks its rows answer to: the two of the day
  /// (hide, postpone) and the way out to the file. A week that is only read
  /// passes none of them, and its rows press in silence.
  Future<void> pumpDay(WidgetTester tester,
      {FreeTextRules? rules, bool menu = true}) async {
    await tester.runAsync(() => provider.ensureDailyFileLoaded(date));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: DailyContentView(
            dailyFileProvider: provider,
            dateString: date,
            rules: rules ?? dayRules,
            onOpenEditor: () => editorOpenings++,
            onToggleTask: (task, done) =>
                toggles.add((text: task.text, done: done)),
            onHideTask: menu ? (task) => hides.add(task.text) : null,
            onPostponeTask: menu ? (task) => postpones.add(task.text) : null,
            onMarkTask: menu
                ? (task, marks) => marksAsked
                    .add((text: task.text, marks: TodoMark.write(marks)))
                : null,
            onEditLine: menu ? edits.add : null,
          ),
        ),
      ),
    ));
  }

  testWidgets('a tap on a todo toggles it at once', (tester) async {
    await pumpDay(tester);

    await tester.tap(find.text('buy milk'));
    await tester.pump(); // no wait for a double-tap timeout
    await tester.tap(find.text('call mom'));
    await tester.pump();

    expect(toggles, [
      (text: 'buy milk', done: true),
      (text: 'call mom', done: false),
    ]);
    expect(editorOpenings, 0);
  });

  testWidgets('a long press on a todo asks what to do with it', (tester) async {
    await pumpDay(tester);

    await tester.longPress(find.text('buy milk'));
    await tester.pumpAndSettle();

    expect(find.text('Hide'), findsOneWidget);
    expect(find.text('Postpone'), findsOneWidget);
    // Nothing to apologise for: the day still owes this one.
    expect(find.text('A todo the day is done with stays where it is.'),
        findsNothing);

    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();

    expect(hides, ['buy milk']);
    expect(postpones, isEmpty);
    expect(toggles, isEmpty);
  });

  testWidgets('a right click on a todo asks what a long press asks',
      (tester) async {
    await pumpDay(tester);

    // The menu of the marks and of hide, not the way out to the file: this is
    // the row's own ask, and a machine with a mouse has no long press to find.
    // A tap, which the row also answers to, would have toggled it instead.
    await tester.tap(find.text('buy milk'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();

    expect(find.text('Hide'), findsOneWidget);
    expect(find.text('Postpone'), findsOneWidget);

    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();

    expect(hides, ['buy milk']);
    expect(toggles, isEmpty);
  });

  testWidgets('a checked todo is offered nothing, and is told why',
      (tester) async {
    await pumpDay(tester);

    await tester.longPress(find.text('call mom'));
    await tester.pumpAndSettle();

    // The menu comes, so the press is not mistaken for a row that was missed
    // - and says what it will not do.
    expect(find.text('Hide'), findsOneWidget);
    expect(find.text('Postpone'), findsOneWidget);
    expect(find.text('A todo the day is done with stays where it is.'),
        findsOneWidget);

    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();

    // Greyed, so the press asks for nothing and the menu stays where it was.
    expect(hides, isEmpty);
    expect(postpones, isEmpty);
    expect(toggles, isEmpty);
    expect(find.text('Postpone'), findsOneWidget);
  });

  testWidgets('a todo of a day that is only read is pressed in silence',
      (tester) async {
    await pumpDay(tester, menu: false);

    await tester.longPress(find.text('buy milk'));
    await tester.pumpAndSettle();

    expect(find.text('Hide'), findsNothing);
    expect(find.text('Postpone'), findsNothing);
  });

  testWidgets('a todo being saved shows its new state and a spinner',
      (tester) async {
    await tester.runAsync(() => provider.ensureDailyFileLoaded(date));
    final line = provider.getTasks(date).first.line;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DailyContentView(
          dailyFileProvider: provider,
          dateString: date,
          rules: dayRules,
          pendingTasks: {line: true},
        ),
      ),
    ));

    final icons = tester
        .widgetList<Icon>(find.byType(Icon))
        .map((i) => i.icon)
        .where((i) => i == Icons.check_box || i == Icons.check_box_outline_blank);
    expect(icons, [Icons.check_box, Icons.check_box]); // buy milk, call mom
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a double tap outside the todos opens the editor',
      (tester) async {
    await pumpDay(tester);

    await tester.tap(find.text('idea'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('idea'));
    await tester.pumpAndSettle();

    expect(editorOpenings, 1);
    expect(toggles, isEmpty);
  });

  testWidgets('shows the logs apart from the notes', (tester) async {
    await pumpDay(tester);

    expect(find.text('Logs'), findsOneWidget);
    expect(find.text('ran 5 km'), findsOneWidget);
    expect(find.text('idea'), findsOneWidget);
  });

  testWidgets('keeps an unmarked line out of the notes, once the day is '
      'asked to', (tester) async {
    File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync('# Todos\n'
        '- [ ] buy milk\nprose of the todos chapter\n\n'
        '# Logs\nran 5 km\n\n# Notes\nidea\n### Ideas\na sub-chapter note\n\n'
        '- & a note says what it is\n');
    await pumpDay(tester, rules: (
      logHeaderRegex: logHeader,
      notesHeaderRegex: r'^#{1,2}\s+.*Notes?',
      notesOnlyInNotesChapter: true,
    ));

    // The Notes section holds the chapter and its sub-chapters, and the note
    // that says what it is; the prose of the todos chapter is shown nowhere.
    expect(find.text('idea'), findsOneWidget);
    expect(find.text('a sub-chapter note'), findsOneWidget);
    expect(find.text('a note says what it is'), findsOneWidget);
    expect(find.text('prose of the todos chapter'), findsNothing);
    // The logs are the logs, chapter or none.
    expect(find.text('ran 5 km'), findsOneWidget);
  });

  testWidgets('shows a line put aside behind a > nowhere, and a quotation '
      'where it stands', (tester) async {
    File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync('# Todos\n'
        '- [ ] buy milk\n'
        '> - [ ] hidden milk\n'
        '    the todo that was hidden\n'
        '    - & a note of the hidden one\n'
        '- @09:00 an event of the day\n'
        '    > - @10:00 within its body\n'
        '\n# Logs\n> - ! a hidden log\n- ! a log of the day\n\n'
        '# Notes\n> Churchill said it\n');
    await pumpDay(tester);

    // The day's own lines, and the quotation: prose behind a mark is quoted,
    // which the day shows as the prose of the chapter it stands in.
    expect(find.text('buy milk'), findsOneWidget);
    expect(find.text('an event of the day'), findsOneWidget);
    expect(find.text('a log of the day'), findsOneWidget);
    expect(find.textContaining('Churchill said it'), findsOneWidget);
    // What was put aside is nowhere: the line, and the prose it held, which
    // goes with it.
    expect(find.text('hidden milk'), findsNothing);
    expect(find.text('a hidden log'), findsNothing);
    expect(find.text('the todo that was hidden'), findsNothing);
    expect(find.textContaining('within its body'), findsNothing);
    // One mark spends itself on its own line: the note written under the
    // hidden todo is the day's and shows, though its todo does not.
    expect(find.text('a note of the hidden one'), findsOneWidget);
    // The one todo left is the day's, and toggles.
    await tester.tap(find.text('buy milk'));
    await tester.pump();
    expect(toggles, [(text: 'buy milk', done: true)]);
  });

  testWidgets('renders the markdown of an event and of its description',
      (tester) async {
    File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync(
        '# Events\n- @09:00 **Standup** with [the team](https://example.org)\n'
        '  read the *agenda* first\n');
    await pumpDay(tester);

    final markdown = find.byType(InlineMarkdown);
    expect(markdown, findsNWidgets(2)); // title, description

    TextSpan spanOf(int index) => tester
        .widget<Text>(find.descendant(
            of: markdown.at(index), matching: find.byType(Text)))
        .textSpan! as TextSpan;

    final title = spanOf(0);
    // The syntax is gone from the text; the words are all still there.
    expect(title.toPlainText(), 'Standup with the team');
    expect(_styleOf(title, 'Standup')?.fontWeight, FontWeight.bold);
    expect(_styleOf(title, 'the team')?.decoration, TextDecoration.underline);

    final description = spanOf(1);
    expect(description.toPlainText(), 'read the agenda first');
    expect(_styleOf(description, 'agenda')?.fontStyle, FontStyle.italic);
  });

  testWidgets('renders the markdown of a todo, links struck through once done',
      (tester) async {
    File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync(
        '# Todos\n- [ ] **buy** milk\n- [x] read [the doc](https://example.org)\n');
    await pumpDay(tester);

    final open = _spanOf(tester, 'buy milk');
    expect(_styleOf(open, 'buy')?.fontWeight, FontWeight.bold);

    final done = _spanOf(tester, 'read the doc');
    final link = _styleOf(done, 'the doc')!.decoration!;
    expect(link.contains(TextDecoration.underline), isTrue);
    expect(link.contains(TextDecoration.lineThrough), isTrue);

    // The row still toggles: markdown does not swallow the tap.
    await tester.tap(find.text('buy milk'));
    await tester.pump();
    expect(toggles, [(text: '**buy** milk', done: true)]);
  });

  testWidgets('renders the markdown of the logs and the notes', (tester) async {
    File('${tempDir.path}/Org/dailies/$date.md')
        .writeAsStringSync('# Logs\n- ran *5 km*\n\n# Notes\nsee `todo.md`\n');
    await pumpDay(tester);

    expect(_styleOf(_spanOf(tester, 'ran 5 km'), '5 km')?.fontStyle,
        FontStyle.italic);
    expect(_styleOf(_spanOf(tester, 'see todo.md'), 'todo.md')?.fontFamily,
        'monospace');
  });

  testWidgets('shows an event with no time by an icon, where its time would',
      (tester) async {
    File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync(
        '# Events\n- @09:00 standup\n- @ birthday\n');
    await pumpDay(tester);

    // The event with no time stands above the timed one, and shows no hour.
    expect(find.text('birthday'), findsOneWidget);
    expect(find.byIcon(AppConstants.allDayEventMark), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
  });

  testWidgets('lays each line out in the direction of its first letter (#7)',
      (tester) async {
    File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync(
        '# Events\n- @09:00 جلسه با Ali\n\n'
        '# Todos\n- [ ] خرید **شیر**\n- [ ] buy milk\n\n'
        '# Notes\nتست نگارش واژگان English در بین جملات فارسی\nidea\n');
    await pumpDay(tester);

    expect(_directionAt(tester, 'جلسه با Ali'), TextDirection.rtl);
    expect(_directionAt(tester, 'خرید شیر'), TextDirection.rtl);
    expect(_directionAt(tester, 'تست نگارش واژگان English در بین جملات فارسی'),
        TextDirection.rtl);
    expect(_directionAt(tester, 'buy milk'), TextDirection.ltr);
    expect(_directionAt(tester, 'idea'), TextDirection.ltr);

    // The checkbox of a Persian todo is on its right, that of an English
    // one on its left.
    Offset checkbox(String text) => tester.getCenter(find.descendant(
        of: find.ancestor(of: find.text(text), matching: find.byType(Row)).first,
        matching: find.byIcon(Icons.check_box_outline_blank)));
    expect(checkbox('خرید شیر').dx,
        greaterThan(tester.getCenter(find.text('خرید شیر')).dx));
    expect(checkbox('buy milk').dx,
        lessThan(tester.getCenter(find.text('buy milk')).dx));
  });

  group('a long description folds, a short one does not', () {
    testWidgets('a day waits for a paragraph before it hides anything',
        (tester) async {
      File('${tempDir.path}/Org/dailies/$date.md')
          .writeAsStringSync('# Events\n'
              '- @09:00 Standup\n'
              '  the room is booked for nine\n'
              '  bring the printouts from yesterday\n'
              '  it is in the corner behind the printer\n'
              '  and someone has to lock up afterwards\n'
              '- @11:00 Review\n'
              '  one line of description\n');
      await pumpDay(tester);

      // The short description is exactly what it always was: all of it, and
      // nothing to tap. A day of lines like this one is a day read top to bottom.
      expect(find.text('one line of description'), findsOneWidget);
      // The paragraph shows its first line and keeps the rest, so the hour below
      // it is on the screen instead of a screenful further down.
      expect(find.text('the room is booked for nine'), findsOneWidget);
      expect(find.textContaining('lock up afterwards'), findsNothing);
      // One mark for the whole day, and it belongs to the paragraph.
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('the whole of it opens, and the row under it is undisturbed',
        (tester) async {
      File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync('# Todos\n'
          '- [ ] Call the plumber\n'
          '  the number is in the drawer\n'
          '  she takes cash only\n'
          '  she answers after nine\n'
          '  the invoice goes to the office\n');
      await pumpDay(tester);

      // A day's todo row answers to its checkbox: the body's own tap is deeper in
      // the tree and does not reach the row, or reading a description would tick
      // the thing it describes.
      await tester.tap(find.text('the number is in the drawer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('the invoice goes to the office'),
          findsOneWidget);
      expect(toggles, isEmpty);

      await tester.tap(find.textContaining('the invoice goes to the office'));
      await tester.pumpAndSettle();
      expect(
          find.textContaining('the invoice goes to the office'), findsNothing);
      expect(toggles, isEmpty);

      // And the row itself is a row still.
      await tester.tap(find.text('Call the plumber'));
      await tester.pump();
      expect(toggles, [(text: 'Call the plumber', done: true)]);
    });
  });
  group('a row asks for the file, at the line it stands on', () {
    testWidgets('a todo is asked for beside the two of the day',
        (tester) async {
      await pumpDay(tester);

      await tester.longPress(find.text('buy milk'));
      await tester.pumpAndSettle();
      expect(find.text('Edit in the file'), findsOneWidget);

      await tester.tap(find.text('Edit in the file'));
      await tester.pumpAndSettle();

      // `- [ ] buy milk` is the file's second line, counting from zero - the
      // line the program is pointed at, and nothing else was asked of the row.
      expect(edits, [1]);
      expect(hides, isEmpty);
      expect(postpones, isEmpty);
      expect(toggles, isEmpty);
    });

    testWidgets('a todo the day is done with is asked for too',
        (tester) async {
      await pumpDay(tester);

      await tester.longPress(find.text('call mom'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit in the file'));
      await tester.pumpAndSettle();

      // Greyed are the two verbs of the day; reading a line where it is
      // written asks nothing of the day, so the way to it stays open.
      expect(edits, [2]);
    });

    testWidgets('an event, a log and a note each ask for their own line',
        (tester) async {
      File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync(
          '# Events\n- @09:00 standup\n\n# Todos\n- [ ] buy milk\n\n'
          '# Logs\nran 5 km\n\n# Notes\nidea\n');
      await pumpDay(tester);

      for (final (text, at) in [
        ('standup', 1),
        ('ran 5 km', 7),
        ('idea', 10),
      ]) {
        await tester.longPress(find.text(text));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit in the file'));
        await tester.pumpAndSettle();
        expect(edits.last, at, reason: text);
      }
      expect(edits, [1, 7, 10]);
    });

    testWidgets('a right click asks what a long press asks', (tester) async {
      await pumpDay(tester);

      // A machine with a mouse has no long press to find.
      await tester.tap(find.text('ran 5 km'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text('Edit in the file'), findsOneWidget);

      await tester.tap(find.text('Edit in the file'));
      await tester.pumpAndSettle();
      expect(edits, [5]);
    });

    testWidgets('a day with nobody to open its file is pressed in silence',
        (tester) async {
      await pumpDay(tester, menu: false);

      await tester.longPress(find.text('ran 5 km'));
      await tester.pumpAndSettle();
      expect(find.text('Edit in the file'), findsNothing);
    });
  });

  group('what a todo says about itself', () {
    /// A day whose five todos say five different things: an ordinary one, an
    /// important one, one that waits, one being worked on, and one the day is
    /// done with that still carries the sign it was worked on under.
    Future<void> pumpMarkedDay(WidgetTester tester) async {
      File('${tempDir.path}/Org/dailies/$date.md').writeAsStringSync(
          '# Todos\n- [ ] Buy milk\n- [ ] ! Call the plumber\n'
          '- [ ] ? Wait for Ana\n- [ ] _ Fix the gate\n'
          '- [x] _ Water the plants\n\n# Logs\nran 5 km\n');
      await pumpDay(tester);
    }

    /// The rows of the day, in the order the screen lays them out.
    List<String?> shownAs(WidgetTester tester) => tester
        .widgetList<InlineMarkdown>(find.byType(InlineMarkdown))
        .map((row) => row.data)
        .toList();

    testWidgets('the one in hand leads, what waits and what is done follow',
        (tester) async {
      await pumpMarkedDay(tester);

      expect(
          shownAs(tester),
          containsAllInOrder([
            'Fix the gate', // in hand: the row a day is read from
            'Buy milk',
            'Call the plumber',
            'Wait for Ana', // waiting: put aside for the looking
            'Water the plants', // and what the day is done with, below it all
          ]));
    });

    testWidgets('the order is the screen\'s and never the file\'s',
        (tester) async {
      final file = File('${tempDir.path}/Org/dailies/$date.md');
      final asWritten = '''# Todos
- [ ] Buy milk
- [ ] ! Call the plumber
- [ ] ? Wait for Ana
- [ ] _ Fix the gate
- [x] _ Water the plants

# Logs
ran 5 km
''';
      file.writeAsStringSync(asWritten);
      await pumpMarkedDay(tester);

      // A mark moves a row on the screen and not a line in the day, so the day
      // still reads as it was written and there is no reordering to take back.
      expect(shownAs(tester).first, 'Fix the gate');
      expect(file.readAsStringSync(), asWritten);
    });

    testWidgets('the red of a box is the todo\'s own, not its being owed',
        (tester) async {
      await pumpMarkedDay(tester);
      final scheme =
          Theme.of(tester.element(find.byType(TasksSection))).colorScheme;

      // Undone boxes, in the order they are shown.
      expect(
        tester
            .widgetList<Icon>(find.byIcon(Icons.check_box_outline_blank))
            .map((box) => box.color)
            .toList(),
        [
          scheme.secondary, // Fix the gate
          scheme.secondary, // Buy milk
          scheme.error, // Call the plumber: the one that asked to be read first
          scheme.secondary, // Wait for Ana
        ],
      );
      // A todo the day is done with is green whatever it carried, and so is an
      // ordinary undone one: the colour that used to say `undone` is spent on
      // importance now, and nothing else was meant to change.
      expect(tester.widget<Icon>(find.byIcon(Icons.check_box)).color,
          scheme.secondary);
    });

    testWidgets('the one in hand is bold, the one that waits is dimmed',
        (tester) async {
      await pumpMarkedDay(tester);
      final scheme =
          Theme.of(tester.element(find.byType(TasksSection))).colorScheme;

      expect(_styleOf(_spanOf(tester, 'Fix the gate'), 'Fix the gate')?.fontWeight,
          FontWeight.bold);
      expect(_styleOf(_spanOf(tester, 'Buy milk'), 'Buy milk')?.fontWeight,
          isNot(FontWeight.bold));
      expect(_styleOf(_spanOf(tester, 'Wait for Ana'), 'Wait for Ana')?.color,
          scheme.onSurfaceVariant);
    });

    testWidgets('what a todo was says nothing once the day is done with it',
        (tester) async {
      await pumpMarkedDay(tester);

      // `- [x] _ Water the plants`: struck through, unbolded, and no red box.
      final style =
          _styleOf(_spanOf(tester, 'Water the plants'), 'Water the plants')!;
      expect(style.decoration, TextDecoration.lineThrough);
      expect(style.fontWeight, isNot(FontWeight.bold));
    });

    testWidgets('a long press asks what a todo is', (tester) async {
      await pumpMarkedDay(tester);

      await tester.longPress(find.text('Buy milk'));
      await tester.pumpAndSettle();
      expect(find.text('Important'), findsOneWidget);
      expect(find.text('Working on it'), findsOneWidget);
      expect(find.text('Waiting for something'), findsOneWidget);

      await tester.tap(find.text('Important'));
      await tester.pumpAndSettle();

      expect(marksAsked, [(text: 'Buy milk', marks: '!')]);
    });

    testWidgets('the sign a todo carries is shown as one', (tester) async {
      await pumpMarkedDay(tester);

      await tester.longPress(find.text('Call the plumber'));
      await tester.pumpAndSettle();

      // A menu of three things to add would read as three things missing.
      expect(
        find.descendant(
            of: find.widgetWithText(ListTile, 'Important'),
            matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
      expect(
        find.descendant(
            of: find.widgetWithText(ListTile, 'Working on it'),
            matching: find.byIcon(Icons.check)),
        findsNothing,
      );
    });

    testWidgets('the two states are one question with two answers',
        (tester) async {
      await pumpMarkedDay(tester);

      // `- [ ] ? Wait for Ana` asked to be worked on: waiting is what stops, so
      // the ask is a state taken off as much as one put on.
      await tester.longPress(find.text('Wait for Ana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Working on it'));
      await tester.pumpAndSettle();
      expect(marksAsked, [(text: 'Wait for Ana', marks: '_')]);

      // And the state a row already carries is put down by the same entry.
      await tester.longPress(find.text('Fix the gate'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Working on it'));
      await tester.pumpAndSettle();
      expect(marksAsked.last, (text: 'Fix the gate', marks: ''));
    });

    testWidgets('importance is said alongside a state, not instead of one',
        (tester) async {
      await pumpMarkedDay(tester);

      await tester.longPress(find.text('Fix the gate'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Important'));
      await tester.pumpAndSettle();

      // The row was in hand and stays in hand: `!_`, in the one order the app
      // writes the group in.
      expect(marksAsked, [(text: 'Fix the gate', marks: '!_')]);
    });

    testWidgets('what the day is done with is not asked what it is',
        (tester) async {
      await pumpMarkedDay(tester);

      await tester.longPress(find.text('Water the plants'));
      await tester.pumpAndSettle();
      expect(find.text('Important'), findsOneWidget);

      await tester.tap(find.text('Important'));
      await tester.pumpAndSettle();

      // Greyed with the two verbs of the day: a settled todo keeps the marks it
      // was finished under, and unticking it brings them back.
      expect(marksAsked, isEmpty);
      expect(find.text('A todo the day is done with stays where it is.'),
          findsOneWidget);
    });
  });
}

/// The direction [text] is laid out in.
TextDirection _directionAt(WidgetTester tester, String text) =>
    Directionality.of(tester.element(find.text(text)));

/// The rich text of the markdown that reads [plainText] once rendered.
TextSpan _spanOf(WidgetTester tester, String plainText) => tester
    .widget<Text>(find.descendant(
        of: find.byType(InlineMarkdown), matching: find.text(plainText)))
    .textSpan! as TextSpan;

/// Style the span holding exactly [text] is drawn with, if there is one.
TextStyle? _styleOf(InlineSpan span, String text) {
  TextStyle? found;
  span.visitChildren((child) {
    if (child is TextSpan && child.text == text) {
      found = child.style;
      return false;
    }
    return true;
  });
  return found;
}
