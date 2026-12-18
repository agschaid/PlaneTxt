import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/services/file_store/file_store.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';

void main() {
  late Directory tempDir;
  late IoFileStore store;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_test_');
    store = IoFileStore(tempDir);
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  group('IoFileStore.write', () {
    test('creates the file with the given content', () async {
      await store.write('new.md', 'hello');
      expect(await File('${tempDir.path}/new.md').readAsString(), 'hello');
    });

    test('creates parent directories as needed', () async {
      await store.write('a/b/deep.md', 'nested');
      expect(
          await File('${tempDir.path}/a/b/deep.md').readAsString(), 'nested');
    });

    test('overwrites an existing file', () async {
      await store.write('existing.md', 'old');
      await store.write('existing.md', 'new content');
      expect(await File('${tempDir.path}/existing.md').readAsString(),
          'new content');
    });

    test('leaves no temp file behind', () async {
      await store.write('clean.md', 'data');
      expect(File('${tempDir.path}/clean.md.tmp').existsSync(), isFalse);
    });

    test('rejects paths escaping the root', () async {
      await expectLater(
          store.write('../escape.md', 'x'), throwsA(isA<ArgumentError>()));
    });
  });

  group('IoFileStore.read', () {
    test('returns null for a missing file', () async {
      expect(await store.read('nope.md'), isNull);
    });

    test('round-trips written content', () async {
      await store.write('roundtrip.md', 'contenu accentué é à ü');
      expect(await store.read('roundtrip.md'), 'contenu accentué é à ü');
    });

    test('throws instead of returning null for an unreadable file', () async {
      // Latin-1 "é": not valid UTF-8.
      File('${tempDir.path}/latin1.md').writeAsBytesSync([0x63, 0x61, 0xE9]);
      await expectLater(
        store.read('latin1.md'),
        throwsA(isA<FileOperationException>()),
      );
    });
  });

  group('IoFileStore.list', () {
    test('lists matching files with mtimes', () async {
      await store.write('dailies/20260713.md', 'today');
      await store.write('dailies/20260712.md', 'yesterday');
      await store.write('dailies/ignore.txt', 'nope');

      final entries = await store.list('dailies');
      final paths = entries.map((e) => e.relPath).toSet();
      expect(paths,
          {'dailies/20260713.md', 'dailies/20260712.md'});
      expect(entries.every((e) => e.modified != null), isTrue);
    });

    test('recursive listing includes subdirectories', () async {
      await store.write('notes/a.md', '1');
      await store.write('notes/sub/b.md', '2');

      final flat = await store.list('notes');
      expect(flat.map((e) => e.relPath).toSet(), {'notes/a.md'});

      final deep = await store.list('notes', recursive: true);
      expect(deep.map((e) => e.relPath).toSet(),
          {'notes/a.md', 'notes/sub/b.md'});
    });

    test('returns empty list for a missing directory', () async {
      expect(await store.list('absent'), isEmpty);
    });
  });

  group('IoFileStore misc', () {
    test('exists / modified / delete', () async {
      await store.write('x.md', 'x');
      expect(await store.exists('x.md'), isTrue);
      expect(await store.modified('x.md'), isNotNull);

      await store.delete('x.md');
      expect(await store.exists('x.md'), isFalse);
      expect(await store.modified('x.md'), isNull);
    });

    test('rename moves a file across directories', () async {
      await store.write('notes/old.md', 'content');
      await store.rename('notes/old.md', 'notes/sub/new.md');
      expect(await store.exists('notes/old.md'), isFalse);
      expect(await store.read('notes/sub/new.md'), 'content');
    });
  });

  group('normalizeRelPath', () {
    test('normalises separators and empty segments', () {
      expect(normalizeRelPath('a//b/./c.md'), 'a/b/c.md');
      expect(normalizeRelPath('/a/b.md/'), 'a/b.md');
      expect(normalizeRelPath(r'a\b.md'), 'a/b.md');
    });

    test('rejects parent-directory traversal', () {
      expect(() => normalizeRelPath('../x.md'), throwsArgumentError);
      expect(() => normalizeRelPath('a/../../x.md'), throwsArgumentError);
    });
  });

  group('dailies folder setting', () {
    test('normalises what the user typed', () {
      expect(StorageService.normalizeDailiesSubPath('notes/Dailies'),
          'notes/Dailies');
      expect(StorageService.normalizeDailiesSubPath(r' notes\Dailies/ '),
          'notes/Dailies');
      expect(StorageService.normalizeDailiesSubPath('./a//b/'), 'a/b');
    });

    test('an empty setting means the default folder', () {
      expect(StorageService.normalizeDailiesSubPath(''), isNull);
      expect(StorageService.normalizeDailiesSubPath('   '), isNull);
    });

    test('refuses folders that are not inside the storage root', () {
      expect(() => StorageService.normalizeDailiesSubPath('/etc'),
          throwsA(isA<FormatException>()));
      expect(() => StorageService.normalizeDailiesSubPath(r'C:\Windows'),
          throwsA(isA<FormatException>()));
      expect(() => StorageService.normalizeDailiesSubPath('../outside'),
          throwsA(isA<FormatException>()));
      expect(() => StorageService.normalizeDailiesSubPath('notes/../..'),
          throwsA(isA<FormatException>()));
      expect(() => StorageService.normalizeDailiesSubPath('.'),
          throwsA(isA<FormatException>()));
    });

    test('a configured folder gives the days their path, empty default', () {
      StorageService().useStoreForTesting(
          IoFileStore(Directory.systemTemp), Directory.systemTemp,
          dailiesSubPath: 'notes/Dailies');
      expect(StorageService().dailiesRelDir, 'notes/Dailies');
      expect(StorageService().dailyPath('20261011'),
          'notes/Dailies/20261011.md');

      // An unusable stored value falls back to the default, not a crash.
      StorageService().useStoreForTesting(
          IoFileStore(Directory.systemTemp), Directory.systemTemp,
          dailiesSubPath: '../escape');
      expect(StorageService().dailiesRelDir, 'dailies');
    });

    test('the backlog file follows the days, unless the folder names it', () {
      StorageService().useStoreForTesting(
          IoFileStore(Directory.systemTemp), Directory.systemTemp,
          dailiesSubPath: 'notes/Dailies');
      expect(
          StorageService().backlogRelPath, 'notes/Dailies/backlog.md');

      // Named by the folder, it goes where it is told - even out of the
      // days' folder, which costs the monitor's beat and is said so where
      // the setting is offered.
      StorageService().useStoreForTesting(
          IoFileStore(Directory.systemTemp), Directory.systemTemp,
          dailiesSubPath: 'notes/Dailies', backlogFile: 'Inbox.md');
      expect(StorageService().backlogRelPath, 'Inbox.md');

      // Unusable, as for the days' folder: the pile of lines is nowhere
      // near as important as the days, so the default answers and the odd
      // word is what gets logged.
      StorageService().useStoreForTesting(
          IoFileStore(Directory.systemTemp), Directory.systemTemp,
          backlogFile: '../escape');
      expect(StorageService().backlogRelPath, 'dailies/backlog.md');
    });

    test('the monitor hears a pile lying in the days\' folder itself', () {
      // What the beat watches is the days' folder, and a native watch answers
      // for the directory it was opened on: a file lying directly in it is
      // asked about when it moves, and one anywhere else only when a beat
      // runs for some other reason. The setting says which is which.
      expect(StorageService.isUnderWatch('dailies/backlog.md',
          dailiesRel: 'dailies'), isTrue);
      expect(StorageService.isUnderWatch('notes/Dailies/backlog.md',
          dailiesRel: 'notes/Dailies'), isTrue);
      expect(StorageService.isUnderWatch('Inbox.md', dailiesRel: 'dailies'),
          isFalse);
      expect(StorageService.isUnderWatch('notes/backlog.md',
          dailiesRel: 'dailies'), isFalse);
      expect(StorageService.isUnderWatch('dailies/inbox/old.md',
          dailiesRel: 'dailies'), isFalse,
          reason: 'a subfolder is past the directory the watch was opened on');
    });

    test('the pile as it stands knows whether it is heard', () {
      StorageService().useStoreForTesting(
          IoFileStore(Directory.systemTemp), Directory.systemTemp);
      expect(StorageService().backlogIsUnderWatch, isTrue,
          reason: 'the default sits with the days, where the beat passes');

      StorageService().useStoreForTesting(
          IoFileStore(Directory.systemTemp), Directory.systemTemp,
          backlogFile: 'Inbox.md');
      expect(StorageService().backlogIsUnderWatch, isFalse);
    });

    test('the backlog path a setting types follows one rule with the rest',
        () {
      expect(StorageService.normalizeBacklogFile(''), isNull);
      expect(StorageService.normalizeBacklogFile(r' notes\Inbox.md '),
          'notes/Inbox.md');
      expect(() => StorageService.normalizeBacklogFile('/etc/Inbox.md'),
          throwsA(isA<FormatException>()));
      expect(() => StorageService.normalizeBacklogFile('../Inbox.md'),
          throwsA(isA<FormatException>()));
    });
  });
}
