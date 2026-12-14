import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';

/// The app-private folder is a fallback, not a demand. Linux asks the
/// `xdg-user-dir` helper for the documents directory, which is absent
/// where xdg-user-dirs is not installed; the app must then still open the
/// storage folder the user chose. The platform is answered here through
/// the plugin's own method channel, so nothing in the service is shaped
/// for the test.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.flutter.io/path_provider');

  late Directory tempDir;
  late Directory chosen;

  /// Answers the platform's directory calls as a machine where the
  /// documents directory is missing and the support one is [support].
  void platformWithoutDocuments({String? support}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return support;
      return null;
    });
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_private_root_');
    chosen = Directory('${tempDir.path}/Org')..createSync();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  group('a machine without a documents directory', () {
    setUp(() => platformWithoutDocuments());

    test('the chosen storage folder opens as ever', () async {
      await StorageService().initializeDirectories(customPath: chosen.path);

      expect(StorageService().isInitialized, isTrue);
      expect(StorageService().storageAccessLost, isFalse);
      expect(Directory('${chosen.path}/dailies').existsSync(), isTrue);
      expect(Directory('${chosen.path}/archives').existsSync(), isTrue);
      expect(Directory('${chosen.path}/notes').existsSync(), isTrue);
    });

    test('and the caches live beside the days', () async {
      await StorageService().initializeDirectories(customPath: chosen.path);

      expect(StorageService().cacheFilePath('._daily_cache.json'),
          '${chosen.path}/._daily_cache.json');
    });

    test('a folder that works with nothing else says so plainly', () async {
      // Nothing private to fall back to: the unusable choice is refused
      // by name rather than crashing on a missing directory.
      await expectLater(
        StorageService().initializeDirectories(
            customPath: '${tempDir.path}/nowhere'),
        throwsA(isA<InitializationException>()),
      );
    });
  });

  test('the support directory stands in for the documents one', () async {
    final support = Directory('${tempDir.path}/support')..createSync();
    platformWithoutDocuments(support: support.path);

    await StorageService().initializeDirectories(customPath: chosen.path);

    expect(StorageService().cacheFilePath('._daily_cache.json'),
        '${support.path}/._daily_cache.json');
  });

  test('a machine that has a documents directory keeps using it', () async {
    final documents = Directory('${tempDir.path}/documents')..createSync();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return documents.path;
      }
      return null;
    });

    await StorageService().initializeDirectories(customPath: chosen.path);

    expect(StorageService().cacheFilePath('._daily_cache.json'),
        '${documents.path}/._daily_cache.json');
  });
}
