import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/go_to_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/folder_notes_view.dart';
import 'package:planetxt/screens/notes_view.dart';
import 'package:planetxt/screens/plain_note_view.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/widgets/note_editor.dart';
import 'package:planetxt/widgets/note_list_item.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late NoteFileProvider provider;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_notes_view_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    final notes = Directory('${root.path}/notes')..createSync();
    Directory('${notes.path}/Travail').createSync();
    File('${notes.path}/Courses.md').writeAsStringSync('- [ ] lait');
    File('${notes.path}/Travail/Réunion.md')
        .writeAsStringSync('ordre du jour');
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    // What a created note opens into is the editor, whose app bar asks the
    // device which program writes a file - so the settings are there for the
    // asking, as they are in the app.
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    provider = NoteFileProvider();
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<void> pumpNotes(WidgetTester tester) async {
    await tester.runAsync(() => provider.loadNoteFiles());
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<NoteFileProvider>.value(value: provider),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        // The asking of the screen above, which in the app comes with the tabs;
        // nothing asks here, the field is asked for in its own test.
        ChangeNotifierProvider(create: (_) => GoToProvider()),
      ],
      child: const MaterialApp(home: Scaffold(body: NotesView())),
    ));
  }

  File notesFile(String name) => File('${tempDir.path}/Org/notes/$name');
  File archivedFile(String name) =>
      File('${tempDir.path}/Org/archives/$name');

  /// The three-dot menu of the row titled [title], opened.
  Future<void> openMenuOf(WidgetTester tester, String title) async {
    await tester.tap(find.descendant(
      of: find.ancestor(
          of: find.text(title), matching: find.byType(NoteListItem)),
      matching: find.byIcon(Icons.more_vert),
    ));
    await tester.pumpAndSettle();
  }

  /// A press whose answer is a write to a real file, which the fake clock of a
  /// widget test never lets finish: [before] puts the field right if the press
  /// needs one, then [button] is pressed and a real wait and a frame are given
  /// one after the other until [asked] is true of the folder, plus a few more
  /// turns - which is what the write needs to get back to the screen and say
  /// what it did there.
  Future<void> pressed(
      WidgetTester tester, Finder button, bool Function() asked,
      {Future<void> Function()? before}) async {
    await tester.pumpAndSettle();
    if (before != null) await before();
    await tester.tap(button);
    for (var turn = 0, waits = 0; turn < 80 && waits < 8; turn++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 10));
      if (asked()) waits++;
    }
  }

  /// [note] opened as a tap opens it, on a real clock: the opener reads the file
  /// from disk, which the fake one never lets finish. The opening is left in
  /// flight, since [openNoteEditor]'s future is the note's *closing* and a test
  /// that only wants the note open has no business waiting for somebody else to
  /// put it down; the turns are given until the route is up instead.
  Future<void> openOnRealClock(WidgetTester tester, NoteFile note) async {
    final context = tester.element(find.byType(NotesView));
    for (var turn = 0; turn < 40; turn++) {
      await tester.runAsync(() async {
        if (turn == 0) unawaited(openNoteEditor(context, note));
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });
      await tester.pump(const Duration(milliseconds: 10));
      if (find.byType(NoteEditor).evaluate().isNotEmpty ||
          find.byType(PlainNoteView).evaluate().isNotEmpty) {
        return;
      }
    }
  }

  testWidgets('folders start folded and unfold on a tap', (tester) async {
    await pumpNotes(tester);

    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('Travail'), findsOneWidget);
    expect(find.text('Réunion'), findsNothing);

    await tester.tap(find.text('Travail'));
    await tester.pump();
    expect(find.text('Réunion'), findsOneWidget);

    await tester.tap(find.text('Travail'));
    await tester.pump();
    expect(find.text('Réunion'), findsNothing);
  });

  testWidgets('a folder long pressed is opened for reading', (tester) async {
    await pumpNotes(tester);

    // The list's own gesture for the screen the tile opens: the folder on a
    // row of its own, rather than the same folder unfolded inside a list that
    // also writes.
    await tester.longPress(find.text('Travail'));
    await tester.pumpAndSettle();

    expect(find.byType(FolderNotesView), findsOneWidget);
    expect(find.text('Réunion'), findsOneWidget);
    // And the other folder's note is not on it: this screen holds one folder.
    expect(find.text('Courses'), findsNothing);
  });

  testWidgets('a search finds notes inside folded folders', (tester) async {
    await pumpNotes(tester);

    await tester.enterText(find.byType(TextField), 'ordre');
    await tester.pump();

    expect(find.text('Réunion'), findsOneWidget);
    expect(find.text('Courses'), findsNothing);
  });

  /// A plain text file the folder asks for, beside a Markdown note.
  void plantPlainNote() {
    File('${tempDir.path}/Org/planetxt/conf.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"notes": {"includeReadOnly": '
          '["mindmaps/", "*.txt"]}}');
    File('${tempDir.path}/Org/notes/old notes.txt')
        .writeAsStringSync('the council\tcalled');
    File('${tempDir.path}/Org/notes/mindmaps/quarter plan')
      ..createSync(recursive: true)
      ..writeAsStringSync('roadmap\tQ1');
  }

  testWidgets('a plain note keeps its name and its own icon', (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    // Named as the folder names it - extension kept, nothing prettified.
    expect(find.text('old notes.txt'), findsOneWidget);
    expect(find.text('quarter plan'), findsNothing); // folded folder
    expect(find.text('Courses'), findsOneWidget);
    // The two plain files carry the text icon; the Markdown note its own.
    // Only one folder unfolds, so one plain file is on screen beside it.
    await tester.tap(find.text('mindmaps'));
    await tester.pump();
    expect(find.byIcon(Icons.description), findsNWidgets(2));
    expect(find.byIcon(Icons.note), findsNWidgets(1));
    // The preview of a plain file is its text as it stands.
    expect(find.text('roadmap\tQ1'), findsOneWidget);
  });

  testWidgets('a plain note opens the read-only viewer, not the editor',
      (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    // The opener re-reads the file from disk - real IO - so the whole
    // open runs outside the test's fake clock, as a tap would on a
    // device. [openNoteEditor]'s future is the note's *closing* now, which a
    // test that only wants it open leaves in flight: the real clock gets turns
    // until the route is up instead.
    final note = provider.noteFiles
        .singleWhere((n) => n.relativePath == 'old notes.txt');
    await openOnRealClock(tester, note);
    await tester.pumpAndSettle();

    expect(find.byType(PlainNoteView), findsOneWidget);
    // Flutter lays a tab out as barely more than a space; four spaces in
    // a monospaced font keep the columns the file's own program drew.
    expect(
      find.byWidgetPredicate((w) =>
          w is SelectableText && w.data == 'the council    called'),
      findsOneWidget,
    );
    expect(find.textContaining('never edits it'), findsOneWidget);
    // The name is the file's own, extension and all.
    expect(find.text('old notes.txt'), findsWidgets);
  });

  testWidgets('a text file has the whole menu, like a note of the app itself',
      (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    await openMenuOf(tester, 'old notes.txt');

    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('a Markdown note keeps its full menu', (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    await openMenuOf(tester, 'Courses');

    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('renaming a text file keeps the name as typed, extension and '
      'folder included', (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    await openMenuOf(tester, 'old notes.txt');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    // The field holds the whole name on disk: an extension the app added or
    // rewrote would be a file its own program cannot find.
    final field = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    expect(tester.widget<TextField>(field).controller!.text, 'old notes.txt');
    expect(find.textContaining('Its name on disk, extension included'),
        findsOneWidget);

    // The answer waits for a rescan of the folder, so the press is not asked
    // of the file alone: the dialog is gone before the app has told its news.
    await pressed(tester, find.widgetWithText(TextButton, 'Rename'),
        () => notesFile('older notes.txt').existsSync() &&
            find.byType(AlertDialog).evaluate().isEmpty,
        before: () => tester.enterText(field, 'older notes.txt'));

    expect(notesFile('older notes.txt').readAsStringSync(),
        'the council\tcalled');
    expect(notesFile('old notes.txt').existsSync(), isFalse);
    expect(find.text('older notes.txt'), findsOneWidget);
    expect(find.textContaining('Note renamed to "older notes.txt"'),
        findsOneWidget);
  });

  testWidgets('a text file is not named into a Markdown note', (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    await openMenuOf(tester, 'old notes.txt');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    final field = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(field, 'old notes.md');
    await tester.tap(find.widgetWithText(TextButton, 'Rename'));
    await tester.pumpAndSettle();

    // The reason shows where the name was typed, and the dialog stays open
    // with it: the file is neither moved nor renamed, and neither is it lost.
    expect(find.textContaining('keeps an extension of its own'),
        findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(notesFile('old notes.md').existsSync(), isFalse);
    expect(notesFile('old notes.txt').readAsStringSync(),
        'the council\tcalled');
  });

  testWidgets('a text file renamed past every pattern says where it went',
      (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    await openMenuOf(tester, 'old notes.txt');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    final field = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    // `*.txt` is what asks for this file; a name behind another extension is
    // one no pattern answers for.
    await pressed(tester, find.widgetWithText(TextButton, 'Rename'),
        () => notesFile('old notes.backup').existsSync() &&
            find.byType(AlertDialog).evaluate().isEmpty,
        before: () => tester.enterText(field, 'old notes.backup'));

    expect(find.text('old notes.backup'), findsNothing); // out of the list
    expect(find.textContaining('do not ask for'), findsOneWidget);
    // And nothing is lost by it: the file is there, named what was typed.
    expect(notesFile('old notes.backup').existsSync(), isTrue);
  });

  testWidgets('a text file is archived with its extension, and comes back',
      (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    await openMenuOf(tester, 'old notes.txt');
    await pressed(tester, find.text('Archive'),
        () => archivedFile('old notes.txt').existsSync());
    expect(find.text('old notes.txt'), findsNothing);

    await pressed(tester, find.text('Undo'),
        () => notesFile('old notes.txt').existsSync());
    expect(find.text('old notes.txt'), findsOneWidget);
    // A write leaves the provider watching its own back for two seconds; the
    // frames run that out so no timer is left standing when the test ends.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a text file is deleted once the answer is yes', (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    await openMenuOf(tester, 'old notes.txt');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    await pressed(tester, find.widgetWithText(TextButton, 'Delete'),
        () => !notesFile('old notes.txt').existsSync());
    expect(notesFile('old notes.txt').existsSync(), isFalse);
    expect(find.text('old notes.txt'), findsNothing);
  });

  group('renaming what the folder spells differently than it says', () {
    // A note has two words for itself: the name the row shows and the stem the
    // folder holds. The field used to offer the stem, so under any crossing but
    // the app's own a person renaming what they read was handed something else
    // to edit - and the answer they typed back was crossed again.
    void folderSpeaks(Map<String, Object?> notes) =>
        File('${tempDir.path}/Org/planetxt/conf.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(jsonEncode({'notes': notes}));

    Future<void> rename(WidgetTester tester, String shown, String typed) async {
      await openMenuOf(tester, shown);
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      final field = find.descendant(
          of: find.byType(AlertDialog), matching: find.byType(TextField));
      expect(tester.widget<TextField>(field).controller!.text, shown);
      await pressed(tester, find.widgetWithText(TextButton, 'Rename'),
          () => find.byType(AlertDialog).evaluate().isEmpty,
          before: () => tester.enterText(field, typed));
    }

    testWidgets('the field holds the name, and the file gets the crossing',
        (tester) async {
      notesFile('winter_plans.md').writeAsStringSync('keep me');
      await pumpNotes(tester);

      await rename(tester, 'winter plans', 'spring plans');

      expect(notesFile('spring_plans.md').readAsStringSync(), 'keep me');
      expect(notesFile('winter_plans.md').existsSync(), isFalse);
      expect(find.text('spring plans'), findsOneWidget);
    });

    testWidgets('a folder read as written is named with its spaces',
        (tester) async {
      folderSpeaks({
        'spaceInNameSubstitution': {
          'reading': <String>[],
          'writing': ' '
        }
      });
      notesFile('winter plans.md').writeAsStringSync('keep me');
      await pumpNotes(tester);

      await rename(tester, 'winter plans', 'spring plans');

      expect(notesFile('spring plans.md').readAsStringSync(), 'keep me');
      expect(notesFile('winter plans.md').existsSync(), isFalse);
    });

    testWidgets('a rename rewrites the file, and only the file',
        (tester) async {
      // `My_Projects/winter_plans_2025.md`, shown as *winter plans 2025*,
      // renamed to *winter plans 2026* by a folder that reads an underscore and
      // writes a space. The file gets the new spelling; the folder over it is
      // not the thing being named and keeps the name it has, underscores and
      // all. A rename moves one file, not the shelf it stands on.
      folderSpeaks({
        'spaceInNameSubstitution': {
          'reading': ['_'],
          'writing': ' '
        }
      });
      notesFile('My_Projects/winter_plans_2025.md')
        ..createSync(recursive: true)
        ..writeAsStringSync('keep me');
      await pumpNotes(tester);

      await tester.tap(find.text('My_Projects'));
      await tester.pump();

      await rename(tester, 'winter plans 2025', 'winter plans 2026');

      expect(notesFile('My_Projects/winter plans 2026.md').readAsStringSync(),
          'keep me');
      expect(notesFile('My_Projects/winter_plans_2025.md').existsSync(), isFalse);
      // And the folder is neither rewritten nor duplicated beside itself.
      expect(notesFile('My Projects/winter plans 2026.md').existsSync(), isFalse);
      expect(find.text('My_Projects'), findsOneWidget);
    });

    testWidgets('a name that crosses back to the file it stands on moves '
        'nothing, and says nothing', (tester) async {
      // Two spaces typed where one sits: a different word in the field, the
      // very same file. The folder would refuse the move for a note already
      // there, and the note already there is itself.
      notesFile('winter_plans.md').writeAsStringSync('keep me');
      await pumpNotes(tester);

      await rename(tester, 'winter plans', 'winter  plans');

      expect(notesFile('winter_plans.md').readAsStringSync(), 'keep me');
      expect(find.textContaining('renamed'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    /// The add dialog's two fields, named and filed in one go.
    Future<void> add(WidgetTester tester, String name, String folder) async {
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      final fields = find.descendant(
          of: find.byType(AlertDialog), matching: find.byType(TextField));
      await tester.enterText(fields.at(0), name);
      await tester.enterText(fields.at(1), folder);
      await pressed(tester, find.widgetWithText(TextButton, 'Create'),
          () => find.byType(AlertDialog).evaluate().isEmpty);
      // A write leaves the provider watching its own back for two seconds, and
      // the created note opens the editor: the frames run both out so no timer
      // is left standing when the test ends.
      await tester.pump(const Duration(seconds: 3));
    }

    testWidgets('what is typed into the add dialog is filed as the folder '
        'spells it, note and folder alike', (tester) async {
      folderSpeaks({
        'spaceInNameSubstitution': {
          'reading': <String>[],
          'writing': ' '
        }
      });
      await pumpNotes(tester);

      await add(tester, 'winter plans', 'My Projects');

      // The note is the thing being named, and so is the folder standing in the
      // same dialog: both are leaf nodes of this one act, so both are spelled by
      // the folder's words.
      expect(notesFile('My Projects/winter plans.md').existsSync(), isTrue);
    });

    testWidgets('a folder that says nothing is filed with underscores, as ever',
        (tester) async {
      // The default is not changed by this setting existing: everything the
      // add dialog did before it goes on doing, until the folder asks.
      await pumpNotes(tester);

      await add(tester, 'winter plans', 'My Projects');

      expect(notesFile('My_Projects/winter_plans.md').existsSync(), isTrue);
    });
  });
  group('a field that opens a note or writes one', () {
    // What Notational Velocity and `:e` both got right: the field that finds a
    // note is the field that names one. What is typed is a path, Enter is the
    // whole gesture, and the note that answers to the words is opened while the
    // one that does not is written along them and opened.
    void folderSpeaks(Map<String, Object?> notes) =>
        File('${tempDir.path}/Org/planetxt/conf.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(jsonEncode({'notes': notes}));

    /// Turns of the real clock until [asked] is true of the folder or the screen:
    /// the prompt writes a file and then opens it, and the fake clock of a widget
    /// test never lets either of those finish - as [pressed] and [openOnRealClock]
    /// know on the other half of this file.
    Future<void> turnsUntil(WidgetTester tester, bool Function() asked) async {
      for (var turn = 0; turn < 80; turn++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)));
        await tester.pump(const Duration(milliseconds: 10));
        if (asked()) return;
      }
      fail('the test waited for something that never happened');
    }

    /// What the field's Enter would do, as the row leading the list says it.
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pumpAndSettle();
    }

    /// Enter, pressed in the field above the list.
    Future<void> pressEnter(WidgetTester tester) async {
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
    }

    /// Out of the editor and back to the list, which is where a note made by the
    /// prompt hears what became of it. Popped from the editor's own side of the
    /// navigator, and the frames run past the two seconds a write leaves the
    /// provider watching its own back for, so no timer is left standing.
    Future<void> closeEditor(WidgetTester tester) async {
      // Waiting for the editor rather than only popping it: a test that waited
      // for the *file* to appear is a step ahead of the route being up, the
      // write having finished before the note was read back.
      await turnsUntil(tester, () =>
          find.byType(NoteEditor).evaluate().isNotEmpty ||
          find.byType(PlainNoteView).evaluate().isNotEmpty);
      final onScreen = find.byType(NoteEditor).evaluate().isNotEmpty
          ? find.byType(NoteEditor)
          : find.byType(PlainNoteView);
      Navigator.of(tester.element(onScreen)).pop();
      await tester.pump();
      await turnsUntil(tester,
          () => find.byType(NoteEditor).evaluate().isEmpty &&
              find.byType(PlainNoteView).evaluate().isEmpty);
      await tester.pump(const Duration(seconds: 3));
    }

    /// The snack bar's Undo, pressed, and the write it asks for waited for.
    Future<void> pressUndo(WidgetTester tester, bool Function() asked) async {
      await tester.tap(find.text('Undo'));
      await turnsUntil(tester, asked);
    }

    testWidgets('the row says which note Enter will open, or which it writes',
        (tester) async {
      await pumpNotes(tester);

      // Nothing typed, nothing offered: the field is the search it was.
      expect(find.textContaining('Create'), findsNothing);

      await type(tester, 'idées/2026/hiver');

      // A path, spelled out as it will be written: the folders the slashes name
      // and the `.md` the note gets anyway, so what Enter is armed with stands
      // on the screen rather than behind the key.
      expect(find.text('Create idées/2026/hiver.md'), findsOneWidget);
      expect(find.textContaining('Open'), findsNothing);
    });

    testWidgets('Enter writes the path, folders grown along it, and opens it',
        (tester) async {
      await pumpNotes(tester);
      await type(tester, 'ideas/2026/winter');

      await pressEnter(tester);
      await turnsUntil(
          tester, () => find.byType(NoteEditor).evaluate().isNotEmpty);

      expect(notesFile('ideas/2026/winter.md').existsSync(), isTrue);
      // The note is where the person is: one gesture from the field to a cursor
      // in the file, which is the whole point of the thing.
      expect(find.byType(NoteEditor), findsOneWidget);

      await closeEditor(tester);
      // Where it went is worth saying once the reading is done, since the
      // crossing may have spelled it otherwise than it was typed.
      expect(find.text('Created ideas/2026/winter.md'), findsOneWidget);
    });

    testWidgets('Enter opens the note that answers to the words, and writes '
        'nothing', (tester) async {
      notesFile('winter_plans.md').writeAsStringSync('keep me');
      await pumpNotes(tester);

      // The word on the disk and the word the list shows are both asked, so
      // whichever one a person has in their head opens the note.
      await type(tester, 'winter_plans');
      expect(find.text('Open winter_plans'), findsOneWidget);

      await pressEnter(tester);
      await turnsUntil(
          tester, () => find.byType(NoteEditor).evaluate().isNotEmpty);

      expect(notesFile('winter_plans.md').readAsStringSync(), 'keep me');
      await closeEditor(tester);
      // The search's own filter asks the same two words, or the list would say
      // nothing about a note its Enter is on the point of opening.
      expect(find.text('winter plans'), findsOneWidget);
      expect(find.textContaining('Created'), findsNothing);
    });

    testWidgets('a name typed with its extension is not made into a word',
        (tester) async {
      await pumpNotes(tester);
      await type(tester, 'todo.md');

      // `sanitizeNoteName` drops dots, which would make the note *todomd*: a
      // `.md` typed at the end is the extension being named, not letters of a
      // name - and a prompt is exactly where a person types one.
      expect(find.text('Create todo.md'), findsOneWidget);
      await pressEnter(tester);
      await turnsUntil(
          tester, () => notesFile('todo.md').existsSync());
      expect(notesFile('todomd.md').existsSync(), isFalse);
      await closeEditor(tester);
    });

    testWidgets('a file the app does not write is opened, never created',
        (tester) async {
      plantPlainNote();
      await pumpNotes(tester);

      // A text file the folder only reads is named whole, extension and all; and
      // nothing about this prompt writes one, since a note called
      // `old notestxt.md` would promise the file its name was typed for.
      await type(tester, 'old notes.txt');
      expect(find.text('Open old notes.txt'), findsOneWidget);
      await pressEnter(tester);
      await turnsUntil(
          tester, () => find.byType(PlainNoteView).evaluate().isNotEmpty);
      expect(notesFile('old notestxt.md').existsSync(), isFalse);
      await closeEditor(tester);
    });

    testWidgets('a folder typed with the name says where the note goes',
        (tester) async {
      await pumpNotes(tester);

      // `Courses` is at the top of the pile and `Travail/Courses` is a place: a
      // path with a folder in it asks that place, so this is a second note
      // rather than a jump to the first.
      await type(tester, 'Travail/Courses');
      expect(find.text('Create Travail/Courses.md'), findsOneWidget);
      await pressEnter(tester);
      await turnsUntil(
          tester, () => notesFile('Travail/Courses.md').existsSync());
      expect(notesFile('Courses.md').readAsStringSync(), '- [ ] lait');
      await closeEditor(tester);
    });

    testWidgets('the prompt spells a space as the folder says, and the folder '
        'typed with it too', (tester) async {
      folderSpeaks({
        'spaceInNameSubstitution': {
          'reading': <String>[],
          'writing': ' '
        }
      });
      await pumpNotes(tester);

      await type(tester, 'My Projects/winter plans');
      expect(find.text('Create My Projects/winter plans.md'), findsOneWidget);
      await pressEnter(tester);
      await turnsUntil(
          tester, () => notesFile('My Projects/winter plans.md').existsSync());
      await closeEditor(tester);
    });

    testWidgets('an Enter taken for a search comes back out of the folder',
        (tester) async {
      await pumpNotes(tester);
      await type(tester, 'ideas/2026/winter');
      await pressEnter(tester);
      await turnsUntil(
          tester, () => notesFile('ideas/2026/winter.md').existsSync());
      await closeEditor(tester);

      await pressUndo(
          tester, () => !notesFile('ideas/2026/winter.md').existsSync());

      // The mistaken note is gone; the folders it needed are nobody's mistake to
      // undo, and an empty folder is not a thing to delete on a dare.
      expect(find.text('winter'), findsNothing);
    });

    testWidgets('a note written into is not taken back', (tester) async {
      await pumpNotes(tester);
      await type(tester, 'winter');
      await pressEnter(tester);
      await turnsUntil(
          tester, () => find.byType(NoteEditor).evaluate().isNotEmpty);

      // Words first, then the change of mind: an empty file unmade is a mistake
      // undone, a file with a sentence in it is a note that was wanted.
      await tester.enterText(find.byType(TextField).last, 'bought the tickets');
      await turnsUntil(
          tester, () => notesFile('winter.md').readAsStringSync().isNotEmpty);
      await closeEditor(tester);
      expect(find.text('Created winter.md'), findsOneWidget);

      await pressUndo(tester,
          () => find.textContaining('has something in it').evaluate().isNotEmpty);

      expect(notesFile('winter.md').readAsStringSync(), 'bought the tickets');
    });
  });
}
