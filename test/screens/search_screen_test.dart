import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/search_screen.dart';
import 'package:planetxt/widgets/backlog_editor.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late DailyFileProvider dailies;
  late NoteFileProvider notes;
  late BacklogProvider backlog;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_search_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    Directory('${root.path}/dailies').createSync();
    Directory('${root.path}/notes').createSync();
    File('${root.path}/dailies/20261010.md')
        .writeAsStringSync('- @09:00 Réunion budget');
    File('${root.path}/notes/Budget.md').writeAsStringSync('2027');
    File('${root.path}/dailies/backlog.md')
        .writeAsStringSync('first\nbook the tickets\n');
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    // The settings the search's doors read - among them which program opens a
    // file - are read from the device, as they are in the app.
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    dailies = DailyFileProvider();
    notes = NoteFileProvider();
    backlog = BacklogProvider();
  });

  tearDown(() {
    dailies.dispose();
    notes.dispose();
    backlog.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('finds days and notes, and opens a day in the calendar',
      (tester) async {
    await tester.runAsync(() async {
      await dailies.loadDailyFiles();
      await notes.loadNoteFiles();
      await backlog.refresh();
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: dailies),
        ChangeNotifierProvider.value(value: notes),
        ChangeNotifierProvider.value(value: backlog),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen())),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'budget');
    await tester.pump();
    expect(find.text('Sat 10 Oct 2026'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);

    await tester.tap(find.text('Sat 10 Oct 2026'));
    await tester.pumpAndSettle();
    expect(dailies.selectedDate, '20261010');
    expect(find.byType(SearchScreen), findsNothing);
  });

  testWidgets('a backlog hit says it is the backlog, and opens on its line',
      (tester) async {
    await tester.runAsync(() async {
      await dailies.loadDailyFiles();
      await notes.loadNoteFiles();
      await backlog.refresh();
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: dailies),
        ChangeNotifierProvider.value(value: notes),
        ChangeNotifierProvider.value(value: backlog),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen())),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'tickets');
    await tester.pump();

    // Named for what it is. The pile is one file rather than a shelf of them,
    // so a date or a note's name would say where the words are and not what
    // they are waiting in.
    expect(find.text('Backlog'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Backlog'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
    });

    // The whole file - which is what the pile is - brought to the line the
    // search means, rather than to its top.
    expect(find.byType(BacklogEditor), findsOneWidget);
    final field = tester
        .widget<TextField>(find.descendant(
            of: find.byType(BacklogEditor), matching: find.byType(TextField)))
        .controller!;
    expect(field.text, 'first\nbook the tickets\n');
    expect(field.selection.baseOffset, 'first\n'.length);
  });
}
