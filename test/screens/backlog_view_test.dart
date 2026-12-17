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

  testWidgets('says what waits, and where the rest of the file went',
      (tester) async {
    writePile('book the train\n'
        'find a biography\n'
        '- [ ] already a todo\n'
        '>> - [ ] not tonight\n'
        '# a chapter\n');
    await pumpBacklog(tester);

    expect(find.text('Backlog'), findsOneWidget);
    expect(find.text('2 lines are waiting'), findsOneWidget);
    expect(find.text('book the train'), findsOneWidget);
    expect(find.text('find a biography'), findsOneWidget);
    // The two lists the rule is quiet about are on the screen all the same:
    // a line the tab marks moves down rather than off.
    expect(find.text('Dealt with · 1'), findsOneWidget);
    expect(find.text('- [ ] already a todo'), findsOneWidget);
    expect(find.text('Put aside · 1'), findsOneWidget);
    expect(find.text('>> - [ ] not tonight'), findsOneWidget);
    // A header is structure, and a structure is not a line to deal with.
    expect(find.text('# a chapter'), findsNothing);
  });

  testWidgets("a row's menu makes its line a todo, and the count falls",
      (tester) async {
    writePile('book the train\n');
    await pumpBacklog(tester);
    expect(find.text('1 line is waiting'), findsOneWidget);

    // The whole row opens the menu, so a line does not have to be aimed at.
    await tapAndWait(tester, find.text('book the train'));
    await tapAndWait(tester, find.text('Make it a todo'));

    expect(find.text('Nothing is waiting'), findsOneWidget);
    expect(find.text('Dealt with · 1'), findsOneWidget);
    expect(find.text('- [ ] book the train'), findsOneWidget);
    expect(file.readAsStringSync(), '- [ ] book the train\n');
  });

  testWidgets('a line put aside is seen without waiting, and waits again',
      (tester) async {
    writePile('a thought\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.text('a thought'));
    await tapAndWait(tester, find.text('Put it aside'));

    expect(find.text('Nothing is waiting'), findsOneWidget);
    expect(find.text('Put aside · 1'), findsOneWidget);
    // The mark is written into the file, not kept aside in memory: another
    // reader of the folder sees the same decision.
    expect(file.readAsStringSync(), '>> - [ ] a thought\n');

    await tapAndWait(tester, find.text('>> - [ ] a thought'));
    await tapAndWait(tester, find.text('Let it wait again'));

    expect(find.text('1 line is waiting'), findsOneWidget);
    expect(find.text('Put aside'), findsNothing);
    // The hiding and the checkbox it brought come off together: the promise
    // of the menu is the rule's answer, that this line waits again.
    expect(file.readAsStringSync(), '- a thought\n');
  });

  testWidgets('taking a line out asks first, then writes the file',
      (tester) async {
    writePile('gone\n-still here\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.text('gone'));
    await tapAndWait(tester, find.text('Take it out'));
    // A line written out of a file is the one action no mark is undoing, so
    // it is asked about before it happens.
    expect(find.text('Take this line out of the backlog?'), findsOneWidget);
    await tapAndWait(tester, find.text('Delete'));

    expect(find.text('gone'), findsNothing);
    expect(file.readAsStringSync(), '-still here\n');
  });

  testWidgets('a quick note joins the pile and the count at once',
      (tester) async {
    writePile('what was there\n');
    await pumpBacklog(tester);

    await tapAndWait(tester, find.byType(FloatingActionButton));
    await tester.enterText(find.byType(TextField), 'a thought with no day');
    await tapAndWait(tester, find.text('Save'));

    expect(file.readAsStringSync(),
        'what was there\na thought with no day');
    expect(find.text('2 lines are waiting'), findsOneWidget);
    expect(find.text('a thought with no day'), findsOneWidget);
  });

  testWidgets('an empty pile is said as an empty pile', (tester) async {
    await pumpBacklog(tester);

    expect(find.text('Nothing waits'), findsOneWidget);
    expect(find.text('Nothing is waiting'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('the file is one tap away, and its saves reach it',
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
