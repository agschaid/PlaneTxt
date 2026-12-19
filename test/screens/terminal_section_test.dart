/// The terminal editor's settings as the preferences page first sees them.
///
/// Separate file on purpose: the question this asks is what the settings look
/// like when no folder has been opened yet, and the store is a singleton that
/// every other test here hands a folder to.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/preferences/terminal_section.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/widgets/terminal_editor/terminal_editor.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
  });

  testWidgets('the switch is offered although no folder has been opened yet',
      (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: TerminalEditorSection()),
      ),
    ));

    if (!terminalEditorAvailable) {
      // A phone or a browser: not a moment's answer, the build's, and nothing
      // about a folder is involved in that.
      expect(find.byType(SwitchListTile), findsNothing);
      return;
    }

    // The settings page is a tab in an `IndexedStack`: it is built at startup,
    // while storage is still opening, and nothing tells it when a folder
    // arrives. So it may not ask whether one is open - which it did, and the
    // section was then missing for the whole session although a day opened in
    // the terminal perfectly well.
    expect(TerminalEditorSection.isShown, isTrue,
        reason: 'a desktop is asked, not this moment');
    expect(find.byType(SwitchListTile), findsOneWidget);
  });

  testWidgets('what the switch asks for is remembered on the switch itself',
      (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: TerminalEditorSection()),
      ),
    ));
    if (!terminalEditorAvailable) return;

    // The command and the letters are only worth reading once files do open in
    // the terminal, so they follow the switch rather than sit beside it.
    final l10n = tester.element(find.byType(SwitchListTile)).l10n;
    expect(find.text(l10n.terminalCommandTitle), findsNothing);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    expect(find.text(l10n.terminalCommandTitle), findsOneWidget,
        reason: 'the fields come with the asking, and go without it');
  });
}
