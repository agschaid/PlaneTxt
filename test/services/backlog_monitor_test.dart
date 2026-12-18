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
    test('it counts the ideas, and lists the todos separately', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('one\n- [ ] two\n>> - [ ] three\n');
      await provider.refresh();
      expect(provider.ideaCount, 2);
      expect(provider.hasIdeas, isTrue);
      expect(provider.ideas.map((l) => l.text), ['one', '>> - [ ] three']);
      // A todo is actionable and has no day, which is a decision rather than a
      // thought nobody has looked at: counted nowhere, and shown all the same.
      expect(provider.todos.map((l) => l.text), ['- [ ] two']);

      await provider.save('- [ ] one\n');
      expect(provider.ideaCount, 0);
      expect(provider.hasIdeas, isFalse);
      expect(provider.error, isNull);
      provider.dispose();
    });

    test('a line piped in while the app is open reaches the dot', () async {
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.ideaCount, 0);
      // The beat has to have seen the file once before it can miss a change
      // to it, which is what a start does in the app.
      await FileMonitorService().checkBacklogFile();

      file.writeAsStringSync('a line piped in\n');
      advance();
      // The beat asks for the read itself, so this await is the dot's
      // refresh too.
      await FileMonitorService().checkBacklogFile();

      expect(provider.ideaCount, 1);
      provider.dispose();
    });

    test('promoting an idea falls the dot and keeps the line', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('call the plumber\n');
      await provider.refresh();
      expect(provider.ideaCount, 1);

      expect(await provider.markTodo(provider.ideas.single),
          BacklogEdit.written);
      expect(provider.ideaCount, 0);
      expect(provider.todos.map((l) => l.text), ['- [ ] call the plumber']);
      expect(file.readAsStringSync(), '- [ ] call the plumber\n');
      provider.dispose();
    });

    test('a line already marked, by this app or another, is left alone',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('- [ ] already a todo\n- & found a biography\n');
      await provider.refresh();

      // Two marks on one line mean nothing, and the `&` belongs to whoever
      // wrote it: an idea whose line carries a note's, a log's or an event's
      // mark stays an idea, and says that nothing happened.
      expect(await provider.markTodo(provider.todos.single),
          BacklogEdit.unchanged);
      expect(await provider.markTodo(provider.ideas.single),
          BacklogEdit.unchanged);
      expect(file.readAsStringSync(),
          '- [ ] already a todo\n- & found a biography\n');
      provider.dispose();
    });

    test('a hiding written over a todo leaves it an idea', () async {
      // The file may arrive from anywhere, `>>` marks included. Nothing hides
      // in this pile, so the line is an idea the dot counts rather than a
      // todo, and it is neither lost nor silent.
      final provider = BacklogProvider();
      file.writeAsStringSync('>> - [ ] not tonight\n');
      await provider.refresh();

      expect(provider.ideaCount, 1);
      expect(provider.todos, isEmpty);
      provider.dispose();
    });

    test('an edit the file would not change answers that nothing happened',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('a thought\n');
      await provider.refresh();

      expect(await provider.markTodo(provider.ideas.single),
          BacklogEdit.written);
      expect(await provider.markTodo(provider.todos.single),
          BacklogEdit.unchanged);
      expect(file.readAsStringSync(), '- [ ] a thought\n');
      provider.dispose();
    });

    test('a pile the app edits still ends where a shell can add to it',
        () async {
      // What the app writes, other programs append to: `>>` and `tee -a`
      // write after the last byte, so a file left without a final break
      // takes their line into its own last one. Both edits below start from
      // a file that has no break, which is what a shell's `echo -n` or an
      // editor that does not add one leaves behind.
      var provider = BacklogProvider();
      file.writeAsStringSync('keep\nthe last one');
      await provider.refresh();
      expect(await provider.markTodo(provider.ideas.last),
          BacklogEdit.written);
      expect(file.readAsStringSync(), 'keep\n- [ ] the last one\n');
      provider.dispose();

      provider = BacklogProvider();
      await provider.refresh();
      expect(await provider.remove(provider.todos.last), BacklogEdit.written);
      expect(file.readAsStringSync(), 'keep\n');
      provider.dispose();
    });

    test('a deleted line goes, and comes back where it stood', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('keep\ntoss\nkeep too\n');
      await provider.refresh();
      final tossed = provider.ideas[1];

      final block = provider.blockOf(tossed);
      expect(await provider.remove(tossed), BacklogEdit.written);
      expect(file.readAsStringSync(), 'keep\nkeep too\n');

      expect(await provider.restore(tossed, block), BacklogEdit.written);
      expect(file.readAsStringSync(), 'keep\ntoss\nkeep too\n');
      expect(provider.ideaCount, 3);

      // The Undo pressed twice, or after the line was put back by hand, does
      // not write the thought a second time.
      expect(await provider.restore(tossed, block), BacklogEdit.unchanged);
      expect(file.readAsStringSync(), 'keep\ntoss\nkeep too\n');
      provider.dispose();
    });

    test('an Undo lands the line a place away when the file moved under it',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('keep\ntoss\n');
      await provider.refresh();
      final tossed = provider.ideas[1];
      final block = provider.blockOf(tossed);
      expect(await provider.remove(tossed), BacklogEdit.written);

      // A line piped in since the delete, so the index the screen holds is no
      // longer the place the line had. It goes in where the remembered index
      // now is: a pile of thoughts rather than a database, and the line is
      // back word for word either way.
      file.writeAsStringSync('keep\nfirst from elsewhere\n');
      advance();
      await provider.refresh();

      expect(await provider.restore(tossed, block), BacklogEdit.written);
      expect(file.readAsStringSync(),
          'keep\ntoss\nfirst from elsewhere\n');
      expect(provider.ideaCount, 3);
      provider.dispose();
    });

    test('an edit the file refuses is said rather than hidden', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('first\nsecond\n');
      await provider.refresh();
      final second = provider.ideas.last;

      // Another hand - the Notes tab, a sync, a shell - writes first, and
      // the line the screen holds is now the first of two new ones.
      file.writeAsStringSync('a line from elsewhere\nand one more\n');
      advance();

      expect(await provider.remove(second), BacklogEdit.refused,
          reason: 'an index remembered before the write is not the line now');
      // The pile shown is the pile on disk, not the one the edit was meant
      // against.
      expect(provider.ideaCount, 2);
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
          'what was already there\na thought worth keeping\n',
          reason: 'the file keeps its final break: a shell appending with '
              '>> must not glue its line onto the app\'s');
      expect(provider.ideaCount, 2, reason: 'the dot cannot lag the keyboard');
      provider.dispose();
    });

    test('a first line in a folder that never met a backlog is written',
        () async {
      file.deleteSync();
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.isEmpty, isTrue);

      await provider.append('the first thing with no day');
      expect(file.readAsStringSync(), 'the first thing with no day\n');
      expect(provider.ideaCount, 1);
      provider.dispose();
    });

    test('a folder with no backlog is empty rather than broken', () async {
      file.deleteSync();
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.ideaCount, 0);
      expect(provider.isRead, isTrue);
      expect(provider.error, isNull);
      expect(provider.content, isEmpty);
      provider.dispose();
    });

    test('an idea holds its line, a todo holds what is written under it',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('a thought\n  written under it\n'
          '- [ ] call the plumber\n    the number is in the drawer\n'
          '    and she takes cash\n');
      await provider.refresh();

      // The line under an idea is an idea of its own - the rule says so - so
      // there is no body to take with an idea.
      expect(provider.blockOf(provider.ideas.first), ['a thought']);
      expect(provider.blockOf(provider.todos.single), [
        '- [ ] call the plumber',
        '    the number is in the drawer',
        '    and she takes cash',
      ]);
      provider.dispose();
    });

    test('a todo taken out takes its body, and the Undo brings both back',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('- [ ] call the plumber\n'
          '    the number is in the drawer\n'
          'a thought\n');
      await provider.refresh();
      final todo = provider.todos.single;
      final block = provider.blockOf(todo);

      expect(await provider.remove(todo), BacklogEdit.written);
      // The body went with the todo. Left behind, its two lines would be ideas
      // - the rule says a body is only ever a body under a todo - so deleting
      // one todo would have bred two things to nag about.
      expect(file.readAsStringSync(), 'a thought\n');
      expect(provider.ideaCount, 1);

      expect(await provider.restore(todo, block), BacklogEdit.written);
      expect(file.readAsStringSync(),
          '- [ ] call the plumber\n    the number is in the drawer\n'
          'a thought\n');
      expect(provider.ideaCount, 1);
      expect(provider.todoOf(todo)!.text, 'call the plumber');
      expect(provider.todoOf(todo)!.description, 'the number is in the drawer');
      provider.dispose();
    });

    test('an idea answers that it is no todo a day could hold', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('a thought\n- [ ] call the plumber\n');
      await provider.refresh();

      expect(provider.todoOf(provider.ideas.single), isNull);
      expect(provider.todoOf(provider.todos.single), isNotNull);
      provider.dispose();
    });

    test('a block the file grew a line under is not taken out', () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('- [ ] call the plumber\n');
      await provider.refresh();
      final todo = provider.todos.single;
      final block = provider.blockOf(todo);

      // A paragraph written under the todo - by hand, or piped in under it -
      // since the row was read. The screen holds one line's block and the file
      // holds two; taking the remembered block would drop what was added, so
      // the whole thing is refused and the pile is shown as it stands.
      file.writeAsStringSync('- [ ] call the plumber\n    and take the trash\n');
      advance();

      expect(await provider.remove(todo), BacklogEdit.refused);
      expect(file.readAsStringSync(),
          '- [ ] call the plumber\n    and take the trash\n');
      expect(provider.blockOf(provider.todos.single),
          hasLength(2), reason: 'the screen is shown the block that is there');
      expect(block, hasLength(1));
      provider.dispose();
    });
  });
}
