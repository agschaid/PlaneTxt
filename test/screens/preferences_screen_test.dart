import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/providers/week_provider.dart';
import 'package:planetxt/screens/preferences_screen.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// The page as the app shows it, on a device that either has Android's
  /// surfaces or does not.
  ///
  /// Tall rather than phone-sized on purpose: a `ListView` builds only what sits
  /// near its viewport, and the whole question here is the order of sections a
  /// phone would not have laid out at all.
  Future<void> pumpPage(WidgetTester tester, {required bool android}) async {
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    // The About section asks the platform what version is installed, and a test
    // has no platform to ask: a version is answered here rather than the page
    // being left to fail over it.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/package_info'),
            (call) async => const {
                  'version': '2.4.0',
                  'buildNumber': '1',
                  'packageName': 'fr.rvier.planetxt',
                  'appSignature': null,
                });
    final theme = ThemeProvider();
    final shortcuts = NotesShortcutsProvider();
    final week = WeekProvider();
    addTearDown(theme.dispose);
    addTearDown(shortcuts.dispose);
    addTearDown(week.dispose);
    tester.view.physicalSize = const Size(900, 5000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: theme),
        ChangeNotifierProvider.value(value: shortcuts),
        ChangeNotifierProvider.value(value: week),
      ],
      child: MaterialApp(home: PreferencesScreen(hasAndroidSurfaces: android)),
    ));
    // The version line asks the platform for a package info no test answers; the
    // page is drawn while it waits, so one pump and no settling.
    await tester.pump();
  }

  bool shown(WidgetTester tester, String heading) =>
      find.text(heading).evaluate().isNotEmpty;

  double yOf(WidgetTester tester, String heading) =>
      tester.getTopLeft(find.text(heading)).dy;

  /// Everything this page is known to head, that the build put on screen, in the
  /// order a person reads it.
  ///
  /// Spelled as the English of `app_en.arb` rather than as keys, as the rest of
  /// the screen tests do; a heading renamed there fails here, which is the point.
  List<String> headings(WidgetTester tester) {
    const known = [
      'Appearance',
      'Reminders',
      'Storage',
      'Daily Files',
      'Header Preferences',
      'Content',
      'A terminal editor',
      'Read-Only Tile',
      'Widget',
      'About',
    ];
    final read = known.where((heading) => shown(tester, heading)).toList()
      ..sort((a, b) => yOf(tester, a).compareTo(yOf(tester, b)));
    return read;
  }

  group('the settings page', () {
    testWidgets('opens on appearance and ends on about', (tester) async {
      await pumpPage(tester, android: false);

      final read = headings(tester);
      expect(read.first, 'Appearance');
      expect(read.last, 'About');
      expect(read, containsAll(['Reminders', 'Storage', 'Daily Files']));
    });

    testWidgets('keeps the folders within reach out of content',
        (tester) async {
      // The choosing was first filed under Content, beside the switch about
      // where notes may go, and moved out: what is ticked there is not a rule
      // about the notes but a list of what the shade opens. So the row has to
      // stand under its own heading, which is what this says - a row that
      // drifted back would still be on the page and only be out of place here.
      await pumpPage(tester, android: true);

      expect(yOf(tester, 'Read-Only Tile'), lessThan(yOf(tester, 'Widget')));
      expect(yOf(tester, 'Folders within reach'),
          greaterThan(yOf(tester, 'Read-Only Tile')));
      expect(
          yOf(tester, 'Folders within reach'), lessThan(yOf(tester, 'Widget')));
    });

    testWidgets('puts the tile after the content and before the widget',
        (tester) async {
      await pumpPage(tester, android: true);

      expect(headings(tester), [
        'Appearance',
        'Reminders',
        'Storage',
        'Daily Files',
        'Header Preferences',
        'Content',
        'A terminal editor',
        'Read-Only Tile',
        'Widget',
        'About',
      ]);
    });

    testWidgets('offers no shade and no launcher widget elsewhere',
        (tester) async {
      // Both sections are the Android pair, and the page says so: on a desktop
      // the tile has no shade to sit in and the widget no launcher to sit on, so
      // two headings about things that cannot happen are two headings too many.
      await pumpPage(tester, android: false);

      expect(find.text('Read-Only Tile'), findsNothing);
      expect(find.text('Widget'), findsNothing);
      expect(find.text('Folders within reach'), findsNothing);
      expect(headings(tester), isNot(contains('Read-Only Tile')));
      expect(headings(tester), contains('About'));
    });
  });
}
