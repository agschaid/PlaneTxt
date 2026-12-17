import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

void main() {
  group('FolderConfig.tryParse', () {
    test('reads what the folder says, nested as it speaks', () {
      final config = FolderConfig.tryParse('''
        {
          "version": 1,
          "dailies": {
            "folder": "notes/Dailies",
            "fileNameTemplate": "YYYY-MM-DD-Agenda",
            "headers": {"todos": "^#\\\\s+Done", "events": "^#\\\\s+When"},
            "notesOnlyInNotesChapter": true
          },
          "notes": {"includeReadOnly": ["mindmaps/", "*.txt"]}
        }''')!;
      expect(config.dailiesFolder, 'notes/Dailies');
      expect(config.dailyFileNameTemplate, 'YYYY-MM-DD-Agenda');
      expect(config.todoHeaderRegex, r'^#\s+Done');
      expect(config.eventHeaderRegex, r'^#\s+When');
      expect(config.notesOnlyInNotesChapter, isTrue);
      expect(config.includeReadOnly, ['mindmaps/', '*.txt']);
      expect(config.logHeaderRegex, isNull);
    });

    test('a file that is no JSON, or no object, says nothing', () {
      expect(FolderConfig.tryParse('not json at all'), isNull);
      expect(FolderConfig.tryParse('[1, 2]'), isNull);
      expect(FolderConfig.tryParse(''), isNull);
    });

    test('where the backlog file lives, said in its own section', () {
      final config = FolderConfig.tryParse(
          '{"version": 1, "backlog": {"file": "Inbox.md"}}')!;
      expect(config.backlogFile, 'Inbox.md');
      // Unsaid, which is the common case: the reader has a default of its
      // own to fall back on.
      expect(FolderConfig.tryParse('{"dailies": {"folder": "d"}}')!
          .backlogFile, isNull);
      expect(FolderConfig.empty.backlogFile, isNull);
      // And of the wrong type, as for every other word, nothing is said.
      expect(
          FolderConfig.tryParse('{"backlog": {"file": 7}}')!.backlogFile,
          isNull);
      expect(FolderConfig.tryParse('{"backlog": "Inbox.md"}')!.backlogFile,
          isNull);
    });

    test('a key of the wrong type, wherever it sits, says nothing', () {
      final config = FolderConfig.tryParse('''
        {"dailies": {"folder": 42, "headers": "all of them",
                     "notesOnlyInNotesChapter": "yes"},
         "notes": {"includeReadOnly": "mindmaps/"}}''')!;
      expect(config.dailiesFolder, isNull);
      expect(config.todoHeaderRegex, isNull);
      expect(config.notesOnlyInNotesChapter, isNull);
      expect(config.includeReadOnly, isNull);
      // And a list holding a non-text item is no list of patterns.
      final mixed = FolderConfig.tryParse(
          '{"notes": {"includeReadOnly": ["ok", 7]}}')!;
      expect(mixed.includeReadOnly, isNull);
    });

    test('keys from a newer reader are kept, however deep they sit',
        () {
      final config = FolderConfig.tryParse('''
        {"version": 1, "weekly": {"template": "w.md"},
         "dailies": {"weeklyFolder": "weeks", "folder": "d",
                     "headers": {"done": "^#\\\\s+Done"}},
         "notes": {"exclude": ["*.tmp"]}}''')!;
      expect(config.dailiesFolder, 'd');
      expect(config.json['weekly'], {'template': 'w.md'});
      expect((config.json['dailies'] as Map)['weeklyFolder'], 'weeks');
      expect(((config.json['dailies'] as Map)['headers']
          as Map)['done'], r'^#\s+Done');
      expect((config.json['notes'] as Map)['exclude'], ['*.tmp']);
    });
  });

  group('FolderConfig writing', () {
    test('the file holds only what the folder asks differently', () {
      const config = FolderConfig({
        'dailies': {'folder': 'notes/Dailies'},
      });
      expect(config.toJson(), {
        'version': 1,
        'dailies': {'folder': 'notes/Dailies'},
      });
    });

    test('an empty word is no word: an empty config says only its version',
        () {
      expect(FolderConfig.empty.toJson(), {'version': 1});
    });

    test('an empty section is no section either', () {
      final told = FolderConfig.empty.copyWith(dailiesFolder: null);
      expect(told.toJson(), {'version': 1});
    });

    test('a rewrite keeps what this reader does not know, where it sits',
        () {
      final read = FolderConfig.tryParse('''
        {"weekly": {"template": "t.md"},
         "dailies": {"weeklyFolder": "w", "folder": "d"},
         "notes": {"exclude": ["*.tmp"],
                   "includeReadOnly": ["mindmaps/"],
                   "headers": {"done": "^# Done"}}}''')!;
      final written = read.copyWith(
        notesOnlyInNotesChapter: true,
        includeReadOnly: ['*.txt'],
      );
      expect(written.json['weekly'], {'template': 't.md'});
      expect((written.json['dailies'] as Map)['weeklyFolder'], 'w');
      final notes = written.json['notes'] as Map;
      expect(notes['exclude'], ['*.tmp']);
      expect(notes['headers'], {'done': '^# Done'});
      expect(notes['includeReadOnly'], ['*.txt']);
      expect(written.notesOnlyInNotesChapter, isTrue);
    });

    test('one word rewritten, the rest of the folder left unsaid', () {
      final read = FolderConfig.tryParse('''
        {"dailies": {"folder": "days", "template": "inline",
                     "headers": {"todos": "^# Done"},
                     "notesOnlyInNotesChapter": true}}''')!;
      final told = read.copyWith(
        dailiesFolder: null,
        todoHeaderRegex: '^# ✅',
        clearDailyTemplate: true,
      );
      expect(told.dailiesFolder, isNull);
      expect(told.todoHeaderRegex, '^# ✅');
      expect(told.eventHeaderRegex, isNull);
      expect(told.notesOnlyInNotesChapter, isTrue); // untouched
      expect(told.dailyTemplate, isNull); // taken back
    });

    test('the words round-trip through the file', () {
      final config = FolderConfig.empty.copyWith(
        dailiesFolder: 'notes/Dailies',
        dailyFileNameTemplate: 'YYYY-MM-DD',
        todoHeaderRegex: r'^#\s+Done',
        eventHeaderRegex: r'^#\s+When',
        logHeaderRegex: r'^#\s+Journal',
        notesHeaderRegex: r'^#\s+Notes',
        notesOnlyInNotesChapter: true,
        backlogFile: 'notes/Inbox.md',
        includeReadOnly: ['mindmaps/', '*.txt', '!drafts/'],
      );
      final back = FolderConfig.tryParse(config.toJsonString())!;
      expect(back.dailiesFolder, 'notes/Dailies');
      expect(back.dailyFileNameTemplate, 'YYYY-MM-DD');
      expect(back.todoHeaderRegex, r'^#\s+Done');
      expect(back.eventHeaderRegex, r'^#\s+When');
      expect(back.logHeaderRegex, r'^#\s+Journal');
      expect(back.notesHeaderRegex, r'^#\s+Notes');
      expect(back.notesOnlyInNotesChapter, isTrue);
      expect(back.backlogFile, 'notes/Inbox.md');
      expect(back.includeReadOnly, ['mindmaps/', '*.txt', '!drafts/']);
    });

    test('the backlog\'s word is written in its own section, and alone', () {
      expect(FolderConfig.empty.copyWith(backlogFile: 'Inbox.md').toJson(),
          {'version': 1, 'backlog': {'file': 'Inbox.md'}});
      // Unsaid again, and the section goes with the word: an empty
      // `backlog` section would say "as ever" no more clearly than nothing.
      final told = FolderConfig.empty
          .copyWith(backlogFile: 'Inbox.md')
          .copyWith(backlogFile: null);
      expect(told.backlogFile, isNull);
      expect(told.json.containsKey('backlog'), isFalse);
    });

    test('the file is written indented, ending in a newline', () {
      final text =
          FolderConfig.empty.copyWith(dailiesFolder: 'd').toJsonString();
      expect(text, startsWith('{\n  "version": 1,'));
      expect(text, endsWith('}\n'));
    });
  });

  group('names and defaults', () {
    test('the config lives in a folder, dotted first, plain after', () {
      expect(FolderConfig.dotDirName, '.planetxt');
      expect(FolderConfig.dirName, 'planetxt');
      expect(FolderConfig.fileName, 'conf.json');
      expect(FolderConfig.templatePath, 'templates/daily.md');
    });

    test('the defaults say what the file not speaking of means', () {
      expect(FolderDefaults.dailiesFolder, 'dailies');
      expect(FolderDefaults.dailyFileNameTemplate, 'YYYYMMDD');
      expect(FolderDefaults.notesOnlyInNotesChapter, isFalse);
      expect(FolderDefaults.dailyTemplate, planetxtDailyTemplate);
    });
  });

  group('TextInclude.patterns', () {
    test('each item behaves as a line of the old file', () {
      final include = TextInclude.patterns(['mindmaps/', '*.txt', '!drafts/']);
      expect(include.includes('mindmaps/a.md'), isTrue);
      expect(include.includes('notes.txt'), isTrue);
      expect(include.includes('a/b.txt'), isTrue); // *.txt, at any depth
      // The last pattern that speaks answers: drafts stay out.
      expect(include.includes('drafts/old.txt'), isFalse);
    });

    test('no items ask for nothing', () {
      expect(TextInclude.patterns([]).includes('a.txt'), isFalse);
    });

    test('items spelled with a comment or blank say nothing', () {
      final include = TextInclude.patterns(['# mindmaps', '', '*.txt']);
      expect(include.includes('mindmaps/a.md'), isFalse);
      expect(include.includes('a.txt'), isTrue);
    });
  });
}
