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

  group('what the cli looks up in the app\'s settings', () {
    test('only the root the app was told to work in', () {
      final settings = prefs({
        'storage_path': '/srv/Org',
        'theme_mode': 1,
        'widget_dark_theme': true,
      }).asCliSettings();
      expect(settings, {'root': '/srv/Org'});
    });

    test('what the files are is no longer read from here', () {
      // The folder says all of that itself, in its .planetxt.json.
      final settings = prefs({
        'dailies_path': 'notes/Dailies',
        'daily_file_name_template': 'YYYY-MM-DD',
        'daily_template': '# My own day',
        'todo_header_regex': r'^#\s+Tasks',
        'notes_only_in_notes_chapter': true,
      }).asCliSettings();
      expect(settings, isEmpty);
    });

    test('an empty root says nothing at all', () {
      expect(prefs({'storage_path': '  '}).asCliSettings(), isEmpty);
      expect(prefs({}).asCliSettings(), isEmpty);
    });

    test('a root that is no root is refused by the app\'s key', () {
      expect(() => prefs({'storage_path': 7}).asCliSettings(),
          throwsA(isA<CliFailure>()));
    });
  });

  group('the app settings under the config file', () {
    test('they answer when the file says nothing', () {
      final missing = '${temp.path}/nowhere.json';
      final config = CliConfig.load(missing,
          appValues: {'root': '/from/app'});

      expect(config.root, '/from/app');
    });

    test('the file has the last word over them', () {
      final configPath = '${temp.path}/planetxt-cli.json';
      File(configPath).writeAsStringSync(jsonEncode({'root': '/from/file'}));

      final config = CliConfig.load(
          configPath, appValues: {'root': '/from/app'});

      expect(config.root, '/from/file');
    });

    test('without them the template stays the app\'s own', () {
      expect(CliConfig.load('${temp.path}/nowhere.json').dailyTemplate,
          CliConfig.defaults.dailyTemplate);
    });
  });
}
