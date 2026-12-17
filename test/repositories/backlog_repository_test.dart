import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/repositories/backlog_repository.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  late Directory tempDir;
  late BacklogRepository repository;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_backlog_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    repository = BacklogRepository(StorageService());
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// Where a write of the default path lands on disk.
  File onDisk(String relPath) => File('${tempDir.path}/Org/$relPath');

  group('BacklogRepository.read', () {
    test('a folder that never met a backlog answers that there is none',
        () async {
      expect(await repository.read(), isNull);
      expect(repository.path, 'dailies/backlog.md');
    });

    test('the file is read whole, with the time it last changed', () async {
      await repository.write('one\n- [ ] two\n');
      final read = await repository.read();
      expect(read!.content, 'one\n- [ ] two\n');
      expect(read.modified, isNotNull);
      expect(read.reading.ideas.map((w) => w.text), ['one']);
    });

    test('what the read answers is what the dot counts', () async {
      await repository.write('one\n\n# chapter\n- [ ] two\n>> - [ ] three\n');
      final reading = (await repository.read())!.reading;
      // The header is structure, `- [ ] two` is a todo with no day, and the
      // two lines left are ideas - the hidden-looking one exactly like the
      // plain one, since nothing hides in this pile.
      expect(reading.ideas.map((w) => w.line), [0, 4]);
      expect(reading.todos.length, 1);
    });

    test('the pile follows the folder that names it', () async {
      StorageService().useStoreForTesting(
          IoFileStore(Directory('${tempDir.path}/Org')),
          Directory('${tempDir.path}/private'),
          backlogFile: 'Inbox.md');
      final named = BacklogRepository(StorageService());
      expect(named.path, 'Inbox.md');
      await named.write('a line');
      expect(onDisk('Inbox.md').readAsStringSync(), 'a line');
      // Nothing was written where the default would have put it, so the
      // word in the folder is the whole say in the matter.
      expect(onDisk('dailies/backlog.md').existsSync(), isFalse);
    });
  });

  group('BacklogRepository.write', () {
    test('a first line gives the folder its backlog, and the parent too',
        () async {
      await repository.write('Call the plumber\n');
      expect(onDisk('dailies/backlog.md').readAsStringSync(),
          'Call the plumber\n');
    });

    test('a save refuses to overwrite what another hand wrote', () async {
      await repository.write('v1\n');
      onDisk('dailies/backlog.md').writeAsStringSync('piped in by a tool\n');

      // The piped line is worth more than the edit that would erase it.
      await expectLater(
        repository.write('mine\n', expected: const ExpectedContent('v1\n')),
        throwsA(isA<FileConflictException>()),
      );
      expect(onDisk('dailies/backlog.md').readAsStringSync(),
          'piped in by a tool\n');
    });

    test('the refusal carries what is now on disk', () async {
      await repository.write('v1\n');
      onDisk('dailies/backlog.md').writeAsStringSync('piped in\n');
      try {
        await repository.write('mine\n',
            expected: const ExpectedContent('v1\n'));
        fail('the write should have been refused');
      } on FileConflictException catch (e) {
        expect(e.diskContent, 'piped in\n');
      }
    });

    test('the same tick of a coarse clock does not hide a foreign write',
        () async {
      await repository.write('v1\n');
      final ourWrite = onDisk('dailies/backlog.md').lastModifiedSync();
      onDisk('dailies/backlog.md')
        ..writeAsStringSync('same tick')
        ..setLastModifiedSync(ourWrite);
      await expectLater(
        repository.write('mine\n', expected: const ExpectedContent('v1\n')),
        throwsA(isA<FileConflictException>()),
      );
    });

    test('the line a person meant to write stands, unchanged', () async {
      const file = 'one\n\n# chapter\n- [ ] two\n    its own line\n';
      await repository.write(file);
      expect(onDisk('dailies/backlog.md').readAsStringSync(), file);
      expect((await repository.read())!.content, file);
    });
  });
}
