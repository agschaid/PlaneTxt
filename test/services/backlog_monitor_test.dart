import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory root;
  late File file;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_monitor_');
    root = Directory('${tempDir.path}/Org')..createSync();
    StorageService().useStoreForTesting(
        IoFileStore(root), Directory('${tempDir.path}/private')..createSync());
    file = File('${root.path}/dailies/backlog.md')
      ..createSync(recursive: true);
    // The service is one instance for the whole app, so what it saw of the
    // last test's file is forgotten before this one's is asked about.
    FileMonitorService().forgetBacklogSighting();
  });

  tearDown(() {
    FileMonitorService().onBacklogChanged = null;
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// A time a beat later than the file's, so a write is a different moment
  /// even where a clock only keeps milliseconds.
  void advance() {
    final next = file.lastModifiedSync().add(const Duration(seconds: 3));
    file.setLastModifiedSync(next);
  }

  group('the monitor\'s beat on the backlog file', () {
    test('the first look only records what it found', () async {
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };
      file.writeAsStringSync('a line piped in\n');

      await FileMonitorService().checkBacklogFile();
      expect(beats, 0, reason: 'a start is not a write');

      await FileMonitorService().checkBacklogFile();
      expect(beats, 0, reason: 'nothing moved between the two beats');
    });

    test('a line an outside program piped in is a change', () async {
      await FileMonitorService().checkBacklogFile();
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };

      file.writeAsStringSync('a line piped in\n');
      advance();
      await FileMonitorService().checkBacklogFile();
      expect(beats, 1);

      // A file that has not moved since costs no refresh of the dot.
      await FileMonitorService().checkBacklogFile();
      expect(beats, 1);
    });

    test('a pile taken away entirely is a change too', () async {
      file.writeAsStringSync('all dealt with\n');
      await FileMonitorService().checkBacklogFile();
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };

      file.deleteSync();
      await FileMonitorService().checkBacklogFile();
      expect(beats, 1);
    });

    test('a file that is nowhere, and was nowhere, is quiet', () async {
      file.deleteSync();
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };

      await FileMonitorService().checkBacklogFile();
      await FileMonitorService().checkBacklogFile();
      expect(beats, 0);
    });
  });

  group('the dot\'s provider', () {
    test('it counts what waits, and lists what the rule is quiet about',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('one\n- [ ] two\n>> - [ ] three\n');
      await provider.refresh();
      expect(provider.waitingCount, 1);
      expect(provider.hasWaiting, isTrue);
      expect(provider.aside.map((l) => l.text), ['>> - [ ] three']);
      // A todo is dealt with, and still a line someone wrote down: the tab
      // shows it rather than letting a mark make it disappear.
      expect(provider.todos.map((l) => l.text), ['- [ ] two']);

      await provider.save('- [ ] one\n');
      expect(provider.waitingCount, 0);
      expect(provider.hasWaiting, isFalse);
      expect(provider.error, isNull);
      provider.dispose();
    });

    test('a line piped in while the app is open reaches the dot', () async {
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.waitingCount, 0);
      // The beat has to have seen the file once before it can miss a change
      // to it, which is what a start does in the app.
      await FileMonitorService().checkBacklogFile();

      file.writeAsStringSync('a line piped in\n');
      advance();
      // The beat asks for the read itself, so this await is the dot's
      // refresh too.
      await FileMonitorService().checkBacklogFile();

      expect(provider.waitingCount, 1);
      provider.dispose();
    });

    test('marking a piped line a todo falls the dot and keeps the line',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('call the plumber\n');
      await provider.refresh();
      expect(provider.waitingCount, 1);

      expect(await provider.markTodo(provider.waiting.single),
          BacklogEdit.written);
      expect(provider.waitingCount, 0);
      expect(provider.todos.map((l) => l.text), ['- [ ] call the plumber']);
      expect(file.readAsStringSync(), '- [ ] call the plumber\n');
      provider.dispose();
    });

    test('a line put aside stops waiting, is still shown, and comes back',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('a thought I am not ready for\n');
      await provider.refresh();

      expect(await provider.putAside(provider.waiting.single),
          BacklogEdit.written);
      expect(provider.waitingCount, 0);
      expect(provider.aside.map((l) => l.text),
          ['>> - [ ] a thought I am not ready for']);
      expect(provider.todos, isEmpty,
          reason: 'behind the > it is hidden, not a todo the day shows');

      // The hiding and the checkbox it brought with it come off together:
      // what the menu promises is the rule's answer, and the line is back in
      // the pile nagging, its words untouched.
      expect(await provider.letWait(provider.aside.single),
          BacklogEdit.written);
      expect(provider.waitingCount, 1);
      expect(provider.aside, isEmpty);
      expect(file.readAsStringSync(), '- a thought I am not ready for\n');
      provider.dispose();
    });

    test('an edit the file would not change answers that nothing happened',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('- [ ] already a todo\n');
      await provider.refresh();

      expect(await provider.markTodo(provider.todos.single),
          BacklogEdit.unchanged);
      expect(file.readAsStringSync(), '- [ ] already a todo\n');
      provider.dispose();
    });

    test('a line the file no longer holds stops the edit rather than '
        'moving it', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('first\nsecond\n');
      await provider.refresh();
      final second = provider.waiting.last;

      // Another hand - the Notes tab, a sync, a shell - writes first, and
      // the line the screen holds is now the first of two new ones.
      file.writeAsStringSync('a line from elsewhere\nand one more\n');
      advance();

      expect(await provider.remove(second), BacklogEdit.refused,
          reason: 'an index remembered before the write is not the line now');
      // The pile shown is the pile on disk, not the one the edit was meant
      // against.
      expect(provider.waitingCount, 2);
      expect(provider.content, contains('a line from elsewhere'));
      expect(file.readAsStringSync(), 'a line from elsewhere\nand one more\n');
      provider.dispose();
    });

    test('a quick note with no day joins the pile, and the dot', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('what was already there\n');
      await provider.refresh();

      await provider.append('a thought worth keeping');
      expect(file.readAsStringSync(),
          'what was already there\na thought worth keeping');
      expect(provider.waitingCount, 2,
          reason: 'the dot cannot lag the keyboard');
      provider.dispose();
    });

    test('a first line in a folder that never met a backlog is written',
        () async {
      file.deleteSync();
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.isEmpty, isTrue);

      await provider.append('the first thing with no day');
      expect(file.readAsStringSync(), 'the first thing with no day');
      expect(provider.waitingCount, 1);
      provider.dispose();
    });

    test('a folder with no backlog is empty rather than broken', () async {
      file.deleteSync();
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.waitingCount, 0);
      expect(provider.isRead, isTrue);
      expect(provider.error, isNull);
      expect(provider.content, isEmpty);
      provider.dispose();
    });
  });
}
