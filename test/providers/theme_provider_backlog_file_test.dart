import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The place of the pile of lines with no day, as Settings leaves it: a word
/// in the folder's own config and nowhere else, because a file some other
/// program pipes into is one file of one folder rather than one file per
/// device looking at it. What that costs - a folder that cannot be written
/// keeps the pile where it was - is what these tests are mostly about.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory root;
  late IoFileStore store;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_backlog_file_');
    root = Directory('${tempDir.path}/Org')..createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    store = IoFileStore(root);
    StorageService().useStoreForTesting(store, private);
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  File confIn(String dir) =>
      File('${root.path}/$dir/${FolderConfig.fileName}');

  Map<String, Object?> writtenConfig([String dir = FolderConfig.dirName]) =>
      (jsonDecode(confIn(dir).readAsStringSync()) as Map)
          .cast<String, Object?>();

  /// The settings the app starts with, then a provider that has listened to
  /// its folder - which keeps its words in [folderJson], if it keeps any.
  Future<ThemeProvider> opened({
    Map<String, Object> prefsValues = const {},
    String dir = FolderConfig.dirName,
    String? folderJson,
  }) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    if (folderJson != null) {
      confIn(dir)
        ..createSync(recursive: true)
        ..writeAsStringSync(folderJson);
    }
    final provider = ThemeProvider();
    await provider.readFolderConfig(store);
    return provider;
  }

  group('a folder that speaks', () {
    test('answers for the pile with its own word', () async {
      final provider = await opened(
        folderJson: '{"backlog": {"file": "notes/Inbox.md"}}',
      );
      expect(provider.backlogFile, 'notes/Inbox.md');
    });

    test('says nothing, and the pile stays with the days', () async {
      final provider = await opened(
          folderJson: '{"dailies": {"folder": "notes/Dailies"}}');
      expect(provider.backlogFile, isNull);
    });

    test('an edit writes the word as its own, keeping the rest', () async {
      final provider = await opened(
        folderJson: '{"dailies": {"folder": "notes/Dailies"}}',
      );

      expect(await provider.setBacklogFile('notes/Inbox.md'), isTrue);
      expect(provider.backlogFile, 'notes/Inbox.md');
      final written = writtenConfig();
      expect(written['backlog'], {'file': 'notes/Inbox.md'});
      expect((written['dailies'] as Map)['folder'], 'notes/Dailies');
    });

    test('the word is normalised before it is trusted', () async {
      final provider = await opened(folderJson: '{}');
      expect(await provider.setBacklogFile(r' Inbox.md '), isTrue);
      expect(provider.backlogFile, 'Inbox.md');
      expect(writtenConfig()['backlog'], {'file': 'Inbox.md'});
    });

    test('back to the days unsays the word', () async {
      final provider = await opened(
        folderJson: '{"dailies": {"folder": "notes/Dailies"}, '
            '"backlog": {"file": "notes/Inbox.md"}}',
      );

      expect(await provider.setBacklogFile(null), isTrue);
      expect(provider.backlogFile, isNull);
      expect(writtenConfig().containsKey('backlog'), isFalse,
          reason: 'a default said out loud is a word the folder no longer '
              'needs, and a later move of the days would be stranded by it');
      expect((writtenConfig()['dailies'] as Map)['folder'], 'notes/Dailies');
    });

    test('a path outside the folder changes nothing and says so', () async {
      final provider = await opened(
        folderJson: '{"backlog": {"file": "notes/Inbox.md"}}',
      );

      await expectLater(provider.setBacklogFile('../Outside.md'),
          throwsA(isA<FormatException>()));
      expect(provider.backlogFile, 'notes/Inbox.md');
      expect(writtenConfig()['backlog'], {'file': 'notes/Inbox.md'});
    });

    test('a folder whose config cannot be written was not told', () async {
      // A file where the config folder wants to be: the word has nowhere to
      // go, and this setting has no copy in the device's own settings to
      // stand on, so the answer is that nothing happened - not a pile that
      // moved for an hour and came back on the next start.
      File('${root.path}/${FolderConfig.dirName}').writeAsStringSync('in the way');
      final provider = await opened();

      expect(await provider.setBacklogFile('Inbox.md'), isFalse);
      expect(provider.backlogFile, isNull);
    });
  });

  group('a folder that says nothing', () {
    test('is given its voice, and the word is the whole of it', () async {
      final provider = await opened(prefsValues: {
        AppConstants.dailiesPathKey: 'notes/Dailies',
      });

      expect(await provider.setBacklogFile('Inbox.md'), isTrue);
      expect(confIn(FolderConfig.dotDirName).existsSync(), isFalse);
      final written = writtenConfig();
      expect(written['backlog'], {'file': 'Inbox.md'});
      expect((written['dailies'] as Map)['folder'], 'notes/Dailies',
          reason: 'the first word writes the device\'s other words too, '
              'so a folder does not wake up half-explained');
    });

    test('the word is the folder\'s: another reading of the same folder '
        'hears it, with nothing remembered here', () async {
      // The days' folder remembers itself on this device until the folder
      // speaks; this one has no such memory, so the only place the word can
      // live is the config that came out of the first edit.
      final first = await opened();
      expect(await first.setBacklogFile('Inbox.md'), isTrue);

      final again = await opened();
      expect(again.backlogFile, 'Inbox.md');
    });
  });
}
