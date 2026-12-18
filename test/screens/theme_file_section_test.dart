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

/// The row a desktop's rule of light or dark is written from, and the one dialog
/// that holds all three parts of it. That rule is what a theme script has to get
/// right and what a person has to be able to check without opening anything, so
/// what is held here is what the row says, what the dialog writes, and what
/// happens when the three parts are written in one go.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File themeFile;
  const darkish = r'(?i)^dark$';

  setUp(() {
    // No beat: what is looked at here is a rule and the answer it gives, and a
    // beat is a timer begun by a startup no test can wait for - one that outlives
    // the test and is held against it as a failure. The answers are still had by
    // asking, which is what waiting on a real clock below amounts to.
    ThemeFileService().beatsAreWanted = false;
    tempDir = Directory.systemTemp.createTempSync('planetxt_theme_rule_');
    themeFile = File('${tempDir.path}/theme');
    StorageService().useStoreForTesting(
        IoFileStore(Directory('${tempDir.path}/Org')..createSync()),
        Directory('${tempDir.path}/private')..createSync());
  });

  tearDown(() {
    ThemeFileService().stop();
    ThemeFileService().beatsAreWanted = true;
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Map<String, Object> rule({String line = darkish, bool? trigger}) => {
        AppConstants.themeModeFileKey: themeFile.path,
        if (line.isNotEmpty) AppConstants.themeModeRegexKey: line,
        if (trigger != null) AppConstants.themeModeTriggerKey: trigger,
      };

  /// The settings the app starts with, and a provider that has already heard the
  /// file once: without that first answer the row would be showing a rule that
  /// has not answered yet, which is a state of its own and not the one being
  /// looked at here.
  Future<ThemeProvider> started(
    WidgetTester tester, [
    Map<String, Object> values = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(values);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    final provider = ThemeProvider();
    // The startup hears the named file, and a reading of a real file is real
    // input/output: it is let run off the test's clock rather than left to land
    // whenever a pump happens to yield, since the answer is what every test here
    // is stated against.
    await tester.runAsync(
        () => provider.setThemeFileRule(path: provider.themeModeFile));
    return provider;
  }

  /// Lets real work - a file read, a setting kept - finish off the fake clock,
  /// then lets the tree show what came of it.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pumpAndSettle();
  }

  Future<void> pumpRow(WidgetTester tester, ThemeProvider provider) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: Scaffold(body: ThemeFileTile())),
    ));
    // The row speaks of an answer, and the notice that there is one is still on
    // its way from the startup: the tree is let catch up before anything is said
    // about what it shows.
    await settle(tester);
  }

  /// Opens the rule's dialog.
  Future<void> openRule(WidgetTester tester) async {
    await tester.tap(find.text('Theme File'));
    await settle(tester);
  }

  /// One of the dialog's two fields, found by what it asks for or by what it
  /// holds: a hint is drawn only while a field is empty, so a field that already
  /// has words in it would be lost to a search through the words on the screen.
  Finder field(String words) => find.byWidgetPredicate((widget) =>
      widget is TextField &&
      (widget.decoration?.hintText == words ||
          widget.controller?.text == words));

  /// Taps something in the dialog, which is a scrollable column: a row scrolled
  /// out of sight is tapped where it is not, and the tap lands on whatever is
  /// drawn there instead - which reads as a control that does not work.
  Future<void> tapIn(WidgetTester tester, String words) async {
    await tester.ensureVisible(find.text(words));
    await tester.pumpAndSettle();
    await tester.tap(find.text(words));
  }

  /// Taps Save and takes what it wrote into the tree. A Save starts a reading of
  /// the file it was just given, and a reading begun inside a test's fake clock is
  /// not one that clock ever finishes, so the answer is asked for off the clock
  /// rather than waited on - the same asking the beat does a second later in the
  /// app, which is why nothing is being faked here beyond the patience.
  Future<void> saved(WidgetTester tester) async {
    await tapIn(tester, 'Save');
    await tester.runAsync(() => ThemeFileService().askNow());
    await tester.pumpAndSettle();
  }

  /// Types into one of the dialog's two fields.
  Future<void> type(WidgetTester tester, String words, String saying) async {
    await tester.enterText(field(words), saying);
    await tester.pump();
  }

  testWidgets('the row says the file it holds and nothing is waiting',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule());
    await pumpRow(tester, provider);

    expect(find.text(themeFile.path), findsOneWidget);
    // Nothing is waiting on anything, so nothing is complained about - and the
    // rule, not the switch, is what the window wears.
    expect(find.byIcon(Icons.report_problem_outlined), findsNothing);
    expect(provider.effectiveThemeMode, ThemeMode.dark);
  });

  testWidgets('a file with no pattern says which half is missing', (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule(line: ''));
    await pumpRow(tester, provider);

    expect(find.text('The file decides nothing until a pattern is set'),
        findsOneWidget);
    // The line is dark and the rule says nothing about it: the app keeps the
    // person's own switch rather than wearing a theme no rule was written.
    expect(provider.themeFileHasTheme, isFalse);
    expect(provider.effectiveThemeMode, ThemeMode.system);
  });

  testWidgets('a named file that is not there says where it looked',
      (tester) async {
    final provider = await started(tester, rule());
    await pumpRow(tester, provider);

    expect(find.text('Nothing to read: no file at ${themeFile.path}'),
        findsOneWidget);
  });

  testWidgets('the dialog opens with the rule written out in full',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule(trigger: false));
    await pumpRow(tester, provider);
    await openRule(tester);

    expect(find.text('Light or Dark From a File'), findsOneWidget);
    expect(
        tester.widget<TextField>(field(themeFile.path)).controller!.text,
        themeFile.path);
    expect(tester.widget<TextField>(field(darkish)).controller!.text, darkish);
    // Both triggers are there to weigh, in full rather than a bare switch: what
    // the other one brings is exactly what a person is choosing between.
    expect(find.text('Dark'), findsOneWidget);
    expect(
        find.text('A first line that matches makes the theme light, '
            'everything else makes it dark'),
        findsOneWidget);
    expect(
        tester
            .widget<RadioGroup<bool>>(find.byType(RadioGroup<bool>))
            .groupValue,
        isFalse,
        reason: 'the dialog opens on the trigger the rule has');
  });

  testWidgets('the dialog writes all three parts on one Save', (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester);
    await pumpRow(tester, provider);

    await openRule(tester);
    await type(tester, '~/.theme', themeFile.path);
    await type(tester, darkish, darkish);
    await tapIn(tester, 'Dark');
    await settle(tester);

    await saved(tester);

    expect(provider.themeModeFile, themeFile.path);
    expect(provider.themeModeRegex, darkish);
    expect(provider.themeModeTriggerIsDark, isTrue);
    // One rule, one answer: the file is matched under the pattern saved in the
    // same breath, so no frame in between wore a theme of the old rule's.
    expect(provider.themeFileHasTheme, isTrue);
    expect(provider.effectiveThemeMode, ThemeMode.dark);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('the pattern says what today\'s file would answer, as it is typed',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule(line: ''));
    await pumpRow(tester, provider);
    expect(find.text('The file decides nothing until a pattern is set'),
        findsOneWidget);

    await openRule(tester);
    await type(tester, darkish, 'nothing');
    expect(find.text('Right now, this pattern makes the app light'),
        findsOneWidget);

    await type(tester, darkish, darkish);
    expect(find.text('Right now, this pattern makes the app dark'),
        findsOneWidget);

    await saved(tester);

    // The rule is whole now, so the row that was waiting has nothing left to
    // say, and the theme the pattern previewed is the theme the app wears.
    expect(find.text('The file decides nothing until a pattern is set'),
        findsNothing);
    expect(provider.effectiveThemeMode, ThemeMode.dark);
  });

  testWidgets('the preview follows the trigger picked in the dialog',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester);
    await pumpRow(tester, provider);

    await openRule(tester);
    await type(tester, '~/.theme', themeFile.path);
    await type(tester, darkish, darkish);
    expect(find.text('Right now, this pattern makes the app dark'),
        findsOneWidget);

    // The rule being written is the one being asked about, trigger and all: a
    // preview of the rule on record would be answering a different question.
    await tapIn(tester, 'Light');
    await tester.pump();
    expect(find.text('Right now, this pattern makes the app light'),
        findsOneWidget);
  });

  testWidgets('a pattern that does not compile is said so and Save is shut',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule());
    await pumpRow(tester, provider);

    await openRule(tester);
    await type(tester, darkish, '(');

    expect(find.text('Not a valid regular expression'), findsOneWidget);
    // Nothing about the file is previewed from a pattern that asks nothing.
    expect(find.textContaining('Right now'), findsNothing);
    final save = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Save').first);
    expect(save.onPressed, isNull,
        reason: 'a rule that decides nothing is not worth a Save button');

    await saved(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(provider.themeModeRegex, darkish,
        reason: 'the broken one stayed in the field, where it can be mended');
  });

  testWidgets('use no file gives the switch back and keeps the pattern',
      (tester) async {
    themeFile.writeAsStringSync('dark\n');
    final provider = await started(tester, rule());
    await pumpRow(tester, provider);
    expect(provider.effectiveThemeMode, ThemeMode.dark);

    await openRule(tester);
    await tapIn(tester, 'Use no file');
    await settle(tester);

    expect(provider.themeModeFile, isEmpty);
    expect(provider.themeFileHasTheme, isFalse);
    expect(provider.effectiveThemeMode, ThemeMode.system);
    // A person putting the file aside to try their own switch for an hour has no
    // wish to retype a pattern afterwards.
    expect(provider.themeModeRegex, darkish);
  });

  testWidgets('the file field names where a ~ really means', (tester) async {
    final provider = await started(tester);
    await pumpRow(tester, provider);

    await openRule(tester);
    await type(tester, '~/.theme', '~/.theme');

    final home =
        Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
    expect(find.text('Reads $home/.theme'), findsOneWidget);
  });
}
