import 'package:flutter/material.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// Application-wide constants
class AppConstants {
  // Private constructor to prevent instantiation
  AppConstants._();

  // Marks an event that runs the whole day, where its hour would stand.
  static const IconData allDayEventMark = Icons.all_inclusive;

  // Widget update intervals
  static const Duration widgetUpdateInterval = Duration(minutes: 30);
  static const Duration initializationTimeout = Duration(seconds: 5);
  static const Duration debounceDelay = Duration(milliseconds: 500);

  // File operations
  static const String markdownExtension = '.md';
  static const String testFileName = '.test_write';
  static const int maxInitializationAttempts = 50;
  static const Duration initializationAttemptDelay =
      Duration(milliseconds: 100);

  // Date formatting
  static const int dateFormatLength = 8;
  static const int yearStart = 0;
  static const int yearEnd = 4;
  static const int monthStart = 4;
  static const int monthEnd = 6;
  static const int dayStart = 6;
  static const int dayEnd = 8;

  // Directory names
  static const String orgDirName = 'Org';
  static const String dailiesDirName = 'dailies';
  static const String archivesDirName = 'archives';
  static const String notesDirName = 'notes';

  // Name given to a day's file: see DailyFileNaming for the placeholders.
  static const String defaultDailyFileNameTemplate = 'YYYYMMDD';

  // Default template
  static const String defaultDailyTemplate = planetxtDailyTemplate;

  // Default regex patterns: what a fresh install looks for, and what a
  // folder whose conf says nothing of a chapter means. A chapter is
  // expected to be a top-level one, so the defaults reach only the first
  // level: what PlaneTxt writes and what these find then agree, which is
  // what lets a day missing a chapter be grown one. A pattern of one's own
  // may reach deeper - reading always follows the pattern - it simply
  // cannot promise that of a repair.
  static const String defaultTodoHeaderRegex = FolderDefaults.todoHeaderRegex;
  static const String defaultEventHeaderRegex = FolderDefaults.eventHeaderRegex;
  static const String defaultLogHeaderRegex = FolderDefaults.logHeaderRegex;

  /// The chapter that holds the notes, for the day that is asked to keep its
  /// unmarked lines there and only there.
  static const String defaultNotesHeaderRegex = FolderDefaults.notesHeaderRegex;

  // SharedPreferences keys
  static const String themeModeKey = 'theme_mode';
  // A desktop's file of light or dark, named by the person and read on a beat
  // (see ThemeFileService), with the pattern its first line is matched against
  // and whether a match means dark or means light. Facts about this machine, so
  // a device's own settings and not the folder's words: the same folder on two
  // desktops means two machines with two theme scripts, if they have them.
  static const String themeModeFileKey = 'theme_mode_file';
  static const String themeModeRegexKey = 'theme_mode_regex';
  static const String themeModeTriggerKey = 'theme_mode_trigger_dark';
  static const String appThemeKey = 'app_theme';
  // Where a week starts, which the month grid, the date pickers and the week
  // review all ask (see WeekProvider). The name of a WeekStart; no name at all
  // lets the app's language answer, which makes it a habit of this device
  // rather than a word about the folder's contents.
  static const String weekStartKey = 'week_start_day';
  static const String storagePathKey = 'storage_path';
  // Folder holding the days' files, relative to the storage root
  // (unset: the default `dailies` folder).
  static const String dailiesPathKey = 'dailies_path';
  // SAF document-tree URI of the user-selected storage folder (Android).
  static const String storageTreeUriKey = 'storage_tree_uri';
  // Human-readable name of that folder, for display.
  static const String storageTreeNameKey = 'storage_tree_name';
  static const String templateKey = 'daily_template';
  // Template naming the days' files (see DailyFileNaming).
  static const String dailyFileNameTemplateKey = 'daily_file_name_template';
  // Set once the first-run "where should your files live?" prompt was shown.
  static const String storageChoiceOfferedKey = 'storage_choice_offered';
  // Minutes before an event its reminder fires; negative: no reminders.
  static const String reminderMinutesKey = 'reminder_minutes_before';

  /// Minutes since midnight: when the events that run the whole day are
  /// reminded at. Negative: no reminder of them at all.
  static const String allDayReminderMinutesKey = 'all_day_reminder_minutes';
  // Day (yyyyMMdd) the "carry over yesterday's todos" prompt was answered.
  static const String carryOverPromptDateKey = 'carry_over_prompt_date';
  // Set once the notification permission was requested (first launch).
  static const String notificationPermissionAskedKey =
      'notification_permission_asked';
  // NOTE: Do not prefix these with `flutter.`.
  // The `shared_preferences` Android implementation already prefixes keys with
  // `flutter.` under the hood; adding it here would result in `flutter.flutter.*`
  // and the native widget (Android) won’t find the values.
  static const String widgetThemeKey = 'widget_dark_theme';
  static const String widgetTransparencyKey = 'widget_transparency';
  // Title size of the home screen widget, in sp (content is 6/7 of it).
  static const String widgetTextSizeKey = 'widget_text_size';
  static const String widgetBackgroundColorKey = 'widget_background_color';
  static const String widgetTitleColorKey = 'widget_title_color';
  static const String widgetTextColorKey = 'widget_text_color';
  static const String todoHeaderRegexKey = 'todo_header_regex';
  static const String eventHeaderRegexKey = 'event_header_regex';

