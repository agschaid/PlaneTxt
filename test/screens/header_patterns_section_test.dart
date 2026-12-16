import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/preferences/header_patterns_section.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// The settings the app starts with, then a provider to read them.
  Future<ThemeProvider> settings(
      [Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    return ThemeProvider();
  }

  /// The dialog of one chapter's pattern, opened from a lone button.
  Future<void> openDialog(
    WidgetTester tester,
    ThemeProvider provider,
    void Function(String) saved, {
    DayChapter chapter = DayChapter.todos,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showHeaderRegexDialog(
                  context,
                  provider,
                  chapter: chapter,
                  title: 'Todo Header Pattern',
                  currentRegex: provider.todoHeaderRegex,
                  description: 'Set a regex pattern.',
                  example: r'^#\s+.*Todos?',
                  exampleDescription: 'Matches "# Todos".',
                  onSave: saved,
                ),
                child: const Text('open'),
              ),
            )),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  final field = find.byType(TextField);

  testWidgets('says what the pattern set answers to, while it is typed',
      (tester) async {
    final provider = await settings();
    addTearDown(provider.dispose);
    final saved = <String>[];
    await openDialog(tester, provider, saved.add);

    // The settings of a fresh install: a template whose chapters stand where
    // its patterns look for them.
    expect(find.textContaining('These settings add up'), findsOneWidget);

    // A pattern of one's own, answering to a header the template does not
    // hold: reading a day still follows it, but no day can be grown for it.
    await tester.enterText(field, r'^#\s+HoneyDo\s*$');
    await tester.pump();
    expect(
        find.textContaining('the template holds no header the pattern finds'),
        findsOneWidget);
    expect(find.textContaining('These settings add up'), findsNothing);

    // Nothing was stored by typing: only the Save button answers.
    expect(saved, isEmpty);
    expect(provider.todoHeaderRegex, isNot(r'^#\s+HoneyDo\s*$'));

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, [r'^#\s+HoneyDo\s*$']);
  });

  testWidgets('names the line of the template a chapter is buried under',
      (tester) async {
    // A template that hides its todos one level deep, which is the common
    // mistake: the pattern is the default one and reaches only the top level,
    // so no day can be grown its todos chapter - and the line to lift is the
    // thing worth saying.
    final provider = await settings({
      AppConstants.templateKey: '# 📅 Events\n\n## ✅ Todos\n\n'
          '# 📝 Logs\n\n# 🗒️ Notes\n',
    });
    addTearDown(provider.dispose);
    await openDialog(tester, provider, (_) {}, chapter: DayChapter.todos);

    expect(find.textContaining('line 3 of the template, ## ✅ Todos'),
        findsOneWidget);
    expect(find.textContaining('These settings add up'), findsNothing);
  });
}
