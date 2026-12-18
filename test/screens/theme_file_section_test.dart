import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/preferences/theme_file_section.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/services/theme_file_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The three rows a desktop's rule of light or dark is written with. That rule
/// is what a theme script has to get right and what a person has to be able to
/// read off the list without opening anything, so what is held here is what the
/// rows say - including what they say when the rule is not finished.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File themeFile;
  const darkish = r'(?i)^dark$';

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_theme_tiles_');
    themeFile = File('${tempDir.path}/theme');
    StorageService().useStoreForTesting(
        IoFileStore(Directory('${tempDir.path}/Org')..createSync()),
        Directory('${tempDir.path}/private')..createSync());
  });

  tearDown(() {
    ThemeFileService().stop();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Map<String, Object> rule({String line = darkish, bool? trigger}) => {
        AppConstants.themeModeFileKey: themeFile.path,
        if (line.isNotEmpty) AppConstants.themeModeRegexKey: line,
        if (trigger != null) AppConstants.themeModeTriggerKey: trigger,
      };

  /// Lets real work - a file read, a setting kept - finish off the fake clock,
  /// lets the tree show it, and takes the beat that work started off the clock
  /// last. A beat begun while the tree is being pumped is a timer the test is
  /// failed for afterwards rather than anything it came to look at, and the
  /// pumping is what gives a beat the chance to begin.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pumpAndSettle();
    ThemeFileService().stopTheBeat();
  }

  /// The settings the app starts with, and a provider that has already heard the
  /// file once: without that first answer the rows would be showing a rule that
  /// has not answered yet, which is a state of its own and not the one being
  /// looked at here.
  Future<ThemeProvider> started(
    WidgetTester tester, [
    Map<String, Object> values = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(values);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    final provider = ThemeProvider();
    await tester.runAsync(
        () => provider.setThemeModeFile(provider.themeModeFile));
    return provider;
  }

  Future<void> pumpTiles(WidgetTester tester, ThemeProvider provider) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: Scaffold(body: ThemeFileTiles())),
    ));
    // The provider's own startup read lands on the real clock too, and it is a
    // reading that starts a beat of its own.
    await settle(tester);
  }

  /// Opens one of the rows' dialogs.
  Future<void> openRow(WidgetTester tester, String title) async {
    await tester.tap(find.text(title));
    await settle(tester);
  }

  ListTile tile(WidgetTester tester, String title) => tester.widget<ListTile>(
        find
            .ancestor(
              of: find.text(title),
              matching: find.byType(ListTile),
            )
            .first,
      );

  testWidgets('the three rows say the rule as it stands, without a tap',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule(trigger: false));
    await pumpTiles(tester, provider);

    expect(tile(tester, 'Theme File').subtitle, isNotNull);
    expect(find.text(themeFile.path), findsOneWidget);
    expect(find.text('A match means light'), findsOneWidget);
    expect(find.text(darkish), findsOneWidget);
    // Nothing is waiting on anything, so nothing is complained about.
    expect(find.byIcon(Icons.report_problem_outlined), findsNothing);
    // The trigger is light and the line matched, so the app wears light: the
    // trigger, not the word in the file, is what says which theme a match brings.
    expect(provider.effectiveThemeMode, ThemeMode.light);
  });

  testWidgets('a file with no pattern says which half is missing',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule(line: ''));
    await pumpTiles(tester, provider);

    expect(find.text('Not set'), findsOneWidget);
    expect(find.text('The file decides nothing until a pattern is set'),
        findsOneWidget);
    // The line is dark and the rule says nothing about it: the app keeps the
    // person's own switch rather than wearing a theme no rule was written.
    expect(provider.effectiveThemeMode, ThemeMode.system);
  });

  testWidgets('a named file that is not there says where it looked',
      (tester) async {
    final provider = await started(tester, rule());
    await pumpTiles(tester, provider);

    expect(find.text('Nothing to read: no file at ${themeFile.path}'),
        findsOneWidget);
  });

  testWidgets('the trigger row offers both halves and remembers the pick',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule());
    await pumpTiles(tester, provider);

    await openRow(tester, 'Theme Trigger');
    // Both choices are readable in full rather than a bare switch: what the
    // other one brings is exactly what a person is weighing.
    expect(find.text('Dark trigger'), findsOneWidget);
    expect(find.text('Light trigger'), findsOneWidget);
    expect(
        find.text('A first line that matches makes the theme light, '
            'everything else makes it dark'),
        findsOneWidget);

    await tester.tap(find.text('Light trigger'));
    // Flipping the trigger starts a hearing of its own - the rule is re-asked,
    // and the beat that goes with it belongs to the fake clock.
    await settle(tester);

    expect(provider.themeModeTriggerIsDark, isFalse);
    expect(find.text('A match means light'), findsOneWidget);
  });

  testWidgets('the pattern row says what the file would answer, as it is typed',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule(line: ''));
    await pumpTiles(tester, provider);
    expect(find.text('The file decides nothing until a pattern is set'),
        findsOneWidget);

    await openRow(tester, 'Theme Pattern');
    await tester.enterText(find.byType(TextField), darkish);
    await tester.pump();

    expect(find.text('Right now, this pattern makes the app dark'),
        findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(provider.themeModeRegex, darkish);
    // The rule is whole now, so the row that was waiting has nothing left to
    // say, and the theme the pattern previewed is the theme the app wears.
    expect(find.text('The file decides nothing until a pattern is set'),
        findsNothing);
    expect(provider.effectiveThemeMode, ThemeMode.dark);
  });

  testWidgets('a pattern that does not compile is said so and not saved',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule());
    await pumpTiles(tester, provider);

    await openRow(tester, 'Theme Pattern');
    await tester.enterText(find.byType(TextField), '(');
    await tester.pump();

    expect(find.text('Not a valid regular expression'), findsOneWidget);
    // Nothing about the file is previewed from a pattern that asks nothing.
    expect(find.textContaining('Right now'), findsNothing);

    await tester.tap(find.text('Save'));
    await settle(tester);

    // The dialog stays open where the mistake is, with the previous pattern
    // still the rule: a broken one decides nothing, and a row naming a rule that
    // decides nothing is the confusion this whole screen is written against.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(provider.themeModeRegex, darkish);
  });

  testWidgets('the file row names where a ~ really means', (tester) async {
    final provider = await started(tester);
    await pumpTiles(tester, provider);

    await openRow(tester, 'Theme File');
    await tester.enterText(find.byType(TextField), '~/.theme');
    await tester.pump();

    final home =
        Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
    expect(find.text('Reads $home/.theme'), findsOneWidget);
  });
}
