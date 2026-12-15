import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

void main() {
  group('FolderConfig.tryParse', () {
    test('reads what the folder says', () {
      final config = FolderConfig.tryParse('''
        {
          "version": 1,
          "dailiesFolder": "notes/Dailies",
          "dailyFileNameTemplate": "YYYY-MM-DD-Agenda",
          "notesOnlyInNotesChapter": true
        }''')!;
      expect(config.dailiesFolder, 'notes/Dailies');
      expect(config.dailyFileNameTemplate, 'YYYY-MM-DD-Agenda');
      expect(config.notesOnlyInNotesChapter, isTrue);
      expect(config.todoHeaderRegex, isNull);
      expect(config.extras, isEmpty);
    });

    test('a file that is no JSON, or no object, says nothing', () {
      expect(FolderConfig.tryParse('not json at all'), isNull);
      expect(FolderConfig.tryParse('[1, 2]'), isNull);
      expect(FolderConfig.tryParse(''), isNull);
    });

    test('a key of the wrong type is kept, not trusted', () {
      final config = FolderConfig.tryParse('''
        {"dailiesFolder": 42, "notesOnlyInNotesChapter": "yes"}''')!;
      expect(config.dailiesFolder, isNull);
      expect(config.notesOnlyInNotesChapter, isNull);
    });

    test('a key from a newer reader is kept for it', () {
      final config = FolderConfig.tryParse(
          '{"weeklyTemplate": ".templates/weekly.md", "version": 2}')!;
      expect(config.extras, {'weeklyTemplate': '.templates/weekly.md'});
    });
  });

  group('FolderConfig writing', () {
    test('the file holds only what the folder asks differently', () {
      const config = FolderConfig(dailiesFolder: 'notes/Dailies');
      expect(config.toJson(), {
        'version': 1,
        'dailiesFolder': 'notes/Dailies',
      });
    });

    test('an empty word is no word: an empty config says only its version',
        () {
      expect(FolderConfig.empty.toJson(), {'version': 1});
    });

    test('a rewrite keeps what this reader does not know', () {
      final read = FolderConfig.tryParse(
          '{"weeklyTemplate": "t.md", "dailiesFolder": "d"}')!;
      final written = FolderConfig(
        dailiesFolder: read.dailiesFolder,
        notesOnlyInNotesChapter: true,
        extras: read.extras,
      );
      expect(written.toJson(), {
        'version': 1,
        'dailiesFolder': 'd',
        'notesOnlyInNotesChapter': true,
        'weeklyTemplate': 't.md',
      });
    });

    test('the words round-trip through the file', () {
      const config = FolderConfig(
        dailiesFolder: 'notes/Dailies',
        dailyFileNameTemplate: 'YYYY-MM-DD',
        todoHeaderRegex: r'^#\s+Done',
        eventHeaderRegex: r'^#\s+When',
        logHeaderRegex: r'^#\s+Journal',
        notesHeaderRegex: r'^#\s+Notes',
        notesOnlyInNotesChapter: true,
      );
      final back = FolderConfig.tryParse(config.toJsonString())!;
      expect(back.dailiesFolder, config.dailiesFolder);
      expect(back.dailyFileNameTemplate, config.dailyFileNameTemplate);
      expect(back.todoHeaderRegex, config.todoHeaderRegex);
      expect(back.eventHeaderRegex, config.eventHeaderRegex);
      expect(back.logHeaderRegex, config.logHeaderRegex);
      expect(back.notesHeaderRegex, config.notesHeaderRegex);
      expect(back.notesOnlyInNotesChapter, config.notesOnlyInNotesChapter);
    });

    test('the file is written indented, ending in a newline', () {
      const config = FolderConfig(dailiesFolder: 'd');
      final text = config.toJsonString();
      expect(text, startsWith('{\n  "version": 1,'));
      expect(text, endsWith('}\n'));
    });
    test('one word rewritten, the rest of the folder left unsaid', () {
      const read = FolderConfig(
        dailiesFolder: 'days',
        todoHeaderRegex: '^# Done',
        notesOnlyInNotesChapter: true,
        dailyTemplate: 'inline',
        extras: {'weeklyTemplate': 'w.md'},
      );
      final told = read.copyWith(
        dailiesFolder: null,
        todoHeaderRegex: '^# ✅',
        clearDailyTemplate: true,
      );
      expect(told.dailiesFolder, isNull);
      expect(told.todoHeaderRegex, '^# ✅');
      expect(told.notesOnlyInNotesChapter, isTrue); // untouched
      expect(told.dailyTemplate, isNull); // taken back
      expect(told.extras, read.extras); // kept for the newer reader
    });
  });

  group('names and defaults', () {
    test('the file names match the cli dialect', () {
      const config = FolderConfig(
        dailiesFolder: 'x',
        dailyFileNameTemplate: 'x',
        todoHeaderRegex: 'x',
        eventHeaderRegex: 'x',
        logHeaderRegex: 'x',
        notesHeaderRegex: 'x',
        notesOnlyInNotesChapter: true,
        dailyTemplate: 'x',
      );
      expect(config.toJson().keys.where((k) => k != 'version').toSet(), {
        'dailiesFolder',
        'dailyFileNameTemplate',
        'todoHeaderRegex',
        'eventHeaderRegex',
        'logHeaderRegex',
        'notesHeaderRegex',
        'notesOnlyInNotesChapter',
        'dailyTemplate',
      });
    });

    test('the defaults say what the file not speaking of means', () {
      expect(FolderDefaults.dailiesFolder, 'dailies');
      expect(FolderDefaults.dailyFileNameTemplate, 'YYYYMMDD');
      expect(FolderDefaults.notesOnlyInNotesChapter, isFalse);
      expect(FolderDefaults.dailyTemplate, planetxtDailyTemplate);
    });

    test('the prose stands in its own file', () {
      expect(FolderConfig.fileName, '.planetxt.json');
      expect(FolderConfig.templateFileName, '.templates/daily.md');
    });
  });
}
