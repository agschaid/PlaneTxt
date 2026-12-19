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

  void folderSpeaks(Map<String, Object?> json,
      [String dir = 'planetxt']) {
    File('$root/$dir/conf.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(json));
  }

  void folderKeeps(String template, [String dir = 'planetxt']) =>
      File('$root/$dir/templates/daily.md')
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

    test('the folder answers for what it says, over the defaults', () {
      folderSpeaks({
        'version': 1,
        'dailies': {
          'folder': 'notes/Dailies',
          'fileNameTemplate': 'YYYY-MM-DD',
          'headers': {'todos': r'^#\s+Done'},
          'notesOnlyInNotesChapter': true,
        },
      });
      final told = rooted();
      expect(told.dailiesFolder, 'notes/Dailies');
      expect(told.dailyFileNameTemplate, 'YYYY-MM-DD');
      expect(told.todoHeaderRegex, r'^#\s+Done');
      expect(told.notesOnlyInNotesChapter, isTrue);
      // What the folder passes over stands at the default.
      expect(told.logHeaderRegex, CliConfig.defaults.logHeaderRegex);
    });

    test('the dotted folder is tried first and answers alone', () {
      folderSpeaks({'dailies': {'folder': 'plain'}});
      folderSpeaks({'dailies': {'folder': 'dotted'}}, '.planetxt');
      expect(rooted().dailiesFolder, 'dotted');
    });

    test('the prose file is heard, and stands over the JSON\'s word', () {
      folderSpeaks({
        'dailies': {'template': '# From JSON'},
      });
      folderKeeps('# From file\n');
      expect(rooted().dailyTemplate, '# From file');
    });

    test('a template said in the JSON, with no file, is heard', () {
      folderSpeaks({
        'dailies': {'template': '# From JSON'},
      });
      expect(rooted().dailyTemplate, '# From JSON');
    });

    test('lone prose is heard without any JSON', () {
      folderKeeps('# Only prose\n');
      expect(rooted().dailyTemplate, '# Only prose');
    });

    test('an outside dailies folder is refused by the folder\'s key', () {
      folderSpeaks({
        'dailies': {'folder': '/etc'},
      });
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({
        'dailies': {'folder': '../out'},
      });
      expect(rooted, throwsA(isA<CliFailure>()));
    });

    test('a conf of no JSON is named, not ignored', () {
      File('$root/planetxt/conf.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('nonsense');
      expect(
          rooted,
          throwsA(isA<CliFailure>()
              .having((f) => f.message, 'message', contains('conf.json'))));
    });

    test('a known key of the wrong kind is refused, however deep', () {
      folderSpeaks({
        'dailies': {'folder': 42},
      });
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({
        'dailies': {'notesOnlyInNotesChapter': 'yes'},
      });
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({
        'dailies': {
          'headers': {'todos': 7},
        },
      });
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({
        'notes': {
          'includeReadOnly': ['ok', 7],
        },
      });
      expect(rooted, throwsA(isA<CliFailure>()));
    });

    test('a crossed name of the wrong kind is refused, half by half', () {
      // The core would read a `reading` of the wrong shape as a folder asking
      // for no crossing at all, which is a real answer: the cli stops rather
      // than name files by a default a list was meant to overrule.
      folderSpeaks({
        'notes': {
          'spaceInNameSubstitution': {'reading': '_'}
        },
      });
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({
        'notes': {
          'spaceInNameSubstitution': {'reading': ['_', 7]}
        },
      });
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({
        'notes': {'spaceInNameSubstitution': {'writing': 1}}
      });
      expect(rooted, throwsA(isA<CliFailure>()));
      folderSpeaks({
        'notes': {'spaceInNameSubstitution': '_'}
      });
      expect(rooted, throwsA(isA<CliFailure>()));
    });

    test('a folder that says how it spells a space is understood', () {
      folderSpeaks({
        'notes': {
          'spaceInNameSubstitution': {
            'reading': ['_'],
            'writing': ' '
          }
        },
      });
      final naming = rooted().noteNaming;
      expect(naming.nameOf('winter_plans'), 'winter plans');
      expect(naming.fileBaseOf('winter plans'), 'winter plans');
    });

    test('a folder saying nothing of it leaves the crossing as the app does it',
        () {
      // The cli has no note command yet, and still names one folder the way
      // every other reader of it does: a silent conf is the same crossing, not
      // a third one of the cli's own.
      final naming = rooted().noteNaming;
      expect(naming.nameOf('winter_plans'), 'winter plans');
      expect(naming.fileBaseOf('winter plans'), 'winter_plans');
    });

    test('an unknown key is kept, not refused', () {
      folderSpeaks({
        'dailies': {'weeklyFolder': 'weeks'},
        'weekly': {'template': 'w.md'},
      });
      expect(rooted().dailiesFolder, 'dailies');
    });
  });
}
