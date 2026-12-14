import 'dart:convert';
import 'dart:io';

import 'package:planetxt_cli/src/app_prefs.dart';
import 'package:planetxt_cli/src/config.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;
  late String path;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_prefs');
    path = '${temp.path}/shared_preferences.json';
  });
  tearDown(() => temp.deleteSync(recursive: true));

  AppPrefs prefs(Map<String, Object?> values) => AppPrefs(values, 'test');

  group('reading the app\'s own settings', () {
    test('no file holds nothing', () {
      expect(AppPrefs.readFile(path), isNull);
    });

    test('the wrapped Linux shape is unwrapped', () {
      File(path).writeAsStringSync(jsonEncode({'keys': {
        'flutter.storage_path': {'value': '/srv/Org', 'type': 'String'},
        'flutter.notes_only_in_notes_chapter': {
          'value': true,
          'type': 'Bool'
        },
        'flutter.theme_mode': {'value': 1, 'type': 'Int'},
      }}));

      final read = AppPrefs.readFile(path)!;
      expect(read.values['storage_path'], '/srv/Org');
      expect(read.values['notes_only_in_notes_chapter'], isTrue);
      expect(read.values['theme_mode'], 1);
    });

    test('the plain Windows shape is read as it stands', () {
      File(path).writeAsStringSync(
          jsonEncode({'flutter.storage_path': 'C:/Users/me/Org'}));

      expect(
          AppPrefs.readFile(path)!.values['storage_path'], 'C:/Users/me/Org');
    });

    test('broken JSON is named as such', () {
      File(path).writeAsStringSync('{keys:');
      expect(() => AppPrefs.readFile(path), throwsA(isA<CliFailure>()));
    });

    test('the macOS plist answers with its plain values', () {
      final plist = File('${temp.path}/fr.rvier.planetxt.plist')
        ..writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
\t<key>flutter.storage_path</key>
\t<string>/Users/me/Org &amp; Co</string>
\t<key>flutter.notes_only_in_notes_chapter</key>
\t<true/>
\t<key>flutter.widget_transparency</key>
\t<real>0.5</real>
\t<key>flutter.carry_over_prompt_date</key>
\t<integer>20261201</integer>
\t<key>flutter.widget_date</key>
\t<array><string>never read</string></array>
</dict>
</plist>
''');

      final read = AppPrefs.readPlistFile(plist.path)!;
      expect(read.values['storage_path'], '/Users/me/Org & Co');
      expect(read.values['notes_only_in_notes_chapter'], isTrue);
      expect(read.values['widget_transparency'], 0.5);
      expect(read.values['carry_over_prompt_date'], 20261201);
      // The array is no setting the cli would ever want.
      expect(read.values.containsKey('widget_date'), isFalse);
    });

    test('a binary plist holds nothing for the cli', () {
      final plist = File('${temp.path}/binary.plist')
        ..writeAsBytesSync([0x62, 0x70, 0x6c, 0x69, 0x73, 0x74]);

      expect(AppPrefs.readPlistFile(plist.path), isNull);
    });
  });

  group('the settings in the cli\'s words', () {
    test('what the cli can act on is translated, the rest stays out', () {
      final settings = prefs({
        'storage_path': '/srv/Org',
        'dailies_path': r'notes\Dailies',
        'daily_file_name_template': 'YYYY-MM-DD',
        'daily_template': '# My own day',
        'todo_header_regex': r'^#\s+Tasks',
        'event_header_regex': r'^#\s+Agenda',
        'log_header_regex': r'^#\s+Journal',
        'notes_header_regex': r'^#\s+Memo',
        'notes_only_in_notes_chapter': true,
        'theme_mode': 1,
        'widget_dark_theme': true,
      }).asCliSettings();

      expect(settings, {
        'root': '/srv/Org',
        'dailiesFolder': 'notes/Dailies',
        'dailyFileNameTemplate': 'YYYY-MM-DD',
        'dailyTemplate': '# My own day',
        'todoHeaderRegex': r'^#\s+Tasks',
        'eventHeaderRegex': r'^#\s+Agenda',
        'logHeaderRegex': r'^#\s+Journal',
        'notesHeaderRegex': r'^#\s+Memo',
        'notesOnlyInNotesChapter': true,
      });
    });

    test('an empty setting says nothing at all', () {
      expect(prefs({'storage_path': '  '}).asCliSettings(), isEmpty);
      expect(prefs({'dailies_path': ''}).asCliSettings(), isEmpty);
    });

    test('an outside dailies folder is refused by the app\'s key', () {
      expect(() => prefs({'dailies_path': '/etc'}).asCliSettings(),
          throwsA(isA<CliFailure>()));
      expect(() => prefs({'dailies_path': '../out'}).asCliSettings(),
          throwsA(isA<CliFailure>()));
    });

    test('a truth that is no truth is refused', () {
      expect(
          () => prefs({'notes_only_in_notes_chapter': 'yes'}).asCliSettings(),
          throwsA(isA<CliFailure>()));
    });

    test('a text that is no text is refused', () {
      expect(() => prefs({'daily_template': 7}).asCliSettings(),
          throwsA(isA<CliFailure>()));
    });
  });

  group('the app settings under the config file', () {
    test('they answer when the file says nothing', () {
      final missing = '${temp.path}/nowhere.json';
      final config = CliConfig.load(missing, appValues: {
        'root': '/from/app',
        'dailiesFolder': 'notes/Dailies',
        'dailyTemplate': '# My own day',
      });

      expect(config.root, '/from/app');
      expect(config.dailiesFolder, 'notes/Dailies');
      expect(config.dailyTemplate, '# My own day');
    });

    test('the file has the last word over them', () {
      final configPath = '${temp.path}/planetxt-cli.json';
      File(configPath).writeAsStringSync(jsonEncode({'root': '/from/file'}));

      final config = CliConfig.load(configPath,
          appValues: {'root': '/from/app', 'logHeaderRegex': '^# Journal'});

      expect(config.root, '/from/file');
      // What the file does not say the app still answers for.
      expect(config.logHeaderRegex, '^# Journal');
    });

    test('without them the template stays the app\'s own', () {
      expect(CliConfig.load('${temp.path}/nowhere.json').dailyTemplate,
          CliConfig.defaults.dailyTemplate);
    });
  });
}
