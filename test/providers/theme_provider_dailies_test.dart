import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// The settings the app starts with, then a provider to read them.
  Future<ThemeProvider> settings(
      [Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    return ThemeProvider();
  }

  String? stored() =>
      SharedPrefsService.instance.getString(AppConstants.dailiesPathKey);

  group('custom dailies folder setting', () {
    test('starts without one', () async {
      final provider = await settings();
      expect(provider.customDailiesPath, isNull);
    });

    test('reads the stored folder', () async {
      final provider =
          await settings({AppConstants.dailiesPathKey: 'notes/Dailies'});
      expect(provider.customDailiesPath, 'notes/Dailies');
    });

    test('sets, normalises and stores the typed folder', () async {
      final provider =
          await settings({AppConstants.storagePathKey: '/tmp/Org'});

      final folder = await provider.setCustomDailiesPath(r' notes\Dailies/ ');

      expect(folder, 'notes/Dailies');
      expect(provider.customDailiesPath, 'notes/Dailies');
      expect(stored(), 'notes/Dailies');
    });

    test('an empty folder means the default again', () async {
      final provider = await settings({
        AppConstants.storagePathKey: '/tmp/Org',
        AppConstants.dailiesPathKey: 'notes/Dailies',
      });

      expect(await provider.setCustomDailiesPath('  '), isNull);
      expect(provider.customDailiesPath, isNull);
      expect(stored(), isNull);
    });

    test('an outside folder changes nothing', () async {
      final provider = await settings({
        AppConstants.storagePathKey: '/tmp/Org',
        AppConstants.dailiesPathKey: 'notes/Dailies',
      });

      await expectLater(provider.setCustomDailiesPath('/etc'),
          throwsA(isA<FormatException>()));
      expect(provider.customDailiesPath, 'notes/Dailies');
      expect(stored(), 'notes/Dailies');
    });

    test('resetting the storage folder forgets the dailies folder', () async {
      final raw = await settings({
        AppConstants.storagePathKey: '/tmp/Org',
        AppConstants.dailiesPathKey: 'notes/Dailies',
      });
      await raw.setStoragePath(null);
      expect(raw.customDailiesPath, isNull);
      expect(stored(), isNull);

      final saf = await settings({
        AppConstants.storageTreeUriKey: 'content://tree',
        AppConstants.dailiesPathKey: 'notes/Dailies',
      });
      await saf.setStorageTree(null, null);
      expect(saf.customDailiesPath, isNull);
      expect(stored(), isNull);
    });
  });
}
