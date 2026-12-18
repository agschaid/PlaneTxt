import 'dart:io';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/services/theme_file_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The theme the window wears when a desktop has been told light or dark by a
/// file, a pattern and a trigger. What matters here is not that the rule is
/// obeyed - it is, and that is the small part - but the two ways it can be half
/// a rule, and that the choice made on screen survives being put aside so that
/// clearing the path gives back the theme it was left in.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File themeFile;
  const darkish = r'(?i)^dark$';

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_theme_provider_');
    themeFile = File('${tempDir.path}/theme');
    StorageService().useStoreForTesting(
        IoFileStore(Directory('${tempDir.path}/Org')..createSync()),
        Directory('${tempDir.path}/private')..createSync());
  });

  tearDown(() {
    ThemeFileService().stop();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// The settings the app starts with, and a provider that has had the moment it
  /// needs: the file is read at startup rather than guessed at, so its first
  /// answer arrives just after the provider is built.
  Future<ThemeProvider> opened(
      {Map<String, Object> prefsValues = const {}}) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    final provider = ThemeProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return provider;
  }

  Map<String, Object> rule({String line = darkish, bool? trigger}) => {
        AppConstants.themeModeFileKey: themeFile.path,
        if (line.isNotEmpty) AppConstants.themeModeRegexKey: line,
        if (trigger != null) AppConstants.themeModeTriggerKey: trigger,
      };

  group('no file named', () {
    test('the switch on screen answers as it always did', () async {
      final provider = await opened();
      expect(provider.themeModeFile, isEmpty);
      expect(provider.themeFileHasTheme, isFalse);
      expect(provider.themeFileSilence, isNull);
      expect(provider.effectiveThemeMode, ThemeMode.system);

      await provider.setThemeMode(ThemeMode.dark);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });

    test('is named nothing when the field is empty, on any machine', () async {
      // The setting is a desktop's and the screen that writes it is not shown
      // elsewhere; the field being empty is the state every phone is in, and the
      // state a desktop is put back into by the dialog's own button.
      final provider = await opened(prefsValues: {
        AppConstants.themeModeFileKey: '   ',
        AppConstants.themeModeRegexKey: darkish,
      });
      expect(provider.themeModeFile, isEmpty);
      expect(provider.themeFileHasTheme, isFalse);
      expect(provider.effectiveThemeMode, ThemeMode.system);
    });
  });

  group('a rule with a hole in it', () {
    test('a file with no pattern says nothing and leaves the switch in hand',
        () async {
      // The case REMINDERS asked for a regex "set too" is really about: a person
      // who named a file and never wrote the pattern must not be handed a theme
      // made of whatever the first line happened to hold.
      themeFile.writeAsStringSync('dark\n');
      final provider =
          await opened(prefsValues: rule(line: ''));
      await provider.setThemeMode(ThemeMode.dark);

      expect(provider.themeFileHasTheme, isFalse);
      expect(provider.themeFileSilence, ThemeFileSilence.noPattern);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });

    test('a pattern that does not compile is kept and says nothing', () async {
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened();
      await provider.setThemeFileRule(regex: '(', path: themeFile.path);

      // Kept rather than refused: the field is where a broken pattern is caught,
      // with the words still in front of the person who wrote them.
      expect(provider.themeModeRegex, '(');
      expect(provider.themeFileHasTheme, isFalse);
      expect(provider.themeFileSilence, ThemeFileSilence.noPattern);
    });

    test('a named file that is not there says nothing, on either trigger',
        () async {
      // The half that a toggle flips quietly into: with the trigger on light, a
      // missing file taken as an answer would be an order to go dark, and a dark
      // theme out of nothing is the thing this feature exists to make impossible.
      for (final darkTrigger in [true, false]) {
        final provider = await opened(
            prefsValues: rule(trigger: darkTrigger));
        await provider.setThemeMode(ThemeMode.light);

        expect(provider.themeFileHasTheme, isFalse,
            reason: 'a missing file answers nothing, trigger or no trigger');
        expect(provider.themeFileSilence, ThemeFileSilence.noFile);
        expect(provider.effectiveThemeMode, ThemeMode.light);
        ThemeFileService().stop();
      }
    });
  });

  group('a whole rule', () {
    test('wears the trigger on a match and the other theme without one',
        () async {
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened(prefsValues: rule());
      await provider.setThemeMode(ThemeMode.system);

      expect(provider.themeFileHasTheme, isTrue);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
      // The choice is kept rather than overwritten: clearing the rule later
      // gives back what the switch was left holding.
      expect(provider.themeMode, ThemeMode.system);

      themeFile.writeAsStringSync('Adwaita\n');
      await ThemeFileService().askNow();
      expect(provider.effectiveThemeMode, ThemeMode.light);
    });

    test('a light trigger turns the same file the other way round', () async {
      // The whole of why the toggle is asked for: a script that prints the name
      // of its light theme is as common as one that prints a dark one.
      themeFile.writeAsStringSync('light\n');
      final provider =
          await opened(prefsValues: rule(trigger: false));

      expect(provider.effectiveThemeMode, ThemeMode.dark);

      themeFile.writeAsStringSync('dark\n');
      await ThemeFileService().askNow();
      expect(provider.effectiveThemeMode, ThemeMode.light);
    });

    test('the trigger is remembered, and moves the theme with no file at all',
        () async {
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened(prefsValues: rule());
      expect(provider.effectiveThemeMode, ThemeMode.dark);

      await provider.setThemeFileRule(dark: false);

      expect(provider.themeModeTriggerIsDark, isFalse);
      expect(SharedPrefsService.instance
          .getBool(AppConstants.themeModeTriggerKey), isFalse);
      // The answer the file gave is untouched; only what it means has moved, so
      // a theme can change from a settings row alone.
      expect(provider.effectiveThemeMode, ThemeMode.light);
    });

    test('a trigger saved beside the rule it already has asks nothing again',
        () async {
      // The dialog writes all three parts whatever moved, so a Save that only
      // changed which theme a match brings hands over a path and a pattern nobody
      // touched. The answer the file gave under those words is the answer: a
      // hearing started afresh would put the switch aside until it landed, which
      // is a window flashing for a radio button.
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened(prefsValues: rule());
      expect(provider.effectiveThemeMode, ThemeMode.dark);

      await provider.setThemeFileRule(
          path: themeFile.path, regex: darkish, dark: false);

      expect(provider.themeFileHasTheme, isTrue,
          reason: 'the answer on hand is kept rather than waited for again');
      expect(provider.effectiveThemeMode, ThemeMode.light);
    });

    test('an empty file is a line that does not match, which is an answer',
        () async {
      // Empty is a thing a script leaves behind and is not the same as the file
      // being gone: the rule has the theme, and says the other one.
      themeFile.writeAsStringSync('');
      final provider = await opened(prefsValues: rule());

      expect(provider.themeFileHasTheme, isTrue);
      expect(provider.effectiveThemeMode, ThemeMode.light);
    });

    test('clearing the path hands the switch back as it was left', () async {
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened(prefsValues: rule());
      await provider.setThemeMode(ThemeMode.light);
      expect(provider.effectiveThemeMode, ThemeMode.dark);

      await provider.setThemeFileRule(path: '');

      expect(provider.themeModeFile, isEmpty);
      expect(provider.themeFileHasTheme, isFalse);
      expect(provider.effectiveThemeMode, ThemeMode.light);
      expect(SharedPrefsService.instance
          .getString(AppConstants.themeModeFileKey), isNull);
      // The rest of the rule is kept: a person clearing the path to try the
      // switch for an hour has no wish to rewrite a pattern afterwards.
      expect(provider.themeModeRegex, darkish);
    });

    test('is kept as typed, spaces excepted', () async {
      // A setting that rewrites a path or a pattern behind a person's back shows
      // them words they do not recognise as their own.
      final provider = await opened();
      themeFile.writeAsStringSync('dark\n');
      await provider.setThemeFileRule(
          path: '  ${themeFile.path}  ', regex: '  $darkish  ');

      expect(provider.themeModeFile, themeFile.path);
      expect(provider.themeModeRegex, darkish);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });

    test('follows a pattern written after the file was already being heard',
        () async {
      // The order the dialog is filled in when a person saves a path and comes
      // back for the pattern: the beat starts on the first Save and the second
      // one is what starts the file answering.
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened();
      await provider.setThemeFileRule(path: themeFile.path);
      expect(provider.themeFileHasTheme, isFalse);

      await provider.setThemeFileRule(regex: darkish);

      expect(provider.themeFileHasTheme, isTrue);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });

    test('a trigger saved in the same breath as the rule is not all it writes',
        () async {
      // What a Save from the dialog really writes: all three at once, including
      // the trigger, which on its own would need no reading at all. A write that
      // saw the trigger and stopped there left the file unheard and the switch
      // put aside for a rule that was never asked.
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened();
      await provider.setThemeFileRule(
          path: themeFile.path, regex: darkish, dark: true);

      expect(provider.themeModeTriggerIsDark, isTrue);
      expect(provider.themeFileHasTheme, isTrue);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });
  });

  group('the field alone', () {
    test('tells a broken pattern from a sound one while it is typed', () {
      expect(ThemeProvider.patternIsSound(''), isTrue);
      expect(ThemeProvider.patternIsSound(r'(?i)^dark$'), isTrue);
      expect(ThemeProvider.patternIsSound('('), isFalse);
      expect(ThemeProvider.patternIsSound(r'[z-a]'), isFalse);
    });
  });
}
