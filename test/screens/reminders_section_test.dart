import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/screens/preferences/reminders_section.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DailyFileProvider provider;

  Future<void> prefs(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
  }

  int? stored() {
    final key = AppConstants.allDayReminderMinutesKey;
    final minutes = SharedPrefsService.instance.getInt(key);
    return minutes == null || minutes < 0 ? null : minutes;
  }

  setUp(() => provider = DailyFileProvider());

  tearDown(() => provider.dispose());

  Future<void> pumpTile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: Scaffold(body: AllDayRemindersTile())),
    ));
  }

  Checkbox checkbox(WidgetTester tester) =>
      tester.widget<Checkbox>(find.byType(Checkbox));
  OutlinedButton button(WidgetTester tester) =>
      tester.widget<OutlinedButton>(find.byType(OutlinedButton));

  testWidgets('names the hour its reminders wait at', (tester) async {
    await prefs({AppConstants.allDayReminderMinutesKey: 7 * 60 + 30});
    await pumpTile(tester);

    expect(find.text('All day events'), findsOneWidget);
    expect(find.text('Every day at 07:30'), findsOneWidget);
    expect(checkbox(tester).value, isFalse);
    expect(button(tester).onPressed, isNotNull);
    expect(find.text('07:30'), findsOneWidget);
  });

  testWidgets('a day left in peace shows no hour', (tester) async {
    await prefs({AppConstants.allDayReminderMinutesKey: 9 * 60});
    await pumpTile(tester);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(find.text('Off'), findsOneWidget);
    expect(checkbox(tester).value, isTrue);
    // Nothing waits at an hour, so the hour cannot be asked for.
    expect(button(tester).onPressed, isNull);
    expect(stored(), isNull);
  });

  testWidgets('unticking gives the hour back', (tester) async {
    await prefs({AppConstants.allDayReminderMinutesKey: 8 * 60});
    await pumpTile(tester);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(find.text('Every day at 08:00'), findsOneWidget);
    expect(stored(), 8 * 60);
  });

  testWidgets('nothing chosen yet reminds at nine', (tester) async {
    await prefs({});
    await pumpTile(tester);

    expect(find.text('Every day at 09:00'), findsOneWidget);
    expect(checkbox(tester).value, isFalse);
  });
}
