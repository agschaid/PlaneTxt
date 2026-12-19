import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/folder_config_service.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory root;
  late IoFileStore store;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_folder_config_');
    root = Directory('${tempDir.path}/Org')..createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    store = IoFileStore(root);
    StorageService().useStoreForTesting(store, private);
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  String confPath(String dir) => '$dir/${FolderConfig.fileName}';
  String templatePath(String dir) => '$dir/${FolderConfig.templatePath}';

  File confIn(String dir) => File(confPath('${root.path}/$dir'));
  File templateIn(String dir) => File(templatePath('${root.path}/$dir'));

  Map<String, Object?> writtenConfig() =>
      (jsonDecode(confIn(FolderConfig.dirName).readAsStringSync()) as Map)
          .cast<String, Object?>();

  /// The settings the app starts with, then a provider that has listened
  /// to its folder - which keeps its words in [dir], in [folderJson] and
  /// [template], if it keeps any.
  Future<ThemeProvider> opened({
    Map<String, Object> prefsValues = const {},
    String dir = FolderConfig.dirName,
    String? folderJson,
    String? template,
  }) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    if (folderJson != null) {
      confIn(dir)
        ..createSync(recursive: true)
        ..writeAsStringSync(folderJson);
    }
    if (template != null) {
      templateIn(dir)
        ..createSync(recursive: true)
        ..writeAsStringSync(template);
    }
    final provider = ThemeProvider();
    await provider.readFolderConfig(store);
    return provider;
  }

  group('a folder that says nothing', () {
    test('leaves this device\'s memory in charge', () async {
      final provider = await opened(prefsValues: {
        AppConstants.dailiesPathKey: 'notes/Dailies',
        AppConstants.notesOnlyInNotesChapterKey: true,
      });
      expect(provider.customDailiesPath, 'notes/Dailies');
      expect(provider.notesOnlyInNotesChapter, isTrue);
      expect(provider.todoHeaderRegex, FolderDefaults.todoHeaderRegex);
    });

    test('keeps this device\'s own template', () async {
      final provider =
          await opened(prefsValues: {AppConstants.templateKey: '# My day\n'});
      expect(provider.dailyTemplate, '# My day\n');
    });

    test('is given its voice by the first settings edit - complete, and '
        'under the plain name', () async {
      final provider = await opened(prefsValues: {
        AppConstants.dailiesPathKey: 'notes/Dailies',
        AppConstants.todoHeaderRegexKey: r'^#\s+Done',
        AppConstants.templateKey: '# My day\n',
      });
      await provider.setEventHeaderRegex(r'^#\s+When');

      // The new config folder takes the plain name: a setting behind
      // the dotted one might never leave this phone.
      final written = writtenConfig();
      expect(confIn(FolderConfig.dotDirName).existsSync(), isFalse);
      final dailies = written['dailies'] as Map;
      final headers = dailies['headers'] as Map;
      expect(dailies['folder'], 'notes/Dailies'); // remembered
      expect(headers['todos'], r'^#\s+Done'); // remembered
      expect(headers['events'], r'^#\s+When'); // the edit
      expect(written.containsKey('notes'), isFalse);
      // And the prose travels in prose: the device's template arrives
      // beside the conf that first gave the folder its voice.
      expect(templateIn(FolderConfig.dirName).readAsStringSync(),
          '# My day\n\n');
    });
  });

  group('a folder that speaks', () {
    test('answers for what it says and defaults what it passes over',
        () async {
      final provider = await opened(
        prefsValues: {
          AppConstants.dailiesPathKey: 'Elsewhere',
          AppConstants.todoHeaderRegexKey: r'^#\s+Done',
        },
        folderJson: '{"dailies": {"folder": "notes/Dailies", '
            '"notesOnlyInNotesChapter": true}}',
      );
      expect(provider.customDailiesPath, 'notes/Dailies');
      expect(provider.notesOnlyInNotesChapter, isTrue);
      // The device's private past is retired: the folder speaks, and
      // silence from it means the default, not this phone's memory.
      expect(provider.todoHeaderRegex, FolderDefaults.todoHeaderRegex);
    });

    test('the dotted folder is heard first, and keeps the edits',
        () async {
      final provider = await opened(
        dir: FolderConfig.dotDirName,
        folderJson: '{"dailies": {"folder": "days"}}',
      );
      expect(provider.customDailiesPath, 'days');
      await provider.setNotesOnlyInNotesChapter(true);
      expect(confIn(FolderConfig.dotDirName).existsSync(), isTrue);
      expect(confIn(FolderConfig.dirName).existsSync(), isFalse);
      final dailies = ((jsonDecode(
                  confIn(FolderConfig.dotDirName).readAsStringSync())
              as Map)['dailies'] as Map);
      expect(dailies['folder'], 'days');
      expect(dailies['notesOnlyInNotesChapter'], isTrue);
    });

    test('keeps its template in its own file', () async {
      final provider = await opened(template: '# My day\n');
      expect(provider.dailyTemplate, '# My day');
    });

    test('a template in the JSON is heard, the file overrules it', () async {
      final fromJson = await opened(
          folderJson: '{"dailies": {"template": "# From JSON"}}');
      expect(fromJson.dailyTemplate, '# From JSON');
      final fromFile = await opened(
          folderJson: '{"dailies": {"template": "# From JSON"}}',
          template: '# From file\n');
      expect(fromFile.dailyTemplate, '# From file');
    });

    test('the lone prose file is a folder speaking, too', () async {
      // No conf at all, just the template: the device's own past is
      // retired as much as with a whole conf.
      final provider = await opened(
        prefsValues: {AppConstants.dailiesPathKey: 'Elsewhere'},
        template: '# From file\n',
      );
      expect(provider.dailyTemplate, '# From file');
      expect(provider.customDailiesPath, isNull);
    });

    test('a corrupt conf is a folder saying nothing usable, not a silent '
        'one', () async {
      final provider = await opened(
          prefsValues: {AppConstants.dailiesPathKey: 'Elsewhere'},
          folderJson: 'this is no JSON');
      // The device does not fall back to its own different past - that
      // would make every device different again.
      expect(provider.customDailiesPath, isNull);
    });

    test('an edit changes that one word and keeps the rest', () async {
      final provider = await opened(
          folderJson: '{"dailies": {"folder": "days", "weeklyFolder": "w"}}');
      await provider.setTodoHeaderRegex(r'^#\s+Done');

      final written = writtenConfig();
      final dailies = written['dailies'] as Map;
      expect(dailies['folder'], 'days');
      expect(dailies['weeklyFolder'], 'w'); // unknown, kept
      expect(((dailies['headers'] as Map)['todos']), r'^#\s+Done');
      expect(provider.todoHeaderRegex, r'^#\s+Done'); // heard at once
    });

    test('back to the default unsays the word', () async {
      final provider = await opened(
          folderJson: '{"dailies": {"notesOnlyInNotesChapter": true}}');
      await provider.setNotesOnlyInNotesChapter(false);
      // The section had nothing else to say: pruned whole, the silence
      // says the default.
      expect(writtenConfig(), {'version': 1});
      expect(provider.notesOnlyInNotesChapter, isFalse);
    });

    test('a template edit writes prose and clears the JSON\'s saying',
        () async {
      final provider = await opened(
          folderJson: '{"dailies": {"template": "# From JSON"}}');
      await provider.setDailyTemplate('# Handwritten day\n');
      // The prose keeps its own ending; the file adds its own.
      expect(templateIn(FolderConfig.dirName).readAsStringSync(),
          '# Handwritten day\n\n');
      expect(await FolderConfigService.readTemplate(
          store, FolderConfig.dirName), '# Handwritten day\n');
      expect(writtenConfig(), {'version': 1}); // the JSON falls silent

      // Back to the built-in day: the prose is taken back, the folder
      // falls silent about templates.
      await provider.setDailyTemplate(FolderDefaults.dailyTemplate);
      expect(templateIn(FolderConfig.dirName).existsSync(), isFalse);
      expect(provider.dailyTemplate, FolderDefaults.dailyTemplate);
    });

    test('a reset of the days\' folder unsays it too', () async {
      final provider =
          await opened(folderJson: '{"dailies": {"folder": "days"}}');
      await provider.setCustomDailiesPath(null);
      expect(writtenConfig(), {'version': 1}); // unsaid, section and all
      expect(provider.customDailiesPath, isNull);
    });
  });

  group('reading the folder', () {
    test('the dotted folder is tried first, both files count as kept',
        () async {
      expect(await FolderConfigService.findDir(store), isNull);
      templateIn(FolderConfig.dirName)
        ..createSync(recursive: true)
        ..writeAsStringSync('# prose only\n');
      expect(await FolderConfigService.findDir(store), FolderConfig.dirName);
      confIn(FolderConfig.dotDirName)
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
      expect(await FolderConfigService.findDir(store),
          FolderConfig.dotDirName);
    });

    test('a missing conf is no conf, a broken one is silence', () async {
      const dir = FolderConfig.dirName;
      expect(await FolderConfigService.read(store, dir), isNull);
      confIn(dir)
        ..createSync(recursive: true)
        ..writeAsStringSync('{"dailies": {"folder": 42}}');
      final silent = await FolderConfigService.read(store, dir);
      expect(silent, isNotNull);
      expect(silent!.dailiesFolder, isNull);
    });

    test('the include patterns come with the rest of the words', () async {
      // Read through the whole config, which is how every reader of the
      // folder's words comes to them.
      expect((await FolderConfigService.read(store, FolderConfig.dirName))
          ?.includeReadOnly, isNull);
      confIn(FolderConfig.dirName)
        ..createSync(recursive: true)
        ..writeAsStringSync(
            '{"notes": {"includeReadOnly": ["mindmaps/", "*.txt"]}}');
      expect(
          (await FolderConfigService.read(store, FolderConfig.dirName))!
              .includeReadOnly,
          ['mindmaps/', '*.txt']);
    });

    test('the template round-trips one trailing newline', () async {
      const dir = FolderConfig.dirName;
      await FolderConfigService.writeTemplate(store, dir, '# Day');
      expect(await FolderConfigService.readTemplate(store, dir), '# Day');
      await FolderConfigService.writeTemplate(store, dir, null);
      expect(await FolderConfigService.readTemplate(store, dir), isNull);
    });
  });

  group('the shape the settings add up to', () {
    test('the shape a fresh install asks with holds together', () async {
      final said = (await opened()).shapeCheck;
      expect(said.sound, isTrue);
      expect(said.warnings, isEmpty);
    });

    test('a template that buries its chapters says so, chapter by chapter',
        () async {
      final provider = await opened(template: '''# A day

## Events

## Todos
''');
      final said = provider.shapeCheck;
      expect(said.sound, isFalse);
      expect(said.findings[DayChapter.events]!.verdict,
          ChapterVerdict.wrongLevel);
      expect(said.findings[DayChapter.todos]!.verdict,
          ChapterVerdict.wrongLevel);
      // Nothing of this template stands at the top level but its own title,
      // so no chapter of it may be written into a lived day.
      expect(said.partOf(DayChapter.todos), isNull);
      expect(
          said.warnings.map((f) => f.chapter),
          containsAll(
              [DayChapter.events, DayChapter.todos, DayChapter.logs, DayChapter.notes]));
    });

    test('the words of the folder, not of this device, make the shape',
        () async {
      final provider = await opened(
        prefsValues: {
          AppConstants.todoHeaderRegexKey: r'^#\s+HoneyDo\s*$',
          AppConstants.templateKey: '# HoneyDo\n',
        },
        folderJson: r'{"dailies": {"headers": {"todos": "^# Done$"}}}',
        template: '# HoneyDo\n',
      );
      final shape = provider.dayShape;
      // The folder's template file, which keeps no trailing newline.
      expect(shape.template, '# HoneyDo');
      expect(shape.patterns[DayChapter.todos], r'^# Done$');
      // Both halves of the answer come from the folder. Had this device's
      // memory leaked into either, its own pattern would have found its own
      // chapter and called the shape sound.
      expect(shape.check().findings[DayChapter.todos]!.verdict,
          ChapterVerdict.absent);
    });

    test('an edit of the template is the shape from that moment', () async {
      final provider = await opened();
      expect(provider.shapeCheck.sound, isTrue);

      await provider.setDailyTemplate('# A day\n\n## Todos\n');
      expect(provider.shapeCheck.findings[DayChapter.todos]!.verdict,
          ChapterVerdict.wrongLevel);

      await provider.setDailyTemplate('# A day\n\n# Todos\n');
      expect(provider.shapeCheck.findings[DayChapter.todos]!.trusted, isTrue);
      // The other three are still missing from the new template: the answer
      // is recomputed whole, not remembered from the day before.
      expect(provider.shapeCheck.warnings.length, 3);
    });

    test('what a dialog is typing answers, and is saved by nobody', () async {
      final provider = await opened();
      final before = provider.dayShape;

      final typed = provider.shapeWith(
          chapter: DayChapter.todos, pattern: r'^#\s+.*Tasks?');
      expect(typed.patterns[DayChapter.todos], r'^#\s+.*Tasks?');
      // The other three chapters keep the words of the settings: a dialog
      // judges one line, not four.
      expect(typed.patterns[DayChapter.notes],
          before.patterns[DayChapter.notes]);
      expect(typed.check().findings[DayChapter.todos]!.verdict,
          ChapterVerdict.absent);

      // Said while typing: nothing was kept, nothing written.
      expect(provider.dayShape.patterns[DayChapter.todos],
          before.patterns[DayChapter.todos]);
      expect(provider.shapeCheck.sound, isTrue);
      expect(confIn(FolderConfig.dirName).existsSync(), isFalse);
    });

    test('the template being typed is answered against the four patterns',
        () async {
      final provider = await opened();
      final typed = provider.shapeWith(template: '# Events\n\n## Todos\n');

      expect(typed.check().findings[DayChapter.events]!.trusted, isTrue);
      expect(typed.check().findings[DayChapter.todos]!.verdict,
          ChapterVerdict.wrongLevel);
      expect(provider.dayShape.template, isNot('# Events\n\n## Todos\n'));
    });
  });
}
