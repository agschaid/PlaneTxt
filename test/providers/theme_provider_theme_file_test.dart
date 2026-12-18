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
/// file. What matters here is not that the file is obeyed - it is, and that is
/// the small part - but that the choice made on screen survives being put aside,
/// so that clearing the path gives back the theme it was left in.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File themeFile;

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

  /// The settings the app starts with, and a provider that has had the moment
  /// it needs: the file is read at startup rather than guessed at, so its first
  /// answer arrives just after the provider is built.
  Future<ThemeProvider> opened(
      {Map<String, Object> prefsValues = const {}}) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    final provider = ThemeProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return provider;
  }

  group('no file named', () {
    test('the switch on screen answers as it always did', () async {
      final provider = await opened();
      expect(provider.themeModeFile, isEmpty);
      expect(provider.themeDecidesFromFile, isFalse);
      expect(provider.effectiveThemeMode, ThemeMode.system);

      await provider.setThemeMode(ThemeMode.dark);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });

    test('is named nothing when the field is empty, on any machine',
        () async {
      // The setting is a desktop's and the screen that writes it is not shown
      // elsewhere; the field being empty is the state every phone is in, and
      // the state a desktop is put back into by the dialog's own button.
      final provider = await opened(prefsValues: {
        AppConstants.themeModeFileKey: '   ',
      });
      expect(provider.themeModeFile, isEmpty);
      expect(provider.themeDecidesFromFile, isFalse);
      expect(provider.effectiveThemeMode, ThemeMode.system);
    });
  });

  group('a file named', () {
    test('is obeyed, and the switch keeps what it was picked as', () async {
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened(prefsValues: {
        AppConstants.themeModeFileKey: themeFile.path,
      });

      expect(provider.themeDecidesFromFile, isTrue);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
      // The choice is kept rather than overwritten: a person who set the switch
      // to light and later clears the path gets light back, not whatever the
      // file happened to answer last.
      expect(provider.themeMode, ThemeMode.system);
    });

    test('obeys while the file says dark and stops when it says light',
        () async {
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened(prefsValues: {
        AppConstants.themeModeFileKey: themeFile.path,
      });
      await provider.setThemeMode(ThemeMode.light);
      expect(provider.effectiveThemeMode, ThemeMode.dark);

      themeFile.writeAsStringSync('light\n');
      await ThemeFileService().askNow();
      expect(provider.effectiveThemeMode, ThemeMode.light);
      expect(provider.themeMode, ThemeMode.light);
    });

    test('an empty file, or none at all, is light rather than an opinion',
        () async {
      final provider = await opened(prefsValues: {
        AppConstants.themeModeFileKey: themeFile.path,
      });
      await provider.setThemeMode(ThemeMode.dark);
      // Dark on the switch, and light in the window: the file was named, and it
      // is not there. Greyed out, which is the settings row's business.
      expect(provider.effectiveThemeMode, ThemeMode.light);

      themeFile.writeAsStringSync('');
      await provider.setThemeModeFile(themeFile.path);
      expect(provider.effectiveThemeMode, ThemeMode.light);

      themeFile.writeAsStringSync('dark\n');
      await ThemeFileService().askNow();
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });

    test('clearing the path hands the switch back as it was left', () async {
      themeFile.writeAsStringSync('dark\n');
      final provider = await opened(prefsValues: {
        AppConstants.themeModeFileKey: themeFile.path,
      });
      await provider.setThemeMode(ThemeMode.light);
      expect(provider.effectiveThemeMode, ThemeMode.dark);

      await provider.setThemeModeFile('');

      expect(provider.themeModeFile, isEmpty);
      expect(provider.themeDecidesFromFile, isFalse);
      expect(provider.effectiveThemeMode, ThemeMode.light);
      expect(SharedPrefsService.instance.getString(
          AppConstants.themeModeFileKey), isNull);
    });

    test('is named as it was typed, and heard from where that really is',
        () async {
      // The field keeps what the person wrote, spaces excepted: a setting that
      // rewrites a path behind their back shows words they do not recognise as
      // their own. Resolving it is the hearing's business, done the same way
      // from the same words.
      final provider = await opened();
      await provider.setThemeModeFile('  ${themeFile.path}  ');
      themeFile.writeAsStringSync('dark\n');
      await ThemeFileService().askNow();

      expect(provider.themeModeFile, themeFile.path);
      expect(provider.effectiveThemeMode, ThemeMode.dark);
    });
  });
}
