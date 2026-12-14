import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/preferences/storage_section.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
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
}
