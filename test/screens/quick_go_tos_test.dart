import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/go_to_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/backlog_view.dart';
import 'package:planetxt/screens/main_screen.dart';
import 'package:planetxt/screens/notes_view.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/keyboard.dart';
import 'package:planetxt/widgets/quick_add_modal.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The four quick go-tos, each tested where its work is done: the day's quick
/// add for a log and a todo, the pile's capture for a line with no day, and the
/// notes' field for a note. The screen that owns the tabs spends a start-up's
/// asking and says which of these to open; what is checked here is that the one
/// that opens is the one the asking meant, and that it opens with the cursor
/// where the person meant to be typing.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory root;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_go_tos_');
    root = Directory('${tempDir.path}/Org')..createSync();
    Directory('${root.path}/dailies').createSync();
    Directory('${root.path}/notes').createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// The keyboard the platform is asked for, as words: a field given the cursor
  /// by the app itself has to ask for the keyboard out loud, and this is where a
  /// test can hear the asking.
  List<String> hearKeyboard() {
    final heard = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.textInput, (call) async {
      heard.add(call.method);
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.textInput, null));
    return heard;
  }

  /// A press, then the waiting a real read needs: the fake clock lets the file
  /// answer only between a real wait and a frame, so those are given one after
  /// the other until [answered] says the screen has arrived.
  Future<void> pressedUntil(
      WidgetTester tester, Finder button, bool Function() answered) async {
    await tester.pumpAndSettle();
    await tester.tap(button);
    for (var turn = 0; turn < 40 && !answered(); turn++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      // Settled, not merely pumped: what comes is a window the person then
      // types into, and a window still sliding in has a field that is not
      // yet listening for keys.
      await tester.pumpAndSettle();
    }
  }

  /// Whether the cursor is in the field of [within] - a field's own `focusNode`
  /// is null when it was given none and `autofocus` grew one for it, so the
  /// question is asked of the text editor inside it.
  bool fieldHasFocus(WidgetTester tester, {Finder? within}) {
    final editable = find.descendant(
      of: within ?? find.byType(TextField),
      matching: find.byType(EditableText),
    );
    return (tester.widget(editable.first) as EditableText).focusNode.hasFocus;
  }

  /// A phone's screen: the quick add scrolls when it is short, and a button
  /// below the fold is a button a tap misses.
  void phoneScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// A press whose answer is a write, and the waiting such a write needs in a
  /// widget test: the day is a real file, which the fake clock lets finish only
  /// between a real wait and a frame, so those are given one after the other
  /// until the day answers [answered]. A few turns of waiting after that, and no
  /// more: pumping until settled would run out the timer that dismisses the
  /// snackbar the write says its answer in.
  Future<void> pressed(
      WidgetTester tester, Finder button, bool Function() answered) async {
    await tester.pumpAndSettle();
    // The button first brought into view: on a phone's screen the quick add
    // scrolls, and a press at the centre of a button below the fold is a press
    // on whatever the fold does show.
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    for (var turn = 0, waits = 0; turn < 40 && waits < 8; turn++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 10));
      if (answered()) waits++;
    }
  }

  test('a field the app focused itself is a keyboard asked for', () async {
    // Asked outside a widget test on purpose: a field that gains the cursor
    // inside one hears `TextInput.show` from the toolkit itself, which would
    // answer for this app's asking and prove nothing. The asking is what a phone
    // needs to hear before it hands one over - a desktop has none to hand.
    final heard = hearKeyboard();
    askForKeyboard();
    // Fire-and-forget, so the asking is on its way rather than delivered; one
    // turn of the queue is what lets it arrive.
    await Future<void>.delayed(Duration.zero);

    expect(heard, contains('TextInput.show'));
  });

  test('the launcher asks with words the app knows', () {
    // The shortcuts are Android's and the verbs are Dart's, with a string for
    // all that crosses between them: a shortcut spelling a word the enum does
    // not have is an icon that opens nothing, and no compile says so.
    final shortcuts =
        File('android/app/src/main/res/xml/shortcuts.xml').readAsStringSync();
    final asked = RegExp(r'android:value="(\w+)"')
        .allMatches(shortcuts)
        .map((match) => match.group(1)!)
        .toSet();

    expect(asked, isNotEmpty);
    for (final word in asked) {
      expect(StartUpRequest.named(word), isNotNull,
          reason: '$word is on a shortcut the app cannot spend');
    }
    // And back the other way: a verb with no icon is a verb nobody can press.
    expect(asked, containsAll(StartUpRequest.values.map((r) => r.name)));
    // And the shortcut's own name is that word and not a prettier one, because
    // `pm shortcut create fr.rvier.planetxt/shortcuts/addLog` - a verb run from a
    // terminal or Tasker, which is what makes the phone answer a command as a
    // desktop does a flag - is only writable by hand while the ids are predictable.
    final named = RegExp(r'android:shortcutId="(\w+)"')
        .allMatches(shortcuts)
        .map((match) => match.group(1)!)
        .toSet();
    expect(named, equals(asked));
  });

  test('each verb belongs to the tab that can do it', () {
    // The bar and the list of tabs above it are one order kept in two places,
    // so the order is said once and checked here: a verb moved to the wrong tab
    // is a quick add that opens on a screen nobody asked for.
    expect(startUpTab(StartUpRequest.addLog), 0); // the day
    expect(startUpTab(StartUpRequest.addTodo), 0);
    expect(startUpTab(StartUpRequest.note), 1); // the notes
    expect(startUpTab(StartUpRequest.addBacklog), 2); // the pile
    // The folders within reach is a screen of its own, pushed over the tabs.
    expect(startUpTab(StartUpRequest.notesShortcuts), isNull);
  });

  group('a log and a todo', () {
    File day() => File('${root.path}/dailies/20261223.md');

    /// The day the asking names, with the chapters a line is written under. It
    /// is on disk before the screen opens, as a day of one's own life is: the
    /// quick add of a day that has never been read is refused, and rightly so.
    void writeDay() =>
        day().writeAsStringSync('# Logs\n\n# Todos\n\n# Events\n');

    /// The day's quick add, opened by the function a start-up's asking reaches
    /// for rather than by the day's own `+`, and standing on [type].
    Future<void> openDayQuickAdd(
      WidgetTester tester,
      DailyFileProvider provider,
      QuickAddType type,
    ) async {
      phoneScreen(tester);
      writeDay();
      await tester.runAsync(() => provider.ensureDailyFileLoaded('20261223'));
      await tester.pumpWidget(MultiProvider(
        providers: [
          // The chapters a line is written under are the theme's patterns, as
          // in the app: the asking names the day, not the place within it.
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                      onPressed: () => showDayQuickAdd(
                        context,
                        dailyFileProvider: provider,
                        dateString: '20261223',
                        day: DateTime(2026, 12, 23),
                        type: type,
                      ),
                      child: const Text('ask'),
                    )),
          ),
        ),
      ));
      // The day is read before the dialogue comes, and the read is real IO.
      await pressedUntil(
          tester, find.text('ask'), () => find.text('Quick Add').hasFound);
    }

    testWidgets('a log opens the quick add standing on logs', (tester) async {
      final provider = DailyFileProvider();
      addTearDown(provider.dispose);
      await openDayQuickAdd(tester, provider, QuickAddType.log);

      // The same dialogue the day's `+` opens, with the chapter it writes to
      // chosen by the asking rather than left on the day's own event.
      expect(find.text('Quick Add'), findsOneWidget);
      expect(find.text('Add Log'), findsOneWidget);
      expect(find.text('Add Event'), findsNothing);
    });

    testWidgets('a todo opens it standing on todos', (tester) async {
      final provider = DailyFileProvider();
      addTearDown(provider.dispose);
      await openDayQuickAdd(tester, provider, QuickAddType.todo);

      expect(find.text('Add Todo'), findsOneWidget);
      expect(find.text('Add Event'), findsNothing);
    });

    testWidgets(
        'what is typed lands in the day, under the chapter the asking named',
        (tester) async {
      final provider = DailyFileProvider();
      addTearDown(provider.dispose);
      await openDayQuickAdd(tester, provider, QuickAddType.log);

      await tester.enterText(find.byType(TextField), 'walked the newt');
      await pressed(tester, find.text('Add Log'), () {
        try {
          return day().readAsStringSync().contains('walked the newt');
        } on FileSystemException {
          return false;
        }
      });

      final written = day().readAsStringSync();
      // Stamped with the hour of the add, which is what lets the day list the
      // thing at all, and under `# Logs` rather than under the events.
      expect(
          written,
          matches(
              RegExp(r'^- @\d{2}:\d{2} walked the newt$', multiLine: true)));
      expect(written.indexOf('# Logs'), lessThan(written.indexOf('- @')));
      expect(written.indexOf('- @'), lessThan(written.indexOf('# Todos')));
      // A write leaves the provider watching its own back for two seconds and
      // the snackbar standing for four; the frames run those out so no timer is
      // left standing when the test ends.
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('a line for the pile', () {
    Future<void> openCapture(
        WidgetTester tester, BacklogProvider provider) async {
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                      onPressed: () =>
                          showBacklogCapture(context, provider: provider),
                      child: const Text('ask'),
                    )),
          ),
        ),
      ));
      await pressedUntil(tester, find.text('ask'),
          () => find.text('Something with no day yet').hasFound);
    }

    testWidgets('it opens with the field already there', (tester) async {
      final provider = BacklogProvider();
      addTearDown(provider.dispose);
      await openCapture(tester, provider);

      // The dialogue the pile's own `+` opens, in the pile's own words.
      expect(find.text('Something with no day yet'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      // The cursor is in it without being asked for: the asking is a way of
      // arriving at the field, and arriving means being ready to write.
      expect(fieldHasFocus(tester), isTrue);
    });

    testWidgets('what is typed is appended, which is the whole ask',
        (tester) async {
      final provider = BacklogProvider();
      addTearDown(provider.dispose);
      await openCapture(tester, provider);

      await tester.enterText(find.byType(TextField), 'fix the gate');
      await pressed(tester, find.text('Save'), () {
        final file = File('${root.path}/dailies/backlog.md');
        return file.existsSync() && file.readAsStringSync().contains('fix');
      });

      expect(File('${root.path}/dailies/backlog.md').readAsStringSync(),
          contains('fix the gate'));
    });

    testWidgets('nothing typed says so rather than writing a blank',
        (tester) async {
      final provider = BacklogProvider();
      addTearDown(provider.dispose);
      await openCapture(tester, provider);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Nothing was typed'), findsOneWidget);
      expect(File('${root.path}/dailies/backlog.md').existsSync(), isFalse);
    });
  });

  group('a note', () {
    late NoteFileProvider notes;
    late GoToProvider goTo;

    Future<void> pumpNotes(WidgetTester tester) async {
      notes = NoteFileProvider();
      goTo = GoToProvider();
      addTearDown(notes.dispose);
      await tester.runAsync(() => notes.loadNoteFiles());
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<NoteFileProvider>.value(value: notes),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider<GoToProvider>.value(value: goTo),
        ],
        child: const MaterialApp(home: Scaffold(body: NotesView())),
      ));
      await tester.pump();
    }

    Finder searchField() => find.byType(TextField);

    testWidgets('the asking puts the cursor in the field that searches',
        (tester) async {
      await pumpNotes(tester);

      expect(fieldHasFocus(tester, within: searchField()), isFalse);

      goTo.ask(StartUpRequest.note);
      await tester.pump();

      expect(fieldHasFocus(tester, within: searchField()), isTrue);
    });

    testWidgets('an asking spent is not spent again', (tester) async {
      await pumpNotes(tester);

      goTo.ask(StartUpRequest.note);
      await tester.pump();
      expect(goTo.request, isNull);

      // A second notice - a resume, a repaint - that finds nothing owed says
      // nothing and takes nothing back.
      goTo.notifyListeners();
      await tester.pump();
      expect(fieldHasFocus(tester, within: searchField()), isTrue);
      expect(goTo.request, isNull);
    });

    testWidgets('an asking for another tab leaves this field alone',
        (tester) async {
      await pumpNotes(tester);

      // Every tab is mounted at once, so this screen hears every asking; only
      // the one naming its field is its to spend.
      goTo.ask(StartUpRequest.addBacklog);
      await tester.pump();

      expect(fieldHasFocus(tester, within: searchField()), isFalse);
      expect(goTo.request, StartUpRequest.addBacklog);
    });
  });
}
