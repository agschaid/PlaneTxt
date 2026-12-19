import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/backlog_view.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/widgets/backlog_editor.dart';
import 'package:planetxt/widgets/inline_markdown.dart';
import 'package:planetxt/widgets/markdown_editor.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File file;
  late BacklogProvider provider;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_backlog_view_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    Directory('${root.path}/dailies').createSync();
    StorageService().useStoreForTesting(
        IoFileStore(root), Directory('${tempDir.path}/private')..createSync());
    file = File('${root.path}/dailies/backlog.md');
    provider = BacklogProvider();
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// The screen over a file the provider has already read. The read is real
  /// file work, so it is done before the pump, as the other tab tests do: a
  /// tab that has read the file says what is in it on its first frame.
  Future<void> pumpBacklog(WidgetTester tester) async {
    await tester.runAsync(() => provider.refresh());
    // The settings underneath the tab, as in the app: among them, which
    // program opens the file when the pile's door is opened.
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<BacklogProvider>.value(value: provider),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const MaterialApp(home: Scaffold(body: BacklogView())),
    ));
    await tester.pumpAndSettle();
  }

  /// The same tab with the day's own providers underneath it, which giving a
  /// todo a day needs: the day is written through them and from the template
  /// they name.
  Future<void> pumpBacklogWithDays(WidgetTester tester) async {
    // The day's provider reads the device's memory for the words the folder
    // does not say, so it wants a memory to read: the template a day that does
    // not exist yet is written from comes from there.
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    await tester.runAsync(() => provider.refresh());
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<BacklogProvider>.value(value: provider),
        ChangeNotifierProvider<DailyFileProvider>(
            create: (_) => DailyFileProvider()),
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
      ],
      child: const MaterialApp(home: Scaffold(body: BacklogView())),
    ));
    await tester.pumpAndSettle();
  }

  /// The day the picker opens on: today, which is why the test can answer the
  /// picker with its OK button and know which file should have been written.
  String todayKey() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
  }

  File daily(String key) => File('${tempDir.path}/Org/dailies/$key.md');

  void writePile(String content) => file.writeAsStringSync(content);

  /// Until the pile has no work in hand, and then the frames that show what it
  /// did. Meant to be called from inside [WidgetTester.runAsync].
  ///
  /// The pile has to be found idle more than once, because a tap whose handler
  /// has not been reached yet leaves it idle too: one look at an idle pile is a
  /// poll that returns before the write began, which is how these tests lose on
  /// a machine running every other test file beside them.
  Future<void> pileSettled(WidgetTester tester) async {
    var idle = 0;
    for (var i = 0; i < 500 && idle < 5; i++) {
      idle = provider.isBusy ? 0 : idle + 1;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await tester.pumpAndSettle();
  }

  /// Tap something whose action reads or writes the file, and wait for that
  /// real work to land: `pumpAndSettle` stops as soon as no frame is pending,
  /// and a file that has not answered yet is not a frame. The pile says when it
  /// is done, which beats any pause one could pick - under a full suite real
  /// file work takes longer than it does alone.
  Future<void> tapAndWait(WidgetTester tester, Finder target) =>
      tester.runAsync(() async {
        await tester.tap(target);
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await pileSettled(tester);
      });


  testWidgets('says what the pile holds, and what it is not', (tester) async {
    writePile('book the train\n'
        'find a biography\n'
        '- [ ] already a todo\n'
        '>> - [ ] written with a hiding nobody asked for\n'
        '# a chapter\n');
    await pumpBacklog(tester);

    expect(find.text('Backlog'), findsOneWidget);
    expect(find.text('3 ideas to process'), findsOneWidget);
    expect(find.text('book the train'), findsOneWidget);
    expect(find.text('find a biography'), findsOneWidget);
    // A todo is actionable with no day: counted nowhere, listed all the same,
    // because that is where a promoted idea lands.
    expect(find.text('Todos with no day · 1'), findsOneWidget);
    expect(find.text('- [ ] already a todo'), findsOneWidget);
    // Nothing hides in this pile: a line written to be hidden is an idea like
    // any other, on the screen and in the count - hence three, not two.
    expect(find.text('>> - [ ] written with a hiding nobody asked for'),
        findsOneWidget);
    // A header is structure, and structure is not a line to deal with.
    expect(find.text('# a chapter'), findsNothing);
  });

  testWidgets("an idea's menu makes it a todo, and the count falls",
      (tester) async {
    writePile('book the train\n');
    await pumpBacklog(tester);
    expect(find.text('1 idea to process'), findsOneWidget);

    // The whole row opens the menu, so a line does not have to be aimed at.
    await tapAndWait(tester, find.text('book the train'));
    await tapAndWait(tester, find.text('Make it a todo'));

    expect(find.text('No idea to process'), findsOneWidget);
    expect(find.text('Todos with no day · 1'), findsOneWidget);
    expect(find.text('- [ ] book the train'), findsOneWidget);
    expect(file.readAsStringSync(), '- [ ] book the train\n');
  });

  testWidgets('a line another program marked says why it stays an idea',
      (tester) async {
    writePile('- & found a biography\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.text('- & found a biography'));
    // The entry is there to be read rather than pressed: two marks on one line
    // mean nothing, and the `&` belongs to whoever wrote it. Asked and
    // answered, which is more than a menu that quietly lacks the entry says.
    expect(
        find.text('Another program marked this line: a note, a log or an event'),
        findsOneWidget);

    // Closed by the space beside it, and nothing was written.
    await tester.runAsync(() async {
      await tester.tapAt(const Offset(6, 6));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await pileSettled(tester);
    });
    expect(file.readAsStringSync(), '- & found a biography\n');
    expect(find.text('1 idea to process'), findsOneWidget);
  });

  testWidgets('a line taken out is gone from the file, and offered back',
      (tester) async {
    writePile('gone\nstill here\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.text('gone'));
    await tapAndWait(tester, find.text('Take it out'));

    // Asked with no question first: the undo is the whole safety net.
    expect(find.text('gone'), findsNothing);
    expect(file.readAsStringSync(), 'still here\n');
    expect(find.text('Out of the file: gone'), findsOneWidget);

    await tapAndWait(tester, find.text('Undo'));
    expect(file.readAsStringSync(), 'gone\nstill here\n');
    expect(find.text('2 ideas to process'), findsOneWidget);
  });

  testWidgets('a quick idea joins the pile and the count at once',
      (tester) async {
    writePile('what was there\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.byType(FloatingActionButton));
    await tester.enterText(find.byType(TextField), 'a thought with no day');
    await tapAndWait(tester, find.text('Save'));

    expect(
        file.readAsStringSync(), 'what was there\na thought with no day\n',
        reason: 'a shell appending to the pile with >> must not glue its '
            'line onto the app\'s');
    expect(find.text('2 ideas to process'), findsOneWidget);
    expect(find.text('a thought with no day'), findsOneWidget);
  });

  testWidgets('an empty pile is said as an empty pile', (tester) async {
    await pumpBacklog(tester);

    expect(find.text('Nothing to process'), findsOneWidget);
    expect(find.text('No idea to process'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('the file is one tap away, on the file as it stands',
      (tester) async {
    writePile('book the train\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.byIcon(Icons.edit_note));

    // The file as the tab last read it, in the editor's field: what is typed
    // there is written to the same file, which the editor's own tests and the
    // provider's cover; what is worth checking here is that the door opens on
    // the right file rather than on an empty one.
    expect(find.byType(MarkdownEditor), findsOneWidget);
    expect(
      (find.byType(TextField).evaluate().single.widget as TextField)
          .controller
          ?.text,
      'book the train\n',
    );
  });

  testWidgets('a todo gets its menu, and a ticked one gets its reason',
      (tester) async {
    writePile('- [ ] call the plumber\n- [x] booked the train\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.text('- [ ] call the plumber'));
    expect(find.text('Give it a day'), findsOneWidget);
    expect(find.text('Which day should take it?'), findsNothing);
    await tester.runAsync(() async {
      await tester.tapAt(const Offset(6, 6));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await pileSettled(tester);
    });

    // A ticked todo has nothing left to give a day: the entry is there to be
    // read, greyed, rather than missing from a menu that was opened.
    await tapAndWait(tester, find.text('- [x] booked the train'));
    expect(find.text('It is already ticked off'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tapAt(const Offset(6, 6));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await pileSettled(tester);
    });
    expect(find.text('Give it a day'), findsNothing);
  });

  testWidgets('giving a todo a day writes the day and leaves no trace',
      (tester) async {
    writePile('a thought\n- [ ] call the plumber\n    the number is in the drawer\n');
    await pumpBacklogWithDays(tester);
    expect(find.text('Todos with no day · 1'), findsOneWidget);

    await tapAndWait(tester, find.text('- [ ] call the plumber'));
    await tapAndWait(tester, find.text('Give it a day'));
    // The day's own picker, opened on today - a todo chosen out of the pile can
    // be done this same day, which a postponed one cannot.
    expect(find.text('Which day should take it?'), findsOneWidget);
    await tapAndWait(tester, find.text('OK'));
    // The day is written before the pile, so the day's file is the thing to
    // wait for; the pile's own write follows in the same breath.
    await tester.runAsync(() async {
      for (var i = 0; i < 200 && !daily(todayKey()).existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await pileSettled(tester);
    });

    // The todo and its body, in the day.
    final written = daily(todayKey()).readAsStringSync();
    expect(written, contains('- [ ] call the plumber'));
    expect(written, contains('the number is in the drawer'));
    // Nothing left in the pile to say where it went: a line kept here would
    // read as unprocessed and nag for the todo it reports.
    expect(file.readAsStringSync(), 'a thought\n');
    expect(find.text('1 idea to process'), findsOneWidget);
    expect(find.textContaining('Sent to'), findsOneWidget);
  });
  group('following a line into the file', () {
    testWidgets('a row is followed to the file, which opens on its line',
        (tester) async {
      writePile('first thought\n- [ ] book the tickets\nthird thought\n');
      await pumpBacklog(tester);

      await tapAndWait(tester, find.text('- [ ] book the tickets'));
      await tapAndWait(tester, find.text('Find it in the file'));

      // The file, and not the row: the thought that needs more than a mark is
      // untangled from what the pile holds around it, so the whole of it comes.
      final text = tester.widget<TextField>(find.byType(TextField)).controller!;
      expect(text.text, 'first thought\n- [ ] book the tickets\nthird thought\n');

      // And opened where the row stood, rather than at its top: which is the
      // looking-for the jump was meant to spare.
      expect(text.selection.baseOffset, 'first thought\n'.length);
      expect(find.byType(BacklogEditor), findsOneWidget);
    });

    testWidgets('the line is looked for in the file as it is now, not as the row saw it',
        (tester) async {
      writePile('first thought\nthe line I am looking at\n');
      await pumpBacklog(tester);

      // A line piped in from elsewhere while the tab was open, above the one on
      // screen: the index the row was built from now names a different line.
      await tester.runAsync(() async {
        final before = file.readAsStringSync();
        file.writeAsStringSync('piped in while you were reading\n$before');
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await pileSettled(tester);
      });

      await tapAndWait(tester, find.text('the line I am looking at'));
      await tapAndWait(tester, find.text('Find it in the file'));

      final text = tester.widget<TextField>(find.byType(TextField)).controller!;
      expect(
          text.selection.baseOffset,
          'piped in while you were reading\nfirst thought\n'.length);
    });

    testWidgets('the door leads back to the pile, which still knows its lines',
        (tester) async {
      // What the jump costs is not a lost pile: the file was opened as a way of
      // reading one line of it, and coming back finds the tab where the person
      // left it, with the same lines to deal with.
      writePile('keep me\nand me\n');
      await pumpBacklog(tester);

      await tapAndWait(tester, find.text('keep me'));
      await tapAndWait(tester, find.text('Find it in the file'));
      expect(find.byType(BacklogEditor), findsOneWidget);

      await tester.runAsync(() async {
        await tester.pageBack();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await pileSettled(tester);
      });

      expect(find.byType(BacklogEditor), findsNothing);
      expect(find.text('keep me'), findsOneWidget);
      expect(find.text('2 ideas to process'), findsOneWidget);
      expect(file.readAsStringSync(), 'keep me\nand me\n');
    });
  });

  group('what is written under a todo', () {
    /// A todo with a body of two spoken lines, the shape the pile is full of:
    /// the line that says what to do, and the lines that say how.
    final piled = '- [ ] Call the plumber\n'
        '    the number is in the drawer\n'
        '    she takes cash only\n';

    testWidgets('the first line is said, the rest kept folded', (tester) async {
      writePile(piled);
      await pumpBacklog(tester);

      expect(find.text('- [ ] Call the plumber'), findsOneWidget);
      // What waits under the todo is on the screen - a body that was simply
      // invisible was the thing wrong with this list - but only its first line,
      // so a pile of forty todos is still a list one can run the eye down.
      expect(find.text('the number is in the drawer'), findsOneWidget);
      expect(find.textContaining('she takes cash only'), findsNothing);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('the rest opens, and reads as the day reads it',
        (tester) async {
      writePile(piled);
      await pumpBacklog(tester);

      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();

      // Rendered, with the indentation the block shares taken off it: read as
      // the file holds them these lines would be a code block, and a body that
      // came back in monospace would be a body saying the wrong thing. The text
      // itself is a tap away, in the file.
      expect(find.textContaining('she takes cash only'), findsOneWidget);
      expect(find.byIcon(Icons.expand_less), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsNothing);

      await tester.tap(find.byIcon(Icons.expand_less));
      await tester.pumpAndSettle();
      expect(find.textContaining('she takes cash only'), findsNothing);
      expect(find.text('the number is in the drawer'), findsOneWidget);
    });

    testWidgets('the whole of a body opens and shuts it, and the row is not',
        (tester) async {
      // The row answers to its menu as ever and the body answers to itself: a row
      // that did both on one tap would be a row one had to aim at.
      writePile(piled);
      await pumpBacklog(tester);

      await tester.tap(find.text('- [ ] Call the plumber'));
      await tester.pumpAndSettle();
      expect(find.text('Give it a day'), findsOneWidget);
      expect(find.textContaining('she takes cash only'), findsNothing);

      // Away from the menu by way of its barrier, so nothing is chosen.
      await tester.tapAt(const Offset(6, 6));
      await tester.pumpAndSettle();

      await tester.tap(find.text('the number is in the drawer'));
      await tester.pumpAndSettle();
      expect(find.text('Give it a day'), findsNothing);
      expect(find.textContaining('she takes cash only'), findsOneWidget);

      // And opened lines fold as readily as the line that was shown first: a
      // sixteen point chevron is not a thing to be asked to hit twice in a row.
      await tester.tap(find.textContaining('she takes cash only'));
      await tester.pumpAndSettle();
      expect(find.textContaining('she takes cash only'), findsNothing);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('a link in a body is followed, not tapped through',
        (tester) async {
      // The one part of a body that answers to itself. A body tapped for its
      // link opening and folding at once would be a body one could not read.
      writePile('- [ ] Read the manual\n'
          '    [the docs](https://example.com)\n'
          '    and the appendix\n');
      await pumpBacklog(tester);

      expect(find.text('the docs'), findsOneWidget);
      await tester.tap(find.text('the docs'));
      await tester.pumpAndSettle();

      // The body is as it was: the same tap on the same line, with no link on
      // it, is the test above that opens it. Nothing else about the row changed,
      // so it was the link's own tap that was taken.
      expect(find.byIcon(Icons.expand_less), findsNothing);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
      expect(find.text('and the appendix'), findsNothing);
    });

    testWidgets('a body is in full colour once it is open and quiet till then',
        (tester) async {
      writePile(piled);
      await pumpBacklog(tester);
      final theme = Theme.of(tester.element(find.byType(BacklogView)));
      Color shown() => tester
          .widget<InlineMarkdown>(find.byType(InlineMarkdown))
          .style!
          .color!;

      // Faded while something of it is hidden, and legible once a person has
      // asked to read the whole of it.
      expect(shown(), theme.colorScheme.onSurfaceVariant);
      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();
      expect(shown(), theme.colorScheme.onSurface);
    });

    testWidgets('a ticked todo is struck through, here as in the day',
        (tester) async {
      writePile('- [x] Booked the train\n    confirmation in the mail\n');
      await pumpBacklog(tester);

      final row = tester.widget<Text>(find.text('- [x] Booked the train'));
      expect(row.style?.decoration, TextDecoration.lineThrough);
      // The body goes with the line it belongs to, strike and all.
      expect(
          tester
              .widget<InlineMarkdown>(find.byType(InlineMarkdown))
              .style!
              .decoration,
          TextDecoration.lineThrough);
    });

    testWidgets('a body of one line is said whole, with nothing to open',
        (tester) async {
      // The mark would promise a second line and open on nothing.
      writePile('- [ ] Pay the invoice\n    card at the desk\n');
      await pumpBacklog(tester);

      expect(find.text('card at the desk'), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsNothing);
    });

    testWidgets('a body is a todo\'s, and the line under an idea is an idea',
        (tester) async {
      // The rule's doing, not this screen's: an indented line under anything but
      // a todo is a thought somebody wrote down, counted and shown as one rather
      // than tucked out of the count under a line that does not own it.
      writePile('a thought\n  written under it\n');
      await pumpBacklog(tester);

      expect(find.text('a thought'), findsOneWidget);
      expect(find.text('  written under it'), findsOneWidget);
      expect(find.text('2 ideas to process'), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsNothing);
    });

    testWidgets('an open body stays with its thought when the pile moves',
        (tester) async {
      writePile(piled);
      await pumpBacklog(tester);
      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();
      expect(find.textContaining('she takes cash only'), findsOneWidget);

      // Another program pipes a line in at the top, which is the one thing a
      // pile does to a list: every line below it moves down a place. The row
      // that was open is the same thought, and stays open on the same words.
      writePile('a line piped in from elsewhere\n$piled');
      await tester.runAsync(() => provider.refresh());
      await tester.pumpAndSettle();

      expect(find.text('a line piped in from elsewhere'), findsOneWidget);
      expect(find.textContaining('she takes cash only'), findsOneWidget);
      expect(find.byIcon(Icons.expand_less), findsOneWidget);
    });

    testWidgets('a body is nobody\'s idea, and the dot says so',
        (tester) async {
      writePile(piled);
      await pumpBacklog(tester);

      expect(find.text('No idea to process'), findsOneWidget);
      expect(find.text('Todos with no day · 1'), findsOneWidget);
    });
  });
}
