import 'dart:convert';
import 'dart:io';

import 'package:planetxt_cli/src/config.dart';
import 'package:test/test.dart';

late Directory temp;
late String root;

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_folder');
    root = '${temp.path}/Org';
    Directory(root).createSync();
  });
  tearDown(() => temp.deleteSync(recursive: true));

  void folderSpeaks(Map<String, Object?> json) =>
      File('$root/.planetxt.json').writeAsStringSync(jsonEncode(json));
  void folderKeeps(String template) => File('$root/.templates/daily.md')
    ..createSync(recursive: true)
    ..writeAsStringSync(template);

  CliConfig rooted() => CliConfig(root: root).withFolderWords();

  group('the folder\'s own words', () {
    test('a folder that says nothing leaves the config as it was', () {
      const plain =
          CliConfig(dailiesFolder: 'd', dailyFileNameTemplate: 'X');
      final told = plain.copyWith(root: root).withFolderWords();
      expect(told.dailiesFolder, 'd');
      expect(told.dailyFileNameTemplate, 'X');
    });

    test('without a root there is no folder to hear', () {
      const plain = CliConfig(dailiesFolder: 'd');
      expect(plain.withFolderWords().dailiesFolder, 'd');
    });

    test('the folder answers for what it says, over the machine\'s file',
        () {
      folderSpeaks({
        'version': 1,
        'dailiesFolder': 'notes/Dailies',
        'dailyFileNameTemplate': 'YYYY-MM-DD',
        'todoHeaderRegex': r'^#\s+Done',
        'notesOnlyInNotesChapter': true,
      });
      final told = CliConfig(
        root: root,
        dailiesFolder: 'dailies',
        todoHeaderRegex: '^# From the machine',
      ).withFolderWords();
      expect(told.dailiesFolder, 'notes/Dailies');
      expect(told.dailyFileNameTemplate, 'YYYY-MM-DD');
      expect(told.todoHeaderRegex, r'^#\s+Done');
      expect(told.notesOnlyInNotesChapter, isTrue);
      // What the folder passes over stands as the machine had it.
      expect(told.logHeaderRegex, CliConfig.defaults.logHeaderRegex);
    });

    test('the prose file is heard, and stands over the JSON\'s word', () {
      folderSpeaks({'dailyTemplate': '# From JSON'});
      folderKeeps('# From file\n');
      expect(rooted().dailyTemplate, '# From file');
    });

    test('a template said in the JSON, with no file, is heard', () {
      folderSpeaks({'dailyTemplate': '# From JSON'});
      expect(rooted().dailyTemplate, '# From JSON');
    });

    test('lone prose is heard without any JSON', () {
      folderKeeps('# Only prose\n');
      expect(rooted().dailyTemplate, '# Only prose');
    });

    test('an outside dailies folder is refused by the folder\'s key', () {
      folderSpeaks({'dailiesFolder': '/etc'});
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({'dailiesFolder': '../out'});
      expect(rooted, throwsA(isA<CliFailure>()));
    });

    test('a file of no JSON is named, not ignored', () {
      File('$root/.planetxt.json').writeAsStringSync('nonsense');
      expect(
          rooted,
          throwsA(isA<CliFailure>()
              .having((f) => f.message, 'message', contains('.planetxt'))));
    });

    test('a known key of the wrong kind is refused', () {
      folderSpeaks({'dailiesFolder': 42});
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({'notesOnlyInNotesChapter': 'yes'});
      expect(rooted, throwsA(isA<CliFailure>()));
    });

    test('an unknown key is kept, not refused', () {
      folderSpeaks({'weeklyTemplate': '.templates/weekly.md'});
      expect(rooted().dailiesFolder, 'dailies');
    });
  });
}
