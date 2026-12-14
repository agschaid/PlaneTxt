import 'dart:convert';
import 'dart:io';

import 'package:planetxt_cli/src/config.dart';
import 'package:test/test.dart';

late Directory temp;
late String configPath;

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_config');
    configPath = '${temp.path}/planetxt-cli.json';
  });
  tearDown(() => temp.deleteSync(recursive: true));

  void writeConfig(String text) => File(configPath).writeAsStringSync(text);

  group('CliConfig', () {
    test('no file at all leaves every choice at the app default', () {
      final config = CliConfig.load(configPath);
      expect(config.root, isNull);
      expect(config.dailiesFolder, 'dailies');
      expect(config.dailyFileNameTemplate, 'YYYYMMDD');
      expect(config.logHeaderRegex, CliConfig.defaults.logHeaderRegex);
      expect(config.notesOnlyInNotesChapter, isFalse);
    });

    test('the file speaks, and the config answers', () {
      writeConfig(jsonEncode({
        'root': '/srv/Org',
        'dailyFileNameTemplate': 'YYYY/MM/DD',
        'logHeaderRegex': r'^#\s+Journal',
        'notesHeaderRegex': r'^#\s+Memo',
        'notesOnlyInNotesChapter': true,
      }));
      final config = CliConfig.load(configPath);
      expect(config.root, '/srv/Org');
      expect(config.dailyFileNameTemplate, 'YYYY/MM/DD');
      expect(config.logHeaderRegex, r'^#\s+Journal');
      expect(config.notesHeaderRegex, r'^#\s+Memo');
      expect(config.notesOnlyInNotesChapter, isTrue);
    });

    test('a key the config does not know is refused, not ignored', () {
      writeConfig(jsonEncode({'rood': '/srv/Org'}));
      expect(() => CliConfig.load(configPath), throwsA(isA<CliFailure>()));
    });

    test('broken JSON is named as such', () {
      writeConfig('{root:');
      expect(() => CliConfig.load(configPath), throwsA(isA<CliFailure>()));
    });

    test('a value of the wrong shape is refused', () {
      writeConfig(jsonEncode({'root': 7}));
      expect(() => CliConfig.load(configPath), throwsA(isA<CliFailure>()));
      writeConfig(jsonEncode({'notesOnlyInNotesChapter': 'yes'}));
      expect(() => CliConfig.load(configPath), throwsA(isA<CliFailure>()));
    });

    test('the dailies folder is read, normalised and kept inside', () {
      writeConfig(jsonEncode({'dailiesFolder': r'notes\Dailies/'}));
      expect(CliConfig.load(configPath).dailiesFolder, 'notes/Dailies');

      for (final outside in ['/etc', '../outside', r'C:\days', '.']) {
        writeConfig(jsonEncode({'dailiesFolder': outside}));
        expect(() => CliConfig.load(configPath),
            throwsA(isA<CliFailure>()));
      }
    });

    test('copyWith replaces the root and keeps the rest', () {
      final before = CliConfig(
        root: '/old',
        dailiesFolder: 'notes/Dailies',
        dailyFileNameTemplate: 'YYYY-MM-DD',
        notesOnlyInNotesChapter: true,
      );
      final after = before.copyWith(root: '/new');
      expect(after.root, '/new');
      expect(after.dailiesFolder, 'notes/Dailies');
      expect(after.dailyFileNameTemplate, 'YYYY-MM-DD');
      expect(after.notesOnlyInNotesChapter, isTrue);
    });
  });
}
