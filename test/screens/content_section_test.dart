import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/preferences/content_section.dart';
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

  bool stored() => SharedPrefsService.instance
          .getBool(AppConstants.notesOnlyInNotesChapterKey) ??
      false;

  Future<void> pumpTile(WidgetTester tester, ThemeProvider provider) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: Scaffold(body: NotesChapterTile())),
    ));
  }

  Switch aSwitch(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch));

  testWidgets('leaves a day that was never asked alone', (tester) async {
    final provider = await settings();
    addTearDown(provider.dispose);
    await pumpTile(tester, provider);

    expect(find.text('Limit unmarked notes to the Notes chapter'),
        findsOneWidget);
    expect(aSwitch(tester).value, isFalse);
  });

  testWidgets('keeps the day the settings asked for', (tester) async {
    final provider =
        await settings({AppConstants.notesOnlyInNotesChapterKey: true});
    addTearDown(provider.dispose);
    await pumpTile(tester, provider);

    expect(aSwitch(tester).value, isTrue);
  });

  testWidgets('writes what it is told, and says it back', (tester) async {
    final provider = await settings();
    addTearDown(provider.dispose);
    await pumpTile(tester, provider);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(stored(), isTrue);
    expect(aSwitch(tester).value, isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(stored(), isFalse);
    expect(aSwitch(tester).value, isFalse);
  });
}
