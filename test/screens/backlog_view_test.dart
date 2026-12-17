import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/screens/backlog_view.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/widgets/markdown_editor.dart';
import 'package:provider/provider.dart';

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
    await tester.pumpWidget(ChangeNotifierProvider<BacklogProvider>.value(
      value: provider,
      child: const MaterialApp(home: Scaffold(body: BacklogView())),
    ));
    await tester.pumpAndSettle();
  }

  void writePile(String content) => file.writeAsStringSync(content);

  /// Tap something whose action reads or writes the file, and wait for that
  /// real work to land: `pumpAndSettle` stops as soon as no frame is pending,
  /// and a file that has not answered yet is not a frame.
  Future<void> tapAndWait(WidgetTester tester, Finder target) =>
      tester.runAsync(() async {
        await tester.tap(target);
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();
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
      await tester.pumpAndSettle();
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
        file.readAsStringSync(), 'what was there\na thought with no day');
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
}
