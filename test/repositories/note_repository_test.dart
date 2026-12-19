import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/repositories/note_repository.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/search.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  late Directory tempDir;
  late NoteRepository repository;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_notes_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    repository = NoteRepository(StorageService());
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  File noteFile(String relPath) => File('${tempDir.path}/Org/notes/$relPath');

  group('NoteRepository.createNew', () {
    test('creates the note when the name is free', () async {
      final created = await repository.createNew('Groceries.md', '');
      expect(created.relativePath, 'Groceries.md');
      expect(noteFile('Groceries.md').existsSync(), isTrue);
    });

    test('refuses to overwrite an existing note', () async {
      await repository.create('Groceries.md', '- [ ] milk\n- [ ] eggs');

      await expectLater(
        repository.createNew('Groceries.md', ''),
        throwsA(isA<FileAlreadyExistsException>()),
      );
      expect(noteFile('Groceries.md').readAsStringSync(),
          '- [ ] milk\n- [ ] eggs');
    });

    test('detects the collision without the .md extension', () async {
      await repository.create('work/Plan.md', 'keep me');

      await expectLater(
        repository.createNew('work/Plan', ''),
        throwsA(isA<FileAlreadyExistsException>()),
      );
      expect(noteFile('work/Plan.md').readAsStringSync(), 'keep me');
    });
  });

  group('NoteRepository conflict detection', () {
    test('loadByRelativePath returns what is on disk', () async {
      await repository.create('Plan.md', 'v1');
      noteFile('Plan.md').writeAsStringSync('edited elsewhere');

      final fresh = await repository.loadByRelativePath('Plan.md');
      expect(fresh!.content, 'edited elsewhere');
      expect(await repository.loadByRelativePath('Missing.md'), isNull);
    });

    test('a save refuses to overwrite an external change', () async {
      await repository.create('Plan.md', 'v1');
      noteFile('Plan.md').writeAsStringSync('edited elsewhere');

      await expectLater(
        repository.create('Plan.md', 'mine',
            expected: const ExpectedContent('v1')),
        throwsA(isA<FileConflictException>()),
      );
      expect(noteFile('Plan.md').readAsStringSync(), 'edited elsewhere');
    });

    test('a change in the same mtime tick as our write is caught', () async {
      await repository.create('Plan.md', 'v1');
      final ourWrite = noteFile('Plan.md').lastModifiedSync();
      noteFile('Plan.md')
        ..writeAsStringSync('same tick')
        ..setLastModifiedSync(ourWrite);

      await expectLater(
        repository.create('Plan.md', 'mine',
            expected: const ExpectedContent('v1')),
        throwsA(isA<FileConflictException>()),
      );
    });
  });
  group('NoteRepository archives', () {
    File archived(String relPath) =>
        File('${tempDir.path}/Org/archives/$relPath');

    test('moves a note to archives/, keeping its folder', () async {
      final note = await repository.create('work/Plan.md', 'keep me');

      final target = await repository.archive(note);

      expect(target, 'archives/work/Plan.md');
      expect(noteFile('work/Plan.md').existsSync(), isFalse);
      expect(archived('work/Plan.md').readAsStringSync(), 'keep me');
    });

    test('numbers a name already taken in the archives', () async {
      archived('Plan.md')
        ..createSync(recursive: true)
        ..writeAsStringSync('older');
      final note = await repository.create('Plan.md', 'newer');

      expect(await repository.archive(note), 'archives/Plan (2).md');
      expect(archived('Plan.md').readAsStringSync(), 'older');
    });

    test('brings an archived note back', () async {
      final note = await repository.create('Plan.md', 'keep me');
      final target = await repository.archive(note);

      final restored = await repository.unarchive(target, 'Plan.md');

      expect(restored!.content, 'keep me');
      expect(noteFile('Plan.md').readAsStringSync(), 'keep me');
      expect(archived('Plan.md').existsSync(), isFalse);
    });
  });
  group('dailies living inside the notes', () {
    test('the notes list takes in a nested day', () async {
      noteFile('Dailies/20261011.md')
        ..createSync(recursive: true)
        ..writeAsStringSync('# \u2705 Todos\n- [ ] nested plan');

      final notes = await repository.loadAll();
      expect(notes.map((n) => n.relativePath), contains('Dailies/20261011.md'));

      // The notes side searches it: the day answers to a text query too.
      final hits = searchAll('nested', dailies: const [], notes: notes);
      expect(hits, hasLength(1));
      expect(hits.single.note?.relativePath, 'Dailies/20261011.md');
      expect(hits.single.lines, ['- [ ] nested plan']);
    });

    test('a day the dailies side also lists is hit as both', () async {
      noteFile('Dailies/20261011.md')
        ..createSync(recursive: true)
        ..writeAsStringSync('- [ ] nested plan');
      final notes = await repository.loadAll();
      final asDay = DailyFile(
          path: 'notes/Dailies/20261011.md',
          date: '20261011',
          content: '- [ ] nested plan');

      final hits = searchAll('nested', dailies: [asDay], notes: notes);
      expect(hits.where((h) => h.date != null), hasLength(1));
      expect(hits.where((h) => h.note != null), hasLength(1));
    });
  });

  group('plain text files the folder asks for', () {
    void writeInclude(List<String> patterns) =>
        File('${tempDir.path}/Org/planetxt/conf.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(jsonEncode({
            'notes': {'includeReadOnly': patterns},
          }));
    void write(String relPath, String content) =>
        noteFile(relPath)
          ..createSync(recursive: true)
          ..writeAsStringSync(content);

    test('a folder asking for nothing reads Markdown alone', () async {
      write('idea.txt', 'a loose thought');
      write('a.md', 'a note');

      final notes = await repository.loadAll();
      expect(notes.map((n) => n.relativePath), ['a.md']);
    });

    test('an asked-for .txt joins the notes and the search, read-only', () async {
      writeInclude(['*.txt']);
      write('old/1998.txt', 'the council called');

      final notes = await repository.loadAll();
      final txt = notes.singleWhere((n) => n.relativePath == 'old/1998.txt');
      expect(txt.plain, isTrue);
      // Named as the folder names it - extension kept, nothing prettified.
      expect(txt.displayName, '1998.txt');

      final hits = searchAll('council', dailies: const [], notes: notes);
      expect(hits.single.note?.relativePath, 'old/1998.txt');
      expect(hits.single.lines, ['the council called']);
    });

    test('an asked-for folder takes in its files, however deep', () async {
      writeInclude(['mindmaps/']);
      write('mindmaps/quarter plan', 'roadmap\tQ1');
      write('mindmaps/deep/nested', 'buried');

      final notes = await repository.loadAll();
      final plain = notes.where((n) => n.plain).map((n) => n.relativePath);
      expect(plain, containsAll(['mindmaps/quarter plan',
        'mindmaps/deep/nested']));
    });

    test('every dot-path stays out, Markdown or not', () async {
      writeInclude(['*.txt']);
      write('a.txt', 'kept');
      write('.hidden.txt', 'not this');
      write('.config/note.md', 'not this either');
      write('.swp.md', 'an editor swap, hidden like the rest');

      final notes = await repository.loadAll();
      expect(notes.map((n) => n.relativePath), ['a.txt']);
    });

    test('a binary the pattern swept up is skipped, not garbled', () async {
      writeInclude(['mindmaps/']);
      noteFile('mindmaps/blob.mm')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0x50, 0x4b, 0x03, 0x04, 0, 0x01, 0, 0]);

      final notes = await repository.loadAll();
      expect(notes.where((n) => n.plain), isEmpty);
    });

    test('an over-large text file is not read into the notes', () async {
      writeInclude(['huge.txt']);
      noteFile('huge.txt')
        ..createSync(recursive: true)
        ..writeAsStringSync('x' * (NoteRepository.maxPlainBytes + 1));

      final notes = await repository.loadAll();
      expect(notes.where((n) => n.plain), isEmpty);
    });

    test('an old Latin-1 file is read, not dropped for its accents', () async {
      writeInclude(['cafe.txt']);
      // "café" in Latin-1: a lone 0xE9, which is not valid UTF-8.
      noteFile('cafe.txt')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0x63, 0x61, 0x66, 0xe9]);

      final notes = await repository.loadAll();
      expect(notes.single.content, 'caf\u00e9');
    });

    test('a plain note is never written into, whatever else is done to it',
        () async {
      writeInclude(['a.txt']);
      write('a.txt', 'read me only');
      final plain = (await repository.loadAll())
          .singleWhere((n) => n.relativePath == 'a.txt');

      await expectLater(repository.save(plain), throwsA(isA<ArgumentError>()));
      expect(noteFile('a.txt').readAsStringSync(), 'read me only');
    });

    test('a plain note is named, moved away and deleted like any file',
        () async {
      writeInclude(['*.txt']);
      write('old/a.txt', 'read me only');
      final plain = (await repository.loadAll())
          .singleWhere((n) => n.relativePath == 'old/a.txt');

      // The extension is part of the name the file is looked up by, so a
      // rename keeps it: no `.md` is added to a folder's own text file. The
      // path a rename is given is from the notes folder, as ever.
      final renamed = await repository.rename(plain, 'old/b.txt');
      expect(renamed.relativePath, 'old/b.txt');
      expect(renamed.plain, isTrue);
      expect(noteFile('old/b.txt').readAsStringSync(), 'read me only');
      expect(noteFile('old/a.txt').existsSync(), isFalse);

      // Archiving keeps the file's kind and its subfolder alike.
      final archived = await repository.archive(renamed);
      expect(archived, 'archives/old/b.txt');
      expect(File('${tempDir.path}/Org/archives/old/b.txt').readAsStringSync(),
          'read me only');

      // Undoing that puts it back where it came from, and then it goes.
      final back = await repository.unarchive(archived, 'old/b.txt');
      expect(back?.relativePath, 'old/b.txt');
      expect(noteFile('old/b.txt').readAsStringSync(), 'read me only');

      await repository.delete(back!);
      expect(noteFile('old/b.txt').existsSync(), isFalse);
    });

    test('a text file keeps a name of its own kind when renamed', () async {
      writeInclude(['a.txt']);
      write('a.txt', 'read me only');
      final plain = (await repository.loadAll())
          .singleWhere((n) => n.relativePath == 'a.txt');

      // Markdown is read in a strict batch, which one Latin-1 dump would take
      // the whole list down with: a file the folder only reads is not made
      // into the app's own note by naming it.
      await expectLater(
          repository.rename(plain, 'a.md'), throwsA(isA<ArgumentError>()));
      expect(noteFile('a.txt').readAsStringSync(), 'read me only');

      // Within its own kind, anything goes - even a name no pattern asks for.
      final renamed = await repository.rename(plain, 'a.text');
      expect(renamed.relativePath, 'a.text');
      expect(renamed.plain, isTrue);
    });

    test('renamed past every pattern, the file stays and the list drops it',
        () async {
      writeInclude(['*.txt']);
      write('a.txt', 'read me only');
      final plain = (await repository.loadAll())
          .singleWhere((n) => n.relativePath == 'a.txt');
      expect(repository.folderAsksFor('a.txt'), isTrue);

      final renamed = await repository.rename(plain, 'a.backup');

      expect(renamed.relativePath, 'a.backup');
      expect(repository.folderAsksFor('a.backup'), isFalse);
      expect(await repository.loadAll(), isEmpty);
      // Nothing is lost by leaving the list: it is on disk, named what was
      // typed, and the app never had a claim on the name.
      expect(noteFile('a.backup').readAsStringSync(), 'read me only');
    });

    test('Markdown is untouched by any of this', () async {
      writeInclude(['*.txt']);
      await repository.create('Plan.md', 'still mine to edit');
      final md = (await repository.loadAll())
          .singleWhere((n) => n.relativePath == 'Plan.md');
      expect(md.plain, isFalse);
      await repository.save(md.copyWith(content: 'edited fine'));
      expect(noteFile('Plan.md').readAsStringSync(), 'edited fine');
    });
  });

  group('NoteRepository with an unreadable note', () {
    // Latin-1 "Réunion": the "é" byte is not valid UTF-8. A note of some other
    // program's making, or of a sync peer's: Markdown by its name, and bytes
    // the strict Markdown reader has no way with.
    const latin1Bytes = [0x52, 0xE9, 0x75, 0x6E, 0x69, 0x6F, 0x6E];

    void writeBytes(String relPath, List<int> bytes) =>
        noteFile(relPath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes);

    test('loadAll still loads the readable notes', () async {
      noteFile('Plan.md')
        ..createSync(recursive: true)
        ..writeAsStringSync('readable');
      writeBytes('Réunion.md', latin1Bytes);

      final notes = await repository.loadAll();

      // The bulk read that chokes falls back to reading one file at a time, so
      // the bad note misses from the list and takes nothing down with it.
      expect(notes.map((n) => n.relativePath), ['Plan.md']);
      expect(noteFile('Réunion.md').readAsBytesSync(), latin1Bytes);
    });

    test('reading one such note throws rather than saying it is missing',
        () async {
      writeBytes('Réunion.md', latin1Bytes);

      // "Missing" would start an editor from an empty note and write it over
      // the bytes on the first save. An error leaves the file alone.
      await expectLater(
          repository.loadByRelativePath('Réunion.md'), throwsA(anything));
      expect(noteFile('Réunion.md').readAsBytesSync(), latin1Bytes);
    });
  });

  group('what a folder says about spaces in a name', () {
    void folderSpeaks(Map<String, Object?> notes) =>
        File('${tempDir.path}/Org/planetxt/conf.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(jsonEncode({'notes': notes}));
    void write(String relPath, [String content = 'x']) => noteFile(relPath)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

    test('a folder that says nothing crosses a stem as it always has',
        () async {
      write('project-plan.md');
      write('winter_plans.md');

      final notes = await repository.loadAll();
      expect(notes.map((n) => n.displayName),
          containsAll(['project plan', 'winter plans']));
      // And the words to write a name with are the app's own habit.
      final naming = await repository.refreshNaming();
      expect(naming.fileBaseOf('winter plans'), 'winter_plans');
    });

    test('a folder read as written names its files as they stand, cache too',
        () async {
      folderSpeaks({
        'spaceInNameSubstitution': {
          'reading': <String>[],
          'writing': ' '
        }
      });
      write('Winter_Plan.md');

      expect((await repository.loadAll()).single.displayName, 'Winter_Plan');

      // A reader finding only the cache file, which holds no crossing of its
      // own: were the names read from the cache alone, this note would be
      // prettified back to *Winter Plan* by a folder that asked not to be.
      final again = NoteRepository(StorageService());
      expect((await again.loadAll()).single.displayName, 'Winter_Plan');
    });

    test('what the folder says is read before a name is written, not at some '
        'later scan', () async {
      // The folder gains its words after the notes were listed - a Settings
      // edit on this device, or a sync carrying them from another.
      write('winter_plans.md');
      expect((await repository.loadAll()).single.displayName, 'winter plans');

      folderSpeaks({
        'spaceInNameSubstitution': {
          'reading': <String>[],
          'writing': ' '
        }
      });
      final naming = await repository.refreshNaming();
      expect(naming.fileBaseOf('winter plans'), 'winter plans');
      expect(naming.nameOf('winter_plans'), 'winter_plans');
    });

    test('a folder asking for nothing at all is understood as asking for '
        'nothing at all', () async {
      // `{}` is the folder speaking: a half left out is a half with nothing to
      // ask, not a half handed back to the app's habit.
      folderSpeaks({
        'spaceInNameSubstitution': <String, Object?>{}
      });
      final naming = await repository.refreshNaming();
      expect(naming.nameOf('a-b_c'), 'a-b_c');
      expect(naming.fileBaseOf('a b'), 'a b');
    });

    test('words that are no words leave the old crossing standing', () async {
      // A half-written or broken config is the folder saying nothing, which is
      // what every other reader of it makes of it too.
      write('winter_plans.md');
      File('${tempDir.path}/Org/planetxt/conf.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{"notes": {"spaceInNameSubstitution": "_"}}');

      final naming = await repository.refreshNaming();
      expect((await repository.loadAll()).single.displayName, 'winter plans');
      expect(naming.nameOf('winter_plans'), 'winter plans');
      expect(naming.fileBaseOf('winter plans'), 'winter_plans');
    });

    test('a note read through such words keeps its own name when renamed',
        () async {
      folderSpeaks({
        'spaceInNameSubstitution': {
          'reading': <String>[],
          'writing': ' '
        }
      });
      write('winter plans.md', 'keep me');
      final note = (await repository.loadAll()).single;

      // The folder's words travel with the note: a rename that rebuilds it
      // under a new path has still the same crossing to name it by.
      final renamed = await repository.rename(note, 'spring plans.md');
      expect(renamed.displayName, 'spring plans');
      expect(renamed.naming.nameOf('a_b'), 'a_b');
    });
  });
}
