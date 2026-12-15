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

  File configFile() => File('${root.path}/${FolderConfig.fileName}');
  File templateFile() =>
      File('${root.path}/${FolderConfig.templateFileName}');

  Map<String, Object?> writtenConfig() =>
      (jsonDecode(configFile().readAsStringSync()) as Map)
          .cast<String, Object?>();

  /// The settings the app starts with, then a provider that has listened
  /// to its folder.
  Future<ThemeProvider> opened([
    Map<String, Object> prefsValues = const {},
    String? folderJson,
    String? template,
  ]) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    if (folderJson != null) {
      configFile().writeAsStringSync(folderJson);
    }
    if (template != null) {
      templateFile()
        ..createSync(recursive: true)
        ..writeAsStringSync(template);
    }
    final provider = ThemeProvider();
    await provider.readFolderConfig(store);
    return provider;
  }

  group('a folder that says nothing', () {
    test('leaves this device\'s memory in charge', () async {
      final provider = await opened({
        AppConstants.dailiesPathKey: 'notes/Dailies',
        AppConstants.notesOnlyInNotesChapterKey: true,
      });
      expect(provider.customDailiesPath, 'notes/Dailies');
      expect(provider.notesOnlyInNotesChapter, isTrue);
      expect(provider.todoHeaderRegex, FolderDefaults.todoHeaderRegex);
    });

    test('keeps this device\'s own template', () async {
      final provider =
          await opened({AppConstants.templateKey: '# My day\n'});
      expect(provider.dailyTemplate, '# My day\n');
    });

    test('is given its voice by the first settings edit - complete',
        () async {
      final provider = await opened({
        AppConstants.dailiesPathKey: 'notes/Dailies',
        AppConstants.todoHeaderRegexKey: r'^#\s+Done',
        AppConstants.templateKey: '# My day\n',
      });
      await provider.setEventHeaderRegex(r'^#\s+When');

      final written = writtenConfig();
      expect(written['dailiesFolder'], 'notes/Dailies'); // remembered
      expect(written['todoHeaderRegex'], r'^#\s+Done'); // remembered
      expect(written['eventHeaderRegex'], r'^#\s+When'); // the edit
      expect(written.containsKey('dailyFileNameTemplate'), isFalse);
      // And the prose travels in prose: the device's template arrives
      // beside the JSON that first gave the folder its voice.
      expect(templateFile().readAsStringSync(), '# My day\n\n');
    });
  });

  group('a folder that speaks', () {
    test('answers for what it says and defaults what it passes over',
        () async {
      final provider = await opened(
        {
          AppConstants.dailiesPathKey: 'Elsewhere',
          AppConstants.todoHeaderRegexKey: r'^#\s+Done',
        },
        '{"dailiesFolder": "notes/Dailies", '
            '"notesOnlyInNotesChapter": true}',
      );
      expect(provider.customDailiesPath, 'notes/Dailies');
      expect(provider.notesOnlyInNotesChapter, isTrue);
      // The device's private past is retired: the folder exists, and
      // silence from it means the default, not this phone's memory.
      expect(provider.todoHeaderRegex, FolderDefaults.todoHeaderRegex);
    });

    test('keeps its template in its own file', () async {
      final provider = await opened({}, null, '# My day\n');
      expect(provider.dailyTemplate, '# My day');
    });

    test('a template in the JSON is heard, the file overrules it',
        () async {
      final fromJson = await opened(
          {}, '{"dailyTemplate": "# From JSON"}');
      expect(fromJson.dailyTemplate, '# From JSON');
      final fromFile = await opened(
          {}, '{"dailyTemplate": "# From JSON"}', '# From file\n');
      expect(fromFile.dailyTemplate, '# From file');
    });

    test('a corrupt file is a folder saying nothing usable, not a silent one',
        () async {
      final provider = await opened(
          {AppConstants.dailiesPathKey: 'Elsewhere'}, 'this is no JSON');
      // The device does not fall back to its own different past - that
      // would make every device different again.
      expect(provider.customDailiesPath, isNull);
    });

    test('an edit changes that one word and keeps the rest', () async {
      final provider = await opened({},
          '{"dailiesFolder": "days", "weeklyTemplate": "w.md"}');
      await provider.setTodoHeaderRegex(r'^#\s+Done');

      final written = writtenConfig();
      expect(written['dailiesFolder'], 'days');
      expect(written['weeklyTemplate'], 'w.md'); // unknown, kept
      expect(written['todoHeaderRegex'], r'^#\s+Done');
      expect(provider.todoHeaderRegex, r'^#\s+Done'); // heard at once
    });

    test('back to the default unsays the word', () async {
      final provider = await opened(
          {}, '{"notesOnlyInNotesChapter": true}');
      await provider.setNotesOnlyInNotesChapter(false);
      expect(writtenConfig().containsKey('notesOnlyInNotesChapter'), isFalse);
      expect(provider.notesOnlyInNotesChapter, isFalse);
    });

    test('a template edit writes prose and clears the JSON\'s saying',
        () async {
      final provider =
          await opened({}, '{"dailyTemplate": "# From JSON"}');
      await provider.setDailyTemplate('# Handwritten day\n');
      // The prose keeps its own ending; the file adds its own.
      expect(templateFile().readAsStringSync(), '# Handwritten day\n\n');
      expect(await FolderConfigService.readTemplate(store),
          '# Handwritten day\n');
      expect(writtenConfig().containsKey('dailyTemplate'), isFalse);

      // Back to the built-in day: the prose is taken back, the folder
      // falls silent about templates.
      await provider.setDailyTemplate(FolderDefaults.dailyTemplate);
      expect(templateFile().existsSync(), isFalse);
      expect(provider.dailyTemplate, FolderDefaults.dailyTemplate);
    });

    test('a reset of the days\' folder unsays it too', () async {
      final provider = await opened({}, '{"dailiesFolder": "days"}');
      await provider.setCustomDailiesPath(null);
      expect(writtenConfig().containsKey('dailiesFolder'), isFalse);
      expect(provider.customDailiesPath, isNull);
    });
  });

  group('reading the folder', () {
    test('a missing config is no config, a broken one is silence', () async {
      expect(await FolderConfigService.read(store), isNull);
      configFile().writeAsStringSync('{"dailiesFolder": 42}');
      final silent = await FolderConfigService.read(store);
      expect(silent, isNotNull);
      expect(silent!.dailiesFolder, isNull);
    });

    test('the template round-trips one trailing newline', () async {
      await FolderConfigService.writeTemplate(store, '# Day');
      expect(await FolderConfigService.readTemplate(store), '# Day');
      await FolderConfigService.writeTemplate(store, null);
      expect(await FolderConfigService.readTemplate(store), isNull);
    });
  });
}
