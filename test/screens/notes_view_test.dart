import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/screens/notes_view.dart';
import 'package:planetxt/screens/plain_note_view.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/widgets/note_list_item.dart';
import 'package:provider/provider.dart';

void main() {
  late Directory tempDir;
  late NoteFileProvider provider;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_notes_view_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    final notes = Directory('${root.path}/notes')..createSync();
    Directory('${notes.path}/Travail').createSync();
    File('${notes.path}/Courses.md').writeAsStringSync('- [ ] lait');
    File('${notes.path}/Travail/Réunion.md')
        .writeAsStringSync('ordre du jour');
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    provider = NoteFileProvider();
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<void> pumpNotes(WidgetTester tester) async {
    await tester.runAsync(() => provider.loadNoteFiles());
    await tester.pumpWidget(ChangeNotifierProvider<NoteFileProvider>.value(
      value: provider,
      child: const MaterialApp(home: Scaffold(body: NotesView())),
    ));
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
    // device.
    final context = tester.element(find.byType(NotesView));
    final note = provider.noteFiles
        .singleWhere((n) => n.relativePath == 'old notes.txt');
    await tester.runAsync(() => openNoteEditor(context, note));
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

  testWidgets('a plain note offers share, but no rename, archive or delete',
      (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    final menu = find.descendant(
      of: find.ancestor(
          of: find.text('old notes.txt'), matching: find.byType(NoteListItem)),
      matching: find.byIcon(Icons.more_vert),
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();

    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Rename'), findsNothing);
    expect(find.text('Archive'), findsNothing);
    expect(find.text('Delete'), findsNothing);
  });

  testWidgets('a Markdown note keeps its full menu', (tester) async {
    plantPlainNote();
    await pumpNotes(tester);

    final menu = find.descendant(
      of: find.ancestor(
          of: find.text('Courses'), matching: find.byType(NoteListItem)),
      matching: find.byIcon(Icons.more_vert),
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();

    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });
}
