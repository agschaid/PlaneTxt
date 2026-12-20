import 'package:flutter/material.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/first_day_of_week.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/directory_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/providers/week_provider.dart';
import 'package:planetxt/screens/main_screen.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/theme_file_service.dart';
import 'package:planetxt/services/widget_service.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The day logic in the core logs through CoreLog; pipe it into the
  // app's own logging.
  CoreLog.handler = (level, message, error) {
    switch (level) {
      case CoreLogLevel.debug:
        Log.d(message, error: error);
      case CoreLogLevel.info:
        Log.i(message, error: error);
      case CoreLogLevel.warning:
        Log.w(message, error: error);
      case CoreLogLevel.error:
        Log.e(message, error: error);
    }
  };

  // Initialize shared preferences (must be first)
  await SharedPrefsService.initialize();

  // The theme a desktop's file decides, heard before the first frame rather
  // than as soon as the read happens to land: a person who works in the dark
  // should not be shown a light window that corrects itself a moment later.
  if (ThemeFileService.available) {
    final settings = SharedPrefsService.instance;
    await ThemeFileService().prime(
      words: settings.getString(AppConstants.themeModeFileKey),
      pattern: settings.getString(AppConstants.themeModeRegexKey),
    );
  }

  // The days' file names, before anything reads or writes one.
  DailyFileNaming.useTemplate(SharedPrefsService.instance
      .getString(AppConstants.dailyFileNameTemplateKey));

  // Initialize widget service
  await WidgetService.initialize();

  // Notification service init + permission request happen after first
  // frame, in MainScreen's background startup tasks — they must not block
  // first paint.

  runApp(const PlaneTxtApp());
}

class PlaneTxtApp extends StatelessWidget {
  const PlaneTxtApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => DirectoryProvider()),
        ChangeNotifierProvider(create: (_) => DailyFileProvider()),
        ChangeNotifierProvider(create: (_) => NoteFileProvider()),
        // The pile of what has no day yet, and the count its tab's dot
        // carries. The bar reads it from its first frame (see
        // _MainScreenState._navBar), which is what makes the count true on a
        // tab nobody has opened: every tab stays alive behind the one that
        // shows, and a dot that only starts counting when it is looked at has
        // been lying.
        ChangeNotifierProvider(create: (_) => BacklogProvider()),
        // Where a week starts, which the month grid, the week review and the
        // date pickers all ask about - and which the date pickers are told
        // through the delegate below rather than by being asked.
        ChangeNotifierProvider(create: (_) => WeekProvider()),
        // The folders ticked to be within reach: the list the Quick Settings
        // tile opens, and what Settings writes.
        ChangeNotifierProvider(create: (_) => NotesShortcutsProvider()),
        // The one thing a start-up was asked to do, held here until the files
        // are open enough to act on it. See [StartUpProvider].
        ChangeNotifierProvider(create: (_) => StartUpProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          final weekProvider = context.watch<WeekProvider>();
          return MaterialApp(
            title: 'PlaneTxt',
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            // Not `themeMode`: a named file answers in the switch's place, and
            // the switch is greyed out while it does.
            themeMode: themeProvider.effectiveThemeMode,
            // The device's language when translated, English otherwise.
            // Dates shown are formatted with AppLocalizations.dateLocale,
            // never Intl.defaultLocale: file names must keep Latin digits.
            //
            // The week's first day rides along in front of the rest, because a
            // date picker asks its localizations that question and nothing else
            // (see WeekStartLocalizationsDelegate). First of the list is the one
            // that answers, and the list is rebuilt whenever the choice moves,
            // which is how a choice is at once the answer everywhere.
            localizationsDelegates: [
              WeekStartLocalizationsDelegate(
                firstDayOfWeek: weekProvider.weekStart.weekday,
              ),
              ...AppLocalizations.localizationsDelegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MainScreen(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
