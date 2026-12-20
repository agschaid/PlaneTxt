import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/screens/folder_notes_view.dart';
import 'package:planetxt/screens/note_reader_view.dart';
import 'package:planetxt/screens/plain_note_view.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/widgets/note_editor.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late NoteFileProvider provider;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_folder_notes_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    final notes = Directory('${root.path}/notes')..createSync();
    Directory('${notes.path}/Travail/2026').createSync(recursive: true);
    File('${notes.path}/Courses.md').writeAsStringSync('- [ ] lait');
    File('${notes.path}/Travail/Reunion.md')
        .writeAsStringSync('# Ordre du jour\n\n- budget **revu**');
    File('${notes.path}/Travail/2026/Bilan.md')
        .writeAsStringSync('bilan de l’annee');
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    provider = NoteFileProvider();
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<void> pumpFolder(WidgetTester tester, String folder) async {
    await tester.runAsync(() => provider.loadNoteFiles());
    await tester.pumpWidget(MultiProvider(
      providers: [ChangeNotifierProvider<NoteFileProvider>.value(value: provider)],
      child: MaterialApp(home: FolderNotesView(folder: folder)),
    ));
    await tester.pumpAndSettle();
  }

  File noteFile(String name) => File('${tempDir.path}/Org/notes/$name');

  /// Tap a row and let the real clock run until the note is open.
  ///
  /// Opening re-reads the file from disk, which is IO the test's fake clock
  /// cannot serve; the loop gives the real one turns until a route is up, the
  /// way [openOnRealClock] does for the notes list.
  Future<void> openNote(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    for (var turn = 0; turn < 40; turn++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 10));
      if (find.byType(NoteReaderView).evaluate().isNotEmpty ||
          find.byType(PlainNoteView).evaluate().isNotEmpty) {
        return;
      }
    }
  }

  /// What the reader was handed to render.
  String readMarkdown(WidgetTester tester) =>
      tester.widget<MarkdownBody>(find.byType(MarkdownBody)).data;

  testWidgets('the screen is named for the folder it was opened on',
      (tester) async {
    await pumpFolder(tester, 'Travail');

    expect(find.text('Travail'), findsOneWidget);
  });

  testWidgets('the notes of the folder are listed and the others are not',
      (tester) async {
    await pumpFolder(tester, 'Travail');

    expect(find.text('Reunion'), findsOneWidget);
    expect(find.text('Bilan'), findsOneWidget);
    expect(find.text('Courses'), findsNothing);
  });

  testWidgets('what stands in a folder two deep says where it stands',
      (tester) async {
    await pumpFolder(tester, 'Travail');

    // The screen's title names the folder the tile asked for, which is not the
    // folder `Bilan` is in; the row says the difference rather than leaving a
    // person to guess which 2026 they are reading.
    final row = tester.widget<ListTile>(
        find.ancestor(of: find.text('Bilan'), matching: find.byType(ListTile)));
    expect((row.subtitle! as Text).data, '2026');
  });

  testWidgets('the rows are in the order a person reads them',
      (tester) async {
    await pumpFolder(tester, 'Travail');

    final titles = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((row) => (row.title! as Text).data)
        .toList();
    expect(titles, ['Bilan', 'Reunion']);
  });

  testWidgets('a folder with nothing in it says so', (tester) async {
    await pumpFolder(tester, 'Jamais');

    expect(find.text('Nothing to read in this folder'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('a note opens to be read, with nothing to write it back with',
      (tester) async {
    await pumpFolder(tester, 'Travail');
    await openNote(tester, 'Reunion');

    expect(find.byType(NoteReaderView), findsOneWidget);
    // The whole promise of the screen: no editor, and so no field and no save
    // to look for and not find.
    expect(find.byType(NoteEditor), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(readMarkdown(tester), contains('# Ordre du jour'));
    expect(find.text('Reading. To change a note, open it from the notes list.'),
        findsOneWidget);
  });

  testWidgets('what is read is the file, not the list’s copy of it',
      (tester) async {
    await pumpFolder(tester, 'Travail');
    // A sync, or another program, wrote the note after the folder was scanned.
    noteFile('Travail/Reunion.md').writeAsStringSync('ecrit par un autre');

    await openNote(tester, 'Reunion');

    expect(readMarkdown(tester), 'ecrit par un autre');
  });

  testWidgets('a note that went away between the list and the tap is not opened',
      (tester) async {
    await pumpFolder(tester, 'Travail');
    noteFile('Travail/Reunion.md').deleteSync();

    await openNote(tester, 'Reunion');
    await tester.pumpAndSettle();

    expect(find.byType(NoteReaderView), findsNothing);
    expect(find.text('"Reunion" no longer exists'), findsOneWidget);
  });

  testWidgets('a plain file keeps its own reader, which has never written',
      (tester) async {
    File('${tempDir.path}/Org/planetxt/conf.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"notes": {"includeReadOnly": ["Travail/*.txt"]}}');
    noteFile('Travail/carte.txt').writeAsStringSync('le conseil\treuni');
    await pumpFolder(tester, 'Travail');

    await openNote(tester, 'carte.txt');

    expect(find.byType(PlainNoteView), findsOneWidget);
    expect(find.byType(NoteReaderView), findsNothing);
    // A tab is nothing to Flutter's layout, so the file's own columns are
    // kept by four spaces in a monospaced face.
    expect(
      find.byWidgetPredicate((w) =>
          w is SelectableText && w.data == 'le conseil    reuni'),
      findsOneWidget,
    );
  });
}
