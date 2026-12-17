import 'package:test/test.dart';

import 'package:planetxt_core/planetxt_core.dart';

void main() {
  group('a path as the folder says it', () {
    test('a path within the folder is the path', () {
      expect(StoragePath.normalize('backlog.md'), 'backlog.md');
      expect(StoragePath.normalize('notes/backlog.md'), 'notes/backlog.md');
      expect(StoragePath.normalize('dailies/inbox/queue.md'),
          'dailies/inbox/queue.md');
    });

    test('nothing said is nothing named', () {
      expect(StoragePath.normalize(''), isNull);
      expect(StoragePath.normalize('   '), isNull);
    });

    test('the slashes and dots a second way of writing brings along', () {
      expect(StoragePath.normalize('notes\\backlog.md'), 'notes/backlog.md');
      expect(StoragePath.normalize('notes//backlog.md'), 'notes/backlog.md');
      expect(StoragePath.normalize('./notes/./backlog.md'),
          'notes/backlog.md');
      expect(StoragePath.normalize('  notes/backlog.md  '),
          'notes/backlog.md');
    });

    test('a place outside the folder is refused, not guessed at', () {
      // A folder read on one device must not be steered by what a sync
      // tool carried into it.
      expect(() => StoragePath.normalize('/etc/passwd'),
          throwsA(isA<FormatException>()));
      expect(() => StoragePath.normalize('../elsewhere.md'),
          throwsA(isA<FormatException>()));
      expect(() => StoragePath.normalize('notes/../../elsewhere.md'),
          throwsA(isA<FormatException>()));
      expect(() => StoragePath.normalize(r'C:\Users\me\backlog.md'),
          throwsA(isA<FormatException>()));
    });

    test('a path of nothing but steps back is refused too', () {
      expect(() => StoragePath.normalize('.'),
          throwsA(isA<FormatException>()));
      expect(() => StoragePath.normalize('../'),
          throwsA(isA<FormatException>()));
    });

    test('a `..` that only passes through is still refused', () {
      // The rule is the shape rather than the arithmetic: `a/../b` names
      // the same place as `b`, and a folder that honoured it would have to
      // resolve every path it is given to know whether it left.
      expect(() => StoragePath.normalize('a/../b.md'),
          throwsA(isA<FormatException>()));
    });

    test('joined onto a folder, the same rules hold of both halves', () {
      expect(StoragePath.within('dailies', 'backlog.md'), 'dailies/backlog.md');
      expect(StoragePath.within('notes/Dailies/', 'backlog.md'),
          'notes/Dailies/backlog.md');
      expect(() => StoragePath.within('../dailies', 'backlog.md'),
          throwsA(isA<FormatException>()));
    });
  });

  group('where the backlog file is', () {
    test('the word in the folder config, when there is one', () {
      expect(Backlog.pathFor(dailiesFolder: 'dailies', said: 'Inbox.md'),
          'Inbox.md');
      expect(
          Backlog.pathFor(
              dailiesFolder: 'dailies', said: 'notes/Inbox of mine.md'),
          'notes/Inbox of mine.md');
    });

    test('beside the days when nothing is said', () {
      expect(Backlog.pathFor(dailiesFolder: 'dailies'),
          'dailies/backlog.md');
      expect(Backlog.pathFor(dailiesFolder: 'notes/Dailies'),
          'notes/Dailies/backlog.md');
      expect(
          Backlog.pathFor(
              dailiesFolder: 'dailies', said: '   '),
          'dailies/backlog.md');
    });

    test('the default again when the word names somewhere unreachable', () {
      // The word is refused rather than trusted, and which default answers
      // is the reader's business: the path is still a file in the folder.
      expect(() => Backlog.pathFor(dailiesFolder: 'dailies', said: '/x.md'),
          throwsA(isA<FormatException>()));
      expect(() => Backlog.pathFor(dailiesFolder: 'dailies', said: '../x.md'),
          throwsA(isA<FormatException>()));
    });

    test('the name the default gives is no date, so no day mistakes it', () {
      // The file sits in the folder the days live in; the scan that reads
      // the days has to walk past it.
      expect(Backlog.defaultFileName, 'backlog.md');
      expect(DailyFileNaming.current.dateOf(Backlog.defaultFileName),
          isNull);
    });
  });
}
