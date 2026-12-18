import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/preferences/storage_section.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// The settings the app starts with, then a provider to read them.
  Future<ThemeProvider> settings(
      [Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    return ThemeProvider();
  }

  Future<void> pumpSection(WidgetTester tester, ThemeProvider provider) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: Scaffold(body: StorageSection())),
    ));
  }

  ListTile dailiesTile(WidgetTester tester) => tester.widget<ListTile>(
        find
            .ancestor(
              of: find.text('Custom Dailies Folder'),
              matching: find.byType(ListTile),
            )
            .first,
      );

  testWidgets('the dailies tile waits for a custom storage folder',
      (tester) async {
    final provider = await settings();
    await pumpSection(tester, provider);

    expect(dailiesTile(tester).enabled, isFalse);
    // A disabled tile stays inert: no dialog opens.
    await tester.tap(find.text('Custom Dailies Folder'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a custom storage folder enables the tile, without a check',
      (tester) async {
    final provider =
        await settings({AppConstants.storagePathKey: '/tmp/Org'});
    await pumpSection(tester, provider);

    expect(dailiesTile(tester).enabled, isTrue);
    expect(find.text('notes/Dailies'), findsNothing);
    expect(find.byIcon(Icons.check), findsNothing);
    expect(
        find.text('Default: dailies folder in the storage folder'),
        findsOneWidget);
  });

  testWidgets('a chosen dailies folder shows the path and a green check',
      (tester) async {
    final provider = await settings({
      AppConstants.storagePathKey: '/tmp/Org',
      AppConstants.dailiesPathKey: 'notes/Dailies',
    });
    await pumpSection(tester, provider);

    expect(dailiesTile(tester).enabled, isTrue);
    expect(find.text('notes/Dailies'), findsOneWidget);
    final check = tester.widget<Icon>(find.byIcon(Icons.check));
    expect(check.color, Colors.green);
  });

  testWidgets('the dialog keeps an outside folder out', (tester) async {
    final provider =
        await settings({AppConstants.storagePathKey: '/tmp/Org'});
    await pumpSection(tester, provider);

    await tester.tap(find.text('Custom Dailies Folder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '../outside');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    expect(
        find.text('“../outside” is not a folder inside the storage folder'),
        findsOneWidget);
    // The dialog stays open for a fix, and nothing was stored.
    expect(find.byType(TextField), findsOneWidget);
    expect(provider.customDailiesPath, isNull);
  });

  ListTile backlogTile(WidgetTester tester) => tester.widget<ListTile>(
        find
            .ancestor(
              of: find.text('Backlog File'),
              matching: find.byType(ListTile),
            )
            .first,
      );

  testWidgets('the backlog tile waits for a custom storage folder too',
      (tester) async {
    final provider = await settings();
    await pumpSection(tester, provider);

    expect(backlogTile(tester).enabled, isFalse);
    await tester.tap(find.text('Backlog File'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('the pile names its file while it stands with the days',
      (tester) async {
    final provider = await settings({AppConstants.storagePathKey: '/tmp/Org'});
    await pumpSection(tester, provider);

    expect(find.text('With the days: dailies/backlog.md'), findsOneWidget);
    // The default is heard, not marked: nothing was chosen, and no word of
    // warning is owed for a file that sits where the app watches.
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.byIcon(Icons.visibility_off_outlined), findsNothing);
  });

  testWidgets('the dialog keeps an outside file out', (tester) async {
    final provider = await settings({AppConstants.storagePathKey: '/tmp/Org'});
    await pumpSection(tester, provider);

    await tester.tap(find.text('Backlog File'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '../outside.md');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    expect(
        find.text('“../outside.md” is not a file inside the storage folder'),
        findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(provider.backlogFile, isNull);
  });

  testWidgets('a file out of earshot is said while it is being typed',
      (tester) async {
    // Not after the save: a count that seems to lag the file it counts is
    // believed to be broken, and this is the reason it can.
    final provider = await settings({AppConstants.storagePathKey: '/tmp/Org'});
    await pumpSection(tester, provider);

    await tester.tap(find.text('Backlog File'));
    await tester.pumpAndSettle();
    expect(find.textContaining('is outside the days\' folder'), findsNothing);

    await tester.enterText(find.byType(TextField), 'notes/Inbox.md');
    await tester.pump();
    expect(find.textContaining('notes/Inbox.md is outside the days\' folder'),
        findsOneWidget);

    // A file in the days' folder itself is where the beat passes, and the
    // field emptied means that file: neither owes a warning.
    await tester.enterText(find.byType(TextField), 'dailies/Inbox.md');
    await tester.pump();
    expect(find.textContaining('is outside the days\' folder'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.textContaining('is outside the days\' folder'), findsNothing);
  });

  /// What the tile says about the pile comes from the folder, since the
  /// pile's place is one of the words a folder speaks for itself. These few
  /// therefore want a folder on disk saying them, which a widget test can
  /// only touch through [WidgetTester.runAsync]: outside it the file never
  /// answers, the fake clock waiting on an IO that never gets its turn.
  group('a folder that names the pile', () {
    late Directory tempDir;
    late Directory root;
    late IoFileStore store;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('planetxt_backlog_tile_');
      root = Directory('${tempDir.path}/Org')..createSync();
      store = IoFileStore(root);
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
    });

    /// A folder whose config sends the pile to [file], and a storage service
    /// that has read that word - the state the app stands in once Settings
    /// moved the pile, which is the moment the tile's mark has to be right.
    Future<ThemeProvider> folderSaying(
        WidgetTester tester, String file) async {
      late ThemeProvider provider;
      await tester.runAsync(() async {
        File('${root.path}/${FolderConfig.dirName}/${FolderConfig.fileName}')
          ..createSync(recursive: true)
          ..writeAsStringSync('{"backlog": {"file": "$file"}}');
        StorageService().useStoreForTesting(store, tempDir,
            backlogFile: file);
        provider = await settings({AppConstants.storagePathKey: root.path});
        await provider.readFolderConfig(store);
      });
      return provider;
    }

    testWidgets('a pile out of earshot is named, and marked', (tester) async {
      final provider = await folderSaying(tester, 'notes/Inbox.md');
      await pumpSection(tester, provider);

      expect(find.text('notes/Inbox.md'), findsOneWidget);
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });

    testWidgets('a pile still within reach is named without a mark',
        (tester) async {
      // The warning is about where the file lies, not about having chosen it:
      // a pile moved to the days' folder under another name costs nothing.
      final provider = await folderSaying(tester, 'dailies/Inbox.md');
      await pumpSection(tester, provider);

      expect(find.text('dailies/Inbox.md'), findsOneWidget);
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off_outlined), findsNothing);
    });
  });
}
