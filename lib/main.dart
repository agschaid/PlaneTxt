import 'package:flutter/material.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/directory_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/main_screen.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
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
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'PlaneTxt',
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode,
            // The device's language when translated, English otherwise.
            // Dates shown are formatted with AppLocalizations.dateLocale,
            // never Intl.defaultLocale: file names must keep Latin digits.
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MainScreen(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