  /// The chapter that holds the notes of a day.
  static const String notesHeaderRegexKey = 'notes_header_regex';

  /// Whether a line that says nothing about itself is a note only in the
  /// chapter of the notes, and prose everywhere else.
  static const String notesOnlyInNotesChapterKey =
      'notes_only_in_notes_chapter';

  /// The folders chosen to be within reach: the list the Quick Settings tile
  /// opens, and what Settings' tick boxes write. Paths under the notes folder,
  /// as [NoteFile.folderPath] spells them.
  static const String notesShortcutsKey = 'notes_shortcut_folders';

  /// Whether a text file is handed to the machine's own program on a terminal
  /// drawn inside the app, in place of the app's editor. Where a path and a
  /// terminal exist at all: see `terminalEditorAvailable`.
  static const String editInTerminalKey = 'edit_in_terminal';

  /// The command line that opens a file, run by a shell with [PLANETXT_FILE]
  /// and [PLANETXT_LINE] in its environment, so the command is an ordinary one
  /// and every program that takes a file name can be the editor.
  static const String terminalCommandKey = 'terminal_command';

  /// What is run when nobody has said: the machine's editor with its owner's
  /// own configuration - colours, mappings, plugins and all - told the line to
  /// open on, with its swap file out of the folder of the days.
  ///
  /// The two things the app knows are given with `--cmd` rather than `-c` so
  /// that they are what the configuration overrides, not what overrides it: a
  /// person whose own colourscheme says `background=light` is right, and one who
  /// never mentioned it gets the colour of the page the terminal is drawn on.
  /// Nothing here strips the configuration: an editor a person did not configure
  /// is not the editor they came to this window for, whatever the app would
  /// rather be drawing. A raw string, because the dollars belong to the shell.
  static const String defaultTerminalCommand =
      r'vim --cmd "set background=$PLANETXT_BACKGROUND directory^=$PLANETXT_SWAPDIR" "+$PLANETXT_LINE" "$PLANETXT_FILE"';

  /// What the app suggested before, word for word, kept for one purpose: so
  /// that a suggestion of ours sitting in the device's memory is not read back
  /// as a choice someone made.
  ///
  /// The settings field writes what is in it when it is left, which is how an
  /// untouched suggestion ends up stored. When a suggestion turns out to be
  /// wrong - the first one opened the editor with `-u NONE`, which is to say
  /// without its owner's colourscheme or mappings - the people who never edited
  /// it have to be given the corrected one, or the correction looks like a fix
  /// that does not work.
  static const List<String> retiredTerminalCommands = [
    r'vim -u NONE --cmd "set background=$PLANETXT_BACKGROUND directory^=$PLANETXT_SWAPDIR" "+$PLANETXT_LINE" "$PLANETXT_FILE"',
  ];

  /// The terminal's letters. An empty family is the system's own monospace;
  /// a size left at [defaultTerminalFontSize] is the terminal's own.
  static const String terminalFontFamilyKey = 'terminal_font_family';
  static const String terminalFontSizeKey = 'terminal_font_size';
  static const double defaultTerminalFontSize = 14;

  // Widget data keys
  static const String widgetDailyContentKey = 'widget_daily_content';
  static const String widgetDateKey = 'widget_date';

  // Logging
  static const String appTag = 'PlaneTxt';
}

/// Error messages
class ErrorMessages {
  // Private constructor to prevent instantiation
  ErrorMessages._();

  static const String initializationFailed = 'Failed to initialize application';
  static const String directoryNotFound = 'Directory not found';
  static const String fileNotFound = 'File not found';
  static const String permissionDenied = 'Permission denied';
  static const String invalidPath = 'Invalid file path';
  static const String storageError = 'Storage operation failed';
  static const String networkError = 'Network operation failed';
  static const String parseError = 'Failed to parse content';
  static const String unknownError = 'An unknown error occurred';
}

/// Success messages
class SuccessMessages {
  // Private constructor to prevent instantiation
  SuccessMessages._();

  static const String fileSaved = 'File saved successfully';
  static const String directoryCreated = 'Directory created successfully';
  static const String settingsSaved = 'Settings saved successfully';
  static const String permissionsGranted = 'Permissions granted successfully';
}
