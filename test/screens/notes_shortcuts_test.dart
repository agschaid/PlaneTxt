import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/screens/folder_notes_view.dart';
import 'package:planetxt/screens/notes_shortcuts_view.dart';
import 'package:planetxt/screens/preferences/notes_shortcuts_section.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late NoteFileProvider noteFiles;
  late NotesShortcutsProvider shortcuts;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_shortcuts_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    final notes = Directory('${root.path}/notes')..createSync();
    Directory('${notes.path}/Travail').createSync();
    Directory('${notes.path}/Perso').createSync();
    // A folder with nothing in it, and so a folder the app cannot know about:
    // the listing is of notes, and a folder that holds none has said nothing
    // about itself.
    Directory('${notes.path}/Vide').createSync();
    File('${notes.path}/Travail/Reunion.md').writeAsStringSync('ordre du jour');
    File('${notes.path}/Perso/Carnet.md').writeAsStringSync('brouillon');
    File('${notes.path}/Courses.md').writeAsStringSync('lait');
    StorageService().useStoreForTesting(
        IoFileStore(root), Directory('${tempDir.path}/private')..createSync());
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    noteFiles = NoteFileProvider();
    shortcuts = NotesShortcutsProvider();
  });

  tearDown(() {
    noteFiles.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.runAsync(() => noteFiles.loadNoteFiles());
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<NoteFileProvider>.value(value: noteFiles),
        ChangeNotifierProvider<NotesShortcutsProvider>.value(value: shortcuts),
      ],
      child: MaterialApp(home: child),
    ));
    await tester.pumpAndSettle();
  }

  group('choosing the folders', () {
    test('starts with nothing chosen', () {
      expect(shortcuts.folders, isEmpty);
    });

    test('a tick is remembered, in the order the list is shown', () async {
      await shortcuts.setFolder('Travail', on: true);
      await shortcuts.setFolder('Perso', on: true);
      await shortcuts.setFolder('apparts', on: true);

      // Sorted as it is stored: the list is only ever shown sorted, and one
      // order is one less thing that can disagree with the screen.
      expect(shortcuts.folders, ['apparts', 'Perso', 'Travail']);
    });

    test('a folder unticked is off the list', () async {
      await shortcuts.setFolder('Travail', on: true);
      await shortcuts.setFolder('Perso', on: true);
      await shortcuts.setFolder('Travail', on: false);

      expect(shortcuts.folders, ['Perso']);
      expect(shortcuts.contains('Travail'), isFalse);
    });

    test('what was chosen is what the next start finds', () async {
      await shortcuts.setFolder('Travail', on: true);

      // Read back through a provider standing up as it does on a start-up.
      expect(NotesShortcutsProvider().folders, ['Travail']);
    });
  });

  group('the screen the tile opens', () {
    testWidgets('the chosen folders are the rows, and only they are',
        (tester) async {
      await shortcuts.setFolder('Travail', on: true);
      await pump(tester, const NotesShortcutsView());

      expect(find.text('Travail'), findsOneWidget);
      expect(find.text('Perso'), findsNothing);
    });

    testWidgets('a row opens that folder, where reading happens',
        (tester) async {
      await shortcuts.setFolder('Travail', on: true);
      await pump(tester, const NotesShortcutsView());

      await tester.tap(find.text('Travail'));
      await tester.pumpAndSettle();

      expect(find.byType(FolderNotesView), findsOneWidget);
      expect(find.text('Reunion'), findsOneWidget);
    });

    testWidgets('a folder with nothing in it keeps its row, and says so',
        (tester) async {
      await shortcuts.setFolder('Fantome', on: true);
      await pump(tester, const NotesShortcutsView());

      // Nothing is in it, which the row says rather than hides: the number is
      // what tells a person a tap here finds nothing to read. And the row stays
      // because it is the place the folder can be reached from, or unticked.
      expect(find.text('Fantome'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('nothing chosen says so and offers the tick boxes',
        (tester) async {
      await pump(tester, const NotesShortcutsView());

      expect(find.text('No folder is ticked yet.'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);

      // The screen a tile opens with nothing chosen would otherwise be a dead
      // end, so the message is a way out of itself.
      await tester.tap(find.widgetWithText(FilledButton, 'Tick the folders'));
      await tester.pumpAndSettle();

      final boxes = tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .toList();
      expect({for (final box in boxes) (box.title! as Text).data},
          {'Travail', 'Perso'});
    });
  });
  testWidgets('the list carries the same way to the boxes as the empty screen',
      (tester) async {
    await shortcuts.setFolder('Travail', on: true);
    await pump(tester, const NotesShortcutsView());

    // Not only when there is nothing to read: a folder stops being worth a tap
    // some day, and the screen that has become two taps of unticking it should
    // not make the person hunt for Settings to say so.
    expect(find.byTooltip('Tick the folders'), findsOneWidget);
  });

  group('the Settings row', () {
    testWidgets('the row names the folders it holds', (tester) async {
      await shortcuts.setFolder('Travail', on: true);
      await pump(tester, const Scaffold(body: NotesShortcutsTile()));

      expect(find.text('Travail'), findsOneWidget);
    });

    testWidgets('the row says so before anything is chosen', (tester) async {
      await pump(tester, const Scaffold(body: NotesShortcutsTile()));

      expect(find.text('Nothing ticked yet'), findsOneWidget);
    });

    testWidgets('the boxes say what the tile may do with what they hold',
        (tester) async {
      await pump(tester, const Scaffold(body: NotesShortcutsTile()));
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      // The sentence a person should read before the tick, not after a note has
      // been left open on a locked phone: what the tile reaches is read without
      // unlocking the device, and is read-only while it is at it.
      expect(
          find.text('Opened from the tile, these notes can be read without '
              'unlocking the phone. Nothing opened that way can be changed.'),
          findsOneWidget);
    });

    testWidgets(
        'every folder that holds a note is offered, the chosen one ticked',
        (tester) async {
      await shortcuts.setFolder('Travail', on: true);
      await pump(tester, const Scaffold(body: NotesShortcutsTile()));

      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      final boxes = tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .toList();
      expect({for (final box in boxes) (box.title! as Text).data},
          {'Travail', 'Perso'});
      expect({
        for (final box in boxes)
          if (box.value == true) (box.title! as Text).data
      }, {
        'Travail'
      });
      // `Vide` holds no note, so nothing told the app it exists, and a note at
      // the root of the notes folder is not in a folder anyone can tick.
      expect(find.text('Vide'), findsNothing);
      expect(find.text('Courses'), findsNothing);
    });

    testWidgets('ticking a folder writes it through to the list',
        (tester) async {
      await pump(tester, const Scaffold(body: NotesShortcutsTile()));
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      await tester.tap(find.ancestor(
          of: find.text('Perso'), matching: find.byType(CheckboxListTile)));
      await tester.pumpAndSettle();

      expect(shortcuts.folders, ['Perso']);
    });

    testWidgets('a folder emptied of notes is still there to untick',
        (tester) async {
      await shortcuts.setFolder('Fantome', on: true);
      await pump(tester, const Scaffold(body: NotesShortcutsTile()));
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      // It is named, it is ticked, and it says plainly that nothing is in it:
      // a setting that cannot be turned off is not a setting.
      final box = tester.widget<CheckboxListTile>(find.ancestor(
          of: find.text('Fantome'), matching: find.byType(CheckboxListTile)));
      expect(box.value, isTrue);
      expect(find.text('No notes in it'), findsOneWidget);
    });

    testWidgets('the row can show the list as the tile opens it',
        (tester) async {
      await shortcuts.setFolder('Travail', on: true);
      await pump(tester, const Scaffold(body: NotesShortcutsTile()));
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open as the tile does'));
      await tester.pumpAndSettle();

      expect(find.byType(NotesShortcutsView), findsOneWidget);
    });
  });
}
