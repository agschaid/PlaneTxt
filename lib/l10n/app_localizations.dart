import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr')
  ];

  /// Button that closes a dialog without doing anything
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Button that saves
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Button or menu item that deletes
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Button or menu item that renames
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get commonRename;

  /// Menu item that shares through the system share sheet
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get commonShare;

  /// Menu item that moves a note to the archives folder
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get commonArchive;

  /// Button that tries a failed action again
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Button that hides a message
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonDismiss;

  /// Button that acknowledges a message
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Button that closes a dialog or screen
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Snack bar action that reverts what was just done
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// Title of an error dialog
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get commonError;

  /// Snack bar after a long press on the version revealed the debug tools
  ///
  /// In en, this message translates to:
  /// **'Debug tools shown at the bottom'**
  String get prefsDebugToolsShown;

  /// Snack bar after a long press on the version hid the debug tools
  ///
  /// In en, this message translates to:
  /// **'Debug tools hidden'**
  String get prefsDebugToolsHidden;

  /// Title of the settings section about colors and themes
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get prefsSectionAppearance;

  /// Title of the settings section about event reminders
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get prefsSectionReminders;

  /// Title of the settings section about the storage folder
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get prefsSectionStorage;

  /// Title of the settings section about the files of the days
  ///
  /// In en, this message translates to:
  /// **'Daily Files'**
  String get prefsSectionDailyFiles;

  /// Title of the settings section about the headers where todos, events and logs are inserted
  ///
  /// In en, this message translates to:
  /// **'Header Preferences'**
  String get prefsSectionHeaders;

  /// Title of the settings section about what the lines of a day mean
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get prefsSectionContent;

  /// Title of the settings section that checks the home screen widget (Android)
  ///
  /// In en, this message translates to:
  /// **'Widget Health'**
  String get prefsSectionWidgetHealth;

  /// Title of the settings section with the version and app information
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get prefsSectionAbout;

  /// Settings switch title: dark theme for the home screen widget
  ///
  /// In en, this message translates to:
  /// **'Widget Dark Theme'**
  String get prefsWidgetDarkTheme;

  /// Subtitle of the widget dark theme switch
  ///
  /// In en, this message translates to:
  /// **'Use dark theme for home screen widget'**
  String get prefsWidgetDarkThemeSubtitle;

  /// Settings tile title: opacity of the home screen widget
  ///
  /// In en, this message translates to:
  /// **'Widget Transparency'**
  String get prefsWidgetTransparency;

  /// Subtitle of the widget transparency tile
  ///
  /// In en, this message translates to:
  /// **'{percent}% opaque'**
  String prefsWidgetOpacity(int percent);

  /// Label of the widget transparency slider
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String prefsPercent(int percent);

  /// Settings tile title: text size of the home screen widget
  ///
  /// In en, this message translates to:
  /// **'Widget Text Size'**
  String get prefsWidgetTextSize;

  /// Settings tile and dialog title: template of new daily files
  ///
  /// In en, this message translates to:
  /// **'Daily File Template'**
  String get prefsDailyTemplateTitle;

  /// Subtitle of the daily file template tile when it is empty
  ///
  /// In en, this message translates to:
  /// **'No template set'**
  String get prefsDailyTemplateNone;

  /// Subtitle of the daily file template tile when one is set
  ///
  /// In en, this message translates to:
  /// **'Template configured'**
  String get prefsDailyTemplateSet;

  /// Explanation in the daily file template dialog
  ///
  /// In en, this message translates to:
  /// **'Set a template that will be used when creating new daily files. You can use Markdown syntax.'**
  String get prefsDailyTemplateDescription;

  /// Settings tile and dialog title: name template of the daily files
  ///
  /// In en, this message translates to:
  /// **'Daily File Name'**
  String get prefsDailyFileNameTitle;

  /// Explanation in the daily file name dialog; YYYY, MM and DD are placeholders the user types as is
  ///
  /// In en, this message translates to:
  /// **'Name the file of each day. Use YYYY for the year, MM for the month and DD for the day; anything else is kept as written. A / files the day into folders, like YYYY/MM/DD.'**
  String get prefsDailyFileNameDescription;

  /// Label of the text field holding the daily file name template
  ///
  /// In en, this message translates to:
  /// **'Name Template'**
  String get prefsDailyFileNameLabel;

  /// Helper under the daily file name field: the name today would get
  ///
  /// In en, this message translates to:
  /// **'Today: {fileName}'**
  String prefsDailyFileNameToday(String fileName);

  /// Note at the bottom of the daily file name dialog
  ///
  /// In en, this message translates to:
  /// **'The days that already have a file keep it: only the days written from now on take the new name.'**
  String get prefsDailyFileNameNote;

  /// Settings tile title showing the app version
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get prefsVersion;

  /// Version shown when it cannot be read
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get prefsVersionUnknown;

  /// Settings tile that opens the about dialog
  ///
  /// In en, this message translates to:
  /// **'About PlaneTxt'**
  String get prefsAboutTitle;

  /// Subtitle of the About PlaneTxt tile
  ///
  /// In en, this message translates to:
  /// **'A future proof opinionated software to manage your life in plaintext'**
  String get prefsAboutSubtitle;

  /// First paragraph of the about dialog
  ///
  /// In en, this message translates to:
  /// **'A future proof opinionated software written with Flutter to manage your life in plaintext: todo, agenda, journal and notes.'**
  String get prefsAboutDescription;

  /// Second paragraph of the about dialog
  ///
  /// In en, this message translates to:
  /// **'By using a more structured yet flexible approach with dailies Markdown files instead of a calendar.txt and todo.txt, PlaneTxt provides a more efficient, scalable, and user-friendly experience.'**
  String get prefsAboutApproach;

  /// Settings tile title: light, dark or system theme
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get themeModeTitle;

  /// Theme mode that follows the system
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// Light theme mode
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// Dark theme mode
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// Title of the dialog choosing the theme mode
  ///
  /// In en, this message translates to:
  /// **'Choose Theme'**
  String get themeModeDialogTitle;

  /// Subtitle of the System choice in the theme mode dialog
  ///
  /// In en, this message translates to:
  /// **'Follow system setting'**
  String get themeModeSystemDescription;

  /// Subtitle of the Light choice in the theme mode dialog
  ///
  /// In en, this message translates to:
  /// **'Always use light theme'**
  String get themeModeLightDescription;

  /// Subtitle of the Dark choice in the theme mode dialog
  ///
  /// In en, this message translates to:
  /// **'Always use dark theme'**
  String get themeModeDarkDescription;

  /// Subtitle of the theme mode row while the file's rule answers it instead of the person: the mode the window wears, and what says so
  ///
  /// In en, this message translates to:
  /// **'{mode}, decided by a file'**
  String themeModeFromFile(String mode);

  /// Settings tile title, desktop only: the file whose first line says light or dark
  ///
  /// In en, this message translates to:
  /// **'Theme File'**
  String get themeFileTitle;

  /// Subtitle of the theme file settings row when no file is named
  ///
  /// In en, this message translates to:
  /// **'No file'**
  String get themeFileUnset;

  /// Dialog title, desktop only: the three parts of the rule that lets a file say the theme
  ///
  /// In en, this message translates to:
  /// **'Light or Dark From a File'**
  String get themeRuleDialogTitle;

  /// Explanation at the top of the desktop theme rule dialog: the three parts, and that a missing file or pattern is no opinion rather than an answer. The word pattern means a regular expression.
  ///
  /// In en, this message translates to:
  /// **'A computer of this kind cannot hear that the desktop went dark. Name the file your own script writes, say which theme a match brings, and give the pattern the file\'s first line must match. With no file at that name, or no pattern that compiles, the file says nothing and the choice above keeps answering.'**
  String get themeRuleExplanation;

  /// Under the path field, as it is typed: where the app will actually look, a ~ being the home folder
  ///
  /// In en, this message translates to:
  /// **'Reads {path}'**
  String themeFileReads(String path);

  /// Button in the theme file dialog: forget the named file and hand the choice back to the switch
  ///
  /// In en, this message translates to:
  /// **'Use no file'**
  String get themeFileClear;

  /// Said under the theme rows when a file is named but no pattern is, since the switch above is still answering and a person would otherwise hunt for why the theme never changed
  ///
  /// In en, this message translates to:
  /// **'The file decides nothing until a pattern is set'**
  String get themeFileWaitsPattern;

  /// Said under the theme rows when the named file is not there, with the place the app looked
  ///
  /// In en, this message translates to:
  /// **'Nothing to read: no file at {path}'**
  String themeFileWaitsFile(String path);

  /// Settings tile title, desktop only: which theme a match brings
  ///
  /// In en, this message translates to:
  /// **'Theme Trigger'**
  String get themeTriggerTitle;

  /// Choice in the theme trigger dialog: a match makes the theme dark
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeTriggerDark;

  /// Explanation under the dark trigger choice
  ///
  /// In en, this message translates to:
  /// **'A first line that matches makes the theme dark, everything else makes it light'**
  String get themeTriggerDarkDescription;

  /// Choice in the theme trigger dialog: a match makes the theme light
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeTriggerLight;

  /// Explanation under the light trigger choice
  ///
  /// In en, this message translates to:
  /// **'A first line that matches makes the theme light, everything else makes it dark'**
  String get themeTriggerLightDescription;

  /// Settings tile title, desktop only: the regular expression the file's first line is matched against
  ///
  /// In en, this message translates to:
  /// **'Theme Pattern'**
  String get themeRegexTitle;

  /// Title of the desktop settings dialog writing the theme pattern
  ///
  /// In en, this message translates to:
  /// **'Pattern the First Line Must Match'**
  String get themeRegexDialogTitle;

  /// Explanation in the desktop theme pattern dialog. The words (?i) are regex and are not translated.
  ///
  /// In en, this message translates to:
  /// **'A regular expression tried against the file\'s first line, with the spaces and the newline a script leaves taken off it, and its case kept - write (?i) at the front when the case should not matter. Until a pattern that compiles is written here, the file decides nothing.'**
  String get themeRegexExplanation;

  /// Said in the theme pattern field while what is typed cannot be compiled
  ///
  /// In en, this message translates to:
  /// **'Not a valid regular expression'**
  String get themeRegexNotSound;

  /// Said under the theme pattern field as it is typed, trying the pattern against the file as it stands
  ///
  /// In en, this message translates to:
  /// **'Right now, this pattern makes the app dark'**
  String get themeRegexWouldDark;

  /// Said under the theme pattern field as it is typed, trying the pattern against the file as it stands
  ///
  /// In en, this message translates to:
  /// **'Right now, this pattern makes the app light'**
  String get themeRegexWouldLight;

  /// Settings tile title: color palette of the app
  ///
  /// In en, this message translates to:
  /// **'Color Theme'**
  String get themeColorTitle;

  /// Title of the dialog choosing the color palette
  ///
  /// In en, this message translates to:
  /// **'Choose Color Theme'**
  String get themeColorDialogTitle;

  /// Description of the Gruvbox color theme
  ///
  /// In en, this message translates to:
  /// **'Retro groove color scheme'**
  String get themeDescriptionGruvbox;

  /// Description of the Nord color theme
  ///
  /// In en, this message translates to:
  /// **'Arctic, north-bluish color palette'**
  String get themeDescriptionNord;

  /// Description of the Adwaita color theme
  ///
  /// In en, this message translates to:
  /// **'GNOME default theme'**
  String get themeDescriptionAdwaita;

  /// Description of the Monokai color theme
  ///
  /// In en, this message translates to:
  /// **'Classic monokai color scheme'**
  String get themeDescriptionMonokai;

  /// Description of the Everforest color theme
  ///
  /// In en, this message translates to:
  /// **'Comfortable and pleasant color scheme'**
  String get themeDescriptionEverforest;

  /// Description of the Solarized color theme; the quoted line is that palette's own tagline, translated
  ///
  /// In en, this message translates to:
  /// **'\"Precision colors for machines and people\": the published palette, in both its themes'**
  String get themeDescriptionSolarized;

  /// Settings tile and dialog title: regex of the header where todos are inserted
  ///
  /// In en, this message translates to:
  /// **'Todo Header Pattern'**
  String get headersTodoTitle;

  /// Explanation in the todo header pattern dialog
  ///
  /// In en, this message translates to:
  /// **'Set a regex pattern to match the header where todos should be inserted.'**
  String get headersTodoDescription;

  /// Explains the example todo header regex; the quoted headers are file content, keep them as is
  ///
  /// In en, this message translates to:
  /// **'Matches \"# Todos\", \"# ✅ Todos\", \"# Tasks\", etc.'**
  String get headersTodoExample;

  /// Settings tile and dialog title: regex of the header where events are inserted
  ///
  /// In en, this message translates to:
  /// **'Event Header Pattern'**
  String get headersEventTitle;

  /// Explanation in the event header pattern dialog
  ///
  /// In en, this message translates to:
  /// **'Set a regex pattern to match the header where events should be inserted.'**
  String get headersEventDescription;

  /// Explains the example event header regex; the quoted headers are file content, keep them as is
  ///
  /// In en, this message translates to:
  /// **'Matches \"# Events\", \"# 📅 Events\", \"# Today\'s Events\", etc.'**
  String get headersEventExample;

  /// Settings tile and dialog title: regex of the header where log entries are inserted
  ///
  /// In en, this message translates to:
  /// **'Log Header Pattern'**
  String get headersLogTitle;

  /// Explanation in the log header pattern dialog
  ///
  /// In en, this message translates to:
  /// **'Set a regex pattern to match the header where log entries should be inserted.'**
  String get headersLogDescription;

  /// Explains the example log header regex; the quoted headers are file content, keep them as is
  ///
  /// In en, this message translates to:
  /// **'Matches \"# Logs\", \"# 📝 Logs\", \"# Journal\", etc.'**
  String get headersLogExample;

  /// Settings tile and dialog title: regex of the chapter that holds the notes of a day
  ///
  /// In en, this message translates to:
  /// **'Notes Header Pattern'**
  String get headersNotesTitle;

  /// Explanation in the notes header pattern dialog
  ///
  /// In en, this message translates to:
  /// **'Set a regex pattern to match the chapter where the notes of a day are kept.'**
  String get headersNotesDescription;

  /// Explains the example notes header regex; the quoted headers are file content, keep them as is
  ///
  /// In en, this message translates to:
  /// **'Matches \"# Notes\", \"# 🗒️ Notes\", \"# Ideas\", etc.'**
  String get headersNotesExample;

  /// Subtitle of a header pattern tile when no regex is set
  ///
  /// In en, this message translates to:
  /// **'No pattern set'**
  String get headersNoPattern;

  /// Subtitle of a header pattern tile showing its regex
  ///
  /// In en, this message translates to:
  /// **'Pattern: {regex}'**
  String headersPattern(String regex);

  /// Heading above the example regex in the header pattern dialog
  ///
  /// In en, this message translates to:
  /// **'Example patterns:'**
  String get headersExamplePatterns;

  /// Label of the regex text field
  ///
  /// In en, this message translates to:
  /// **'Regex Pattern'**
  String get headersRegexLabel;

  /// Helper under the regex text field
  ///
  /// In en, this message translates to:
  /// **'Use regex syntax. ^ matches start of line.'**
  String get headersRegexHelper;

  /// Snack bar after a header pattern was saved
  ///
  /// In en, this message translates to:
  /// **'Pattern saved successfully'**
  String get headersSaved;

  /// Snack bar when the typed regex does not compile
  ///
  /// In en, this message translates to:
  /// **'Invalid regex pattern: {error}'**
  String headersInvalid(String error);

  /// Chip above the day's editor: the chapter and the line of the file its header stands on
  ///
  /// In en, this message translates to:
  /// **'{chapter} · line {line}'**
  String chapterAtLine(String chapter, int line);

  /// Chip above the day's editor for the chapter whose header the file does not hold
  ///
  /// In en, this message translates to:
  /// **'{chapter} · no header'**
  String chapterNoHeader(String chapter);

  /// Button above the day's editor: write the headers of the chapters this day lost
  ///
  /// In en, this message translates to:
  /// **'Fix headers'**
  String get chaptersFix;

  /// Snack bar after the lost chapter headers were written into the day
  ///
  /// In en, this message translates to:
  /// **'Headers were added to the day: {chapters}'**
  String chaptersFixed(String chapters);

  /// Line under the template and pattern settings when every chapter can be grown
  ///
  /// In en, this message translates to:
  /// **'These settings add up: a day that lost one of the four chapters is grown its header.'**
  String get shapeSound;

  /// Warning under the template and pattern settings: a chapter is nowhere in the template
  ///
  /// In en, this message translates to:
  /// **'{chapter}: the template holds no header the pattern finds, so a day that lost it cannot be grown one.'**
  String shapeVerdictAbsent(String chapter);

  /// Warning under the template and pattern settings: a chapter of the template stands below the top level
  ///
  /// In en, this message translates to:
  /// **'{chapter}: line {line} of the template, {header}, is a chapter under another chapter, which is not where a day holds its chapters.'**
  String shapeVerdictWrongLevel(String chapter, int line, String header);

  /// Warning under the template and pattern settings: two patterns name one header of the template
  ///
  /// In en, this message translates to:
  /// **'{chapter}: line {line} of the template, {header}, answers to {other} first, so it would be grown for that chapter and leave this one missing.'**
  String shapeVerdictShared(
      String chapter, int line, String header, String other);

  /// Warning under the template and pattern settings: a pattern answers to two chapters of the template
  ///
  /// In en, this message translates to:
  /// **'{chapter}: two chapters of the template answer to this pattern; only line {line}, {header}, is grown.'**
  String shapeVerdictAmbiguous(String chapter, int line, String header);

  /// Warning under the template and pattern settings: the typed regex does not compile
  ///
  /// In en, this message translates to:
  /// **'{chapter}: this pattern is no expression at all, so nothing counts as this chapter and nothing can be grown for it.'**
  String shapeVerdictBroken(String chapter);

  /// Settings switch title: only the notes chapter holds the lines of a day that carry no note marker
  ///
  /// In en, this message translates to:
  /// **'Limit unmarked notes to the Notes chapter'**
  String get contentNotesInChapterTitle;

  /// Subtitle of the switch that keeps unmarked lines in the notes chapter; & is the note marker as the user writes it, keep it as is
  ///
  /// In en, this message translates to:
  /// **'A line without & is a note only under the Notes chapter and its sub-chapters. Elsewhere it is prose, which the day shows nowhere but the editor.'**
  String get contentNotesInChapterSubtitle;

  /// Settings tile and dialog title: delay of the event reminders
  ///
  /// In en, this message translates to:
  /// **'Event reminders'**
  String get remindersTitle;

  /// Reminder choice: no reminders at all
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get remindersOff;

  /// Reminder choice: remind when the event starts
  ///
  /// In en, this message translates to:
  /// **'When the event starts'**
  String get remindersAtStart;

  /// Reminder choice: remind one hour before the event
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get remindersOneHourBefore;

  /// Reminder choice: remind some minutes before the event
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute before} other{{minutes} minutes before}}'**
  String remindersMinutesBefore(int minutes);

  /// Settings tile: reminding of the events of a whole day
  ///
  /// In en, this message translates to:
  /// **'All day events'**
  String get allDayRemindersTitle;

  /// Reminder choice: leave the events of a whole day unreminded
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get allDayRemindersNone;

  /// Subtitle of the all day reminder tile when an hour was chosen
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String allDayRemindersEveryDay(String time);

  /// Settings tile title: the folder holding the files
  ///
  /// In en, this message translates to:
  /// **'Storage Location'**
  String get storageLocationTitle;

  /// Subtitle of the storage tile when the default folder is used
  ///
  /// In en, this message translates to:
  /// **'Default (App Documents/Org)'**
  String get storageDefaultDisplay;

  /// Tooltip of the button that goes back to the default storage folder
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get storageResetTooltip;

  /// Title of the dialog choosing the storage folder
  ///
  /// In en, this message translates to:
  /// **'Choose Storage Location'**
  String get storageChooseTitle;

  /// First line of the storage folder dialog
  ///
  /// In en, this message translates to:
  /// **'Select where you want to store your PlaneTxt files:'**
  String get storageChoosePrompt;

  /// Hint in the storage folder dialog on Android
  ///
  /// In en, this message translates to:
  /// **'Pick a folder synced by Syncthing, Dropbox, etc. to access your files from other devices. No special permission is required.'**
  String get storageChooseHintAndroid;

  /// Hint in the storage folder dialog on desktop and iOS
  ///
  /// In en, this message translates to:
  /// **'Pick any folder to share your files with other tools.'**
  String get storageChooseHintOther;

  /// Choice of the default storage folder
  ///
  /// In en, this message translates to:
  /// **'Default Location'**
  String get storageDefaultTitle;

  /// What the default storage folder means on Android
  ///
  /// In en, this message translates to:
  /// **'Private to PlaneTxt: sync apps cannot see it, and uninstalling the app deletes it'**
  String get storageDefaultDescriptionAndroid;

  /// What the default storage folder means on desktop and iOS
  ///
  /// In en, this message translates to:
  /// **'The Org folder in your Documents'**
  String get storageDefaultDescriptionOther;

  /// Choice of a storage folder picked by the user
  ///
  /// In en, this message translates to:
  /// **'Custom Folder'**
  String get storageCustomTitle;

  /// Subtitle of the custom storage folder choice
  ///
  /// In en, this message translates to:
  /// **'Choose a folder (e.g. a synced one)'**
  String get storageCustomSubtitle;

  /// Snack bar when the picked folder is not writable
  ///
  /// In en, this message translates to:
  /// **'Cannot write to {path}: {error}\nThe storage location was not changed.'**
  String storageCannotWrite(String path, String error);

  /// Snack bar after the storage folder changed
  ///
  /// In en, this message translates to:
  /// **'Storage location changed to: {location}'**
  String storageChanged(String location);

  /// Snack bar when picking a folder failed
  ///
  /// In en, this message translates to:
  /// **'Error selecting folder: {error}'**
  String storagePickError(String error);

  /// Title of the dialog going back to the default storage folder
  ///
  /// In en, this message translates to:
  /// **'Reset Storage Location'**
  String get storageResetTitle;

  /// Question of the reset storage dialog
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reset the storage location to the default folder?'**
  String get storageResetConfirm;

  /// Button that goes back to the default storage folder
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get storageResetButton;

  /// Snack bar after going back to the default storage folder
  ///
  /// In en, this message translates to:
  /// **'Storage location reset to default'**
  String get storageResetDone;

  /// Title of the tile setting the folder that holds the day files
  ///
  /// In en, this message translates to:
  /// **'Custom Dailies Folder'**
  String get storageDailiesTitle;

  /// Subtitle of the dailies folder tile while the default folder is used
  ///
  /// In en, this message translates to:
  /// **'Default: {folder} folder in the storage folder'**
  String storageDailiesSubtitleDefault(String folder);

  /// Explanation in the dailies folder dialog
  ///
  /// In en, this message translates to:
  /// **'Folder for the day files, relative to the storage folder. It may sit inside the notes folder: your days then show up as notes too.'**
  String get storageDailiesHint;

  /// Label of the text field naming the dailies folder
  ///
  /// In en, this message translates to:
  /// **'Relative folder'**
  String get storageDailiesFieldLabel;

  /// Example folder shown in the dailies folder field (a path, not to be translated)
  ///
  /// In en, this message translates to:
  /// **'notes/Dailies'**
  String get storageDailiesExample;

  /// Helper text of the dailies folder field
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the default {folder} folder'**
  String storageDailiesHelper(String folder);

  /// Snack bar when the typed dailies folder is absolute or escapes the storage folder
  ///
  /// In en, this message translates to:
  /// **'“{path}” is not a folder inside the storage folder'**
  String storageDailiesInvalid(String path);

  /// Snack bar after the dailies folder changed
  ///
  /// In en, this message translates to:
  /// **'Dailies folder changed to: {folder}'**
  String storageDailiesChanged(String folder);

  /// Snack bar after the dailies folder went back to its default
  ///
  /// In en, this message translates to:
  /// **'Days live in the default {folder} folder again'**
  String storageDailiesResetDone(String folder);

  /// Button of the dailies folder dialog going back to the default folder
  ///
  /// In en, this message translates to:
  /// **'Use default'**
  String get storageDailiesDefaultButton;

  /// Title of the tile setting which file holds the lines with no day yet
  ///
  /// In en, this message translates to:
  /// **'Backlog File'**
  String get storageBacklogTitle;

  /// Subtitle of the backlog file tile while the default file is used
  ///
  /// In en, this message translates to:
  /// **'With the days: {path}'**
  String storageBacklogSubtitleDefault(String path);

  /// Explanation in the backlog file dialog
  ///
  /// In en, this message translates to:
  /// **'The file the lines with no day wait in, relative to the storage folder. Other programs write to it too.'**
  String get storageBacklogHint;

  /// Label of the text field naming the backlog file
  ///
  /// In en, this message translates to:
  /// **'Relative file'**
  String get storageBacklogFieldLabel;

  /// Example file shown in the backlog file field (a path, not to be translated)
  ///
  /// In en, this message translates to:
  /// **'Inbox.md'**
  String get storageBacklogExample;

  /// Helper text of the backlog file field
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep it with the days, in {path}'**
  String storageBacklogHelper(String path);

  /// Warning that a backlog file outside the days' folder is heard of later than one inside it
  ///
  /// In en, this message translates to:
  /// **'{path} is outside the days\' folder, which is what the app watches: a line another program writes there is seen when the app next looks, not at once.'**
  String storageBacklogUnwatched(String path);

  /// Snack bar when the typed backlog file is absolute or escapes the storage folder
  ///
  /// In en, this message translates to:
  /// **'“{path}” is not a file inside the storage folder'**
  String storageBacklogInvalid(String path);

  /// Snack bar when the folder could not be told the new backlog file, which is the only place that word is kept
  ///
  /// In en, this message translates to:
  /// **'The folder\'s config could not be written, so the backlog stays where it was'**
  String get storageBacklogUnwritten;

  /// Snack bar after the backlog file changed
  ///
  /// In en, this message translates to:
  /// **'The backlog now waits in: {path}'**
  String storageBacklogChanged(String path);

  /// Snack bar after the backlog file went back to its default
  ///
  /// In en, this message translates to:
  /// **'The backlog is back with the days, in {path}'**
  String storageBacklogResetDone(String path);

  /// Button of the backlog file dialog going back to the default file
  ///
  /// In en, this message translates to:
  /// **'Use the days\' folder'**
  String get storageBacklogDefaultButton;

  /// Hint of the field above the notes list, which filters the list and, on Enter, opens the note its words name or writes one
  ///
  /// In en, this message translates to:
  /// **'Search, or type a name and press Enter'**
  String get notesSearchHint;

  /// Button below the notes list that creates a note
  ///
  /// In en, this message translates to:
  /// **'Add Note'**
  String get notesAddButton;

  /// Notes list when there is no note at all
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmpty;

  /// Notes list when no note matches the search
  ///
  /// In en, this message translates to:
  /// **'No notes found'**
  String get notesNoneFound;

  /// Hint below 'No notes yet'
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to create your first note'**
  String get notesEmptyHint;

  /// Hint below 'No notes found'
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get notesNoneFoundHint;

  /// Row leading the notes list: what Enter in the field above will do when no note is called what was typed. It writes the note and opens it, growing the folders along the path.
  ///
  /// In en, this message translates to:
  /// **'Create {path}'**
  String notesPromptCreate(String path);

  /// Row leading the notes list: what Enter in the field above will do when the words typed are exactly one note's name, so nothing is written
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String notesPromptOpen(String name);

  /// Snack bar once a note made from the search field has been read and closed again; its Undo takes back a note nothing was written into
  ///
  /// In en, this message translates to:
  /// **'Created {path}'**
  String notesPromptCreated(String path);

  /// The Undo of a note made from the search field, refused: words were written into it on the way, so removing it would remove those
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" has something in it, so it stays'**
  String notesPromptNotEmpty(String name);

  /// Snack bar after a note was shared by copying it (outside Android)
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" copied to the clipboard'**
  String notesCopiedToClipboard(String name);

  /// Snack bar when sharing a note failed
  ///
  /// In en, this message translates to:
  /// **'Could not share: {error}'**
  String notesShareFailed(String error);

  /// Snack bar after a note was archived
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" moved to {path}'**
  String notesMovedTo(String name, String path);

  /// Snack bar when undoing an archive failed
  ///
  /// In en, this message translates to:
  /// **'Could not restore: {error}'**
  String notesRestoreFailed(String error);

  /// Snack bar when archiving a note failed
  ///
  /// In en, this message translates to:
  /// **'Could not archive: {error}'**
  String notesArchiveFailed(String error);

  /// Title of the dialog that confirms deleting a note
  ///
  /// In en, this message translates to:
  /// **'Delete Note'**
  String get notesDeleteTitle;

  /// Text of the dialog that confirms deleting a note
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String notesDeleteConfirm(String name);

  /// Snack bar when a note could not be deleted - the Undo of a note made from the search field, refused by the disk
  ///
  /// In en, this message translates to:
  /// **'Could not delete: {error}'**
  String notesDeleteFailed(String error);

  /// Snack bar when a note's file could not be read before opening it
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" could not be read (is it valid UTF-8 text?). It was left untouched.'**
  String notesUnreadable(String name);

  /// Caption in the viewer of a read-only plain text note
  ///
  /// In en, this message translates to:
  /// **'A text file from the notes folder: the app reads it and searches it, never edits it.'**
  String get notesPlainReadonly;

  /// Snack bar when the note to open was deleted meanwhile
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" no longer exists'**
  String notesNoLongerExists(String name);

  /// Title of the dialog that creates a note
  ///
  /// In en, this message translates to:
  /// **'Add Note'**
  String get notesAddTitle;

  /// Label of the note name field, when creating or renaming a note
  ///
  /// In en, this message translates to:
  /// **'Note Name'**
  String get notesNameLabel;

  /// Hint of the note name field when creating a note
  ///
  /// In en, this message translates to:
  /// **'Enter note name'**
  String get notesNameHint;

  /// Label of the folder field when creating a note
  ///
  /// In en, this message translates to:
  /// **'Folder (optional)'**
  String get notesFolderLabel;

  /// Hint of the folder field when creating a note: example folder names
  ///
  /// In en, this message translates to:
  /// **'e.g., Work, Personal'**
  String get notesFolderHint;

  /// Button that creates the note
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get notesCreate;

  /// Error under the name field: the note exists already
  ///
  /// In en, this message translates to:
  /// **'A note with this name already exists'**
  String get notesAlreadyExists;

  /// Error under the name field when creating the note failed
  ///
  /// In en, this message translates to:
  /// **'Could not create the note: {error}'**
  String notesCreateFailed(String error);

  /// Title of the dialog that renames a note
  ///
  /// In en, this message translates to:
  /// **'Rename Note'**
  String get notesRenameTitle;

  /// Snack bar after a note was renamed
  ///
  /// In en, this message translates to:
  /// **'Note renamed to \"{name}\"'**
  String notesRenamed(String name);

  /// Snack bar when renaming a note failed
  ///
  /// In en, this message translates to:
  /// **'Failed to rename note. A file with that name may already exist.'**
  String get notesRenameFailed;

  /// Helper under the name field when renaming a read-only text file, whose extension is part of its name
  ///
  /// In en, this message translates to:
  /// **'Its name on disk, extension included: the app renames the file and never writes in it.'**
  String get notesRenameFileHint;

  /// Error under the name field when a read-only text file was given a .md name, which would hand it to the Markdown editor
  ///
  /// In en, this message translates to:
  /// **'A read-only text file keeps an extension of its own: it cannot become a note here.'**
  String get notesRenameNeedsOwnExtension;

  /// Snack bar after a read-only text file was renamed to a name no `includeReadOnly` pattern answers for, which takes it out of the notes list
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is renamed - a name the folder\'s settings do not ask for, so it stays on disk and leaves this list.'**
  String notesRenamedOffList(String name);

  /// Preview of a note that has no text
  ///
  /// In en, this message translates to:
  /// **'Empty note'**
  String get noteItemEmpty;

  /// Hint of the empty note editor. Keep the Markdown markers (#, **, *, -, 1., - [ ]) as they are; translate only the words.
  ///
  /// In en, this message translates to:
  /// **'Write your note here...\n\nYou can use Markdown syntax:\n# Header\n**bold** *italic*\n- bullet list\n1. numbered list\n- [ ] todo item'**
  String get editorNoteHint;

  /// Snack bar after the note editor's Save button
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get editorNoteSaved;

  /// Title of the full-screen editor of a day's file
  ///
  /// In en, this message translates to:
  /// **'Daily Notes - {date}'**
  String editorDailyTitle(String date);

  /// Hint of the empty full-screen editor of a day's file. Keep the Markdown markers (#, - @09:30, - [ ], **, *, -, 1.) as they are; translate only the words.
  ///
  /// In en, this message translates to:
  /// **'Write your daily notes here...\n\nYou can use Markdown syntax:\n# Header\n- @09:30 event\n- [ ] todo item\n**bold** *italic*\n- bullet list\n1. numbered list'**
  String get editorDailyHint;

  /// Snack bar after the day editor's Save button
  ///
  /// In en, this message translates to:
  /// **'Daily notes saved'**
  String get editorDailySaved;

  /// Snack bar when saving automatically while typing failed
  ///
  /// In en, this message translates to:
  /// **'Autosave failed: {error}'**
  String editorAutosaveFailed(String error);

  /// Snack bar when the Save button failed
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String editorSaveFailed(String error);

  /// Snack bar when 'Keep both' could not save the editor's text as a copy
  ///
  /// In en, this message translates to:
  /// **'Could not save your version: {error}'**
  String editorSaveCopyFailed(String error);

  /// Editor toolbar tooltip: makes the selection bold
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get editorBold;

  /// Editor toolbar tooltip: makes the selection italic
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get editorItalic;

  /// Editor toolbar tooltip: turns the line into a Markdown header
  ///
  /// In en, this message translates to:
  /// **'Header'**
  String get editorHeader;

  /// Editor toolbar tooltip: starts a bullet list item
  ///
  /// In en, this message translates to:
  /// **'Bullet List'**
  String get editorBulletList;

  /// Editor toolbar tooltip: starts a numbered list item
  ///
  /// In en, this message translates to:
  /// **'Numbered List'**
  String get editorNumberedList;

  /// Editor toolbar tooltip: checks or unchecks the line's todo, or makes the line a todo
  ///
  /// In en, this message translates to:
  /// **'Toggle Todo'**
  String get editorToggleTodo;

  /// Editor toolbar tooltip: starts the line with an unchecked todo
  ///
  /// In en, this message translates to:
  /// **'Todo Item'**
  String get editorTodoItem;

  /// Editor toolbar tooltip and title of the dialog that inserts an @HH:MM time
  ///
  /// In en, this message translates to:
  /// **'Insert Time'**
  String get editorInsertTime;

  /// Editor toolbar tooltip: wraps the selection in inline code
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get editorCode;

  /// Default snack bar after the editor's Save button
  ///
  /// In en, this message translates to:
  /// **'Content saved'**
  String get editorContentSaved;

  /// Text above the time button in the Insert Time dialog
  ///
  /// In en, this message translates to:
  /// **'Select time:'**
  String get editorSelectTime;

  /// What the Insert Time dialog will insert
  ///
  /// In en, this message translates to:
  /// **'Preview: {inserted}'**
  String editorTimePreview(String inserted);

  /// Button of the Insert Time dialog
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get editorInsert;

  /// Title of the dialog shown when the edited file changed on disk
  ///
  /// In en, this message translates to:
  /// **'File changed outside PlaneTxt'**
  String get editorConflictTitle;

  /// Conflict dialog text when the edited file was deleted on disk
  ///
  /// In en, this message translates to:
  /// **'Another app or a sync tool deleted this file while you were editing it.'**
  String get editorConflictDeleted;

  /// Conflict dialog text when the edited file changed on disk
  ///
  /// In en, this message translates to:
  /// **'Another app or a sync tool changed this file while you were editing it.'**
  String get editorConflictChanged;

  /// Conflict dialog text explaining the 'Keep both' button; quote that button's label
  ///
  /// In en, this message translates to:
  /// **'\"Keep both\" saves your version as a separate note.'**
  String get editorConflictKeepBothHint;

  /// Conflict dialog button (file deleted on disk): drops the editor's version
  ///
  /// In en, this message translates to:
  /// **'Discard mine'**
  String get editorConflictDiscardMine;

  /// Conflict dialog button: replaces the editor's text with the version on disk
  ///
  /// In en, this message translates to:
  /// **'Load theirs'**
  String get editorConflictLoadTheirs;

  /// Conflict dialog button: saves the editor's text as a copy, then loads the version on disk
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get editorConflictKeepBoth;

  /// Conflict dialog button (file deleted on disk): writes the file again with the editor's version
  ///
  /// In en, this message translates to:
  /// **'Recreate with mine'**
  String get editorConflictRecreateWithMine;

  /// Conflict dialog button: overwrites the version on disk with the editor's
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get editorConflictKeepMine;

  /// Hint of the search screen's field
  ///
  /// In en, this message translates to:
  /// **'Search days, the backlog and notes'**
  String get searchHint;

  /// Search screen before two letters were typed
  ///
  /// In en, this message translates to:
  /// **'Type to search'**
  String get searchPrompt;

  /// Search screen when nothing matches
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get searchNoResults;

  /// Snack bar when no app could open a link tapped in rendered Markdown
  ///
  /// In en, this message translates to:
  /// **'Could not open {link}'**
  String markdownOpenFailed(String link);

  /// Title of the screen listing the files with two conflicting versions
  ///
  /// In en, this message translates to:
  /// **'Sync conflicts'**
  String get conflictTitle;

  /// Shown on the conflicts screen once every conflict is resolved
  ///
  /// In en, this message translates to:
  /// **'No conflicting versions left.'**
  String get conflictNoneLeft;

  /// Explanation above the list of conflicting files
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One file changed in two places at once. Open it to compare both versions and keep what you need.} other{{count} files changed in two places at once. Open one to compare both versions and keep what you need.}}'**
  String conflictHeader(int count);

  /// Shown when a conflict copy cannot be read
  ///
  /// In en, this message translates to:
  /// **'This copy can\'t be read: {error}'**
  String conflictUnreadable(String error);

  /// Conflict detail, when the original file no longer exists
  ///
  /// In en, this message translates to:
  /// **'The file this copy was made from is gone. Keep the copy to put it back, or drop it.'**
  String get conflictCurrentGone;

  /// Conflict detail, when both versions are identical
  ///
  /// In en, this message translates to:
  /// **'Both versions hold the same text, so the copy can be dropped.'**
  String get conflictSameText;

  /// Legend of the line comparison between the two versions
  ///
  /// In en, this message translates to:
  /// **'Lines only in the copy are marked +, lines only in the current file are marked -.'**
  String get conflictDiffLegend;

  /// Label of the current version of a conflicting file
  ///
  /// In en, this message translates to:
  /// **'Current file'**
  String get conflictCurrentFile;

  /// Label of the conflict copy (the second version) of a file
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get conflictCopy;

  /// Button that keeps both versions of a conflicting file
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get conflictKeepBoth;

  /// Button that deletes a conflict copy whose original file is gone
  ///
  /// In en, this message translates to:
  /// **'Drop the copy'**
  String get conflictDropCopy;

  /// Button that keeps the current version and deletes the copy
  ///
  /// In en, this message translates to:
  /// **'Keep the current file'**
  String get conflictKeepCurrent;

  /// Button that replaces the current file by the copy
  ///
  /// In en, this message translates to:
  /// **'Keep the copy'**
  String get conflictKeepCopy;

  /// Snack bar after the conflict copy was deleted
  ///
  /// In en, this message translates to:
  /// **'Copy deleted'**
  String get conflictCopyDeleted;

  /// Snack bar after the conflict copy was kept under a file path
  ///
  /// In en, this message translates to:
  /// **'Copy kept as {path}'**
  String conflictCopyKeptAs(String path);

  /// Snack bar when resolving a conflict failed
  ///
  /// In en, this message translates to:
  /// **'The conflict can\'t be resolved: {error}'**
  String conflictCannotResolve(String error);

  /// Bottom navigation tab: the calendar
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get mainNavCalendar;

  /// Bottom navigation tab: the notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get mainNavNotes;

  /// Bottom navigation tab: the settings
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get mainNavSettings;

  /// Title of the dialog offering a storage folder on first launch
  ///
  /// In en, this message translates to:
  /// **'Where should your files live?'**
  String get mainStorageChoiceTitle;

  /// Text of the dialog offering a storage folder on first launch
  ///
  /// In en, this message translates to:
  /// **'PlaneTxt keeps your days and notes as plain Markdown files.\n\nPick a folder shared by a sync app (Syncthing, Dropbox, ...) to reach them from your other devices. By default they stay private to PlaneTxt: sync apps cannot see them, and uninstalling the app deletes them.\n\nYou can change this later in Settings.'**
  String get mainStorageChoiceBody;

  /// Button that keeps the app's private storage folder
  ///
  /// In en, this message translates to:
  /// **'Keep default'**
  String get mainKeepDefault;

  /// Button that opens the folder picker for the storage folder
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get mainChooseFolder;

  /// Banner shown while the storage folder is unreachable
  ///
  /// In en, this message translates to:
  /// **'Your storage folder can\'t be reached (deleted, moved, or access revoked). Until you select it again, changes are saved to the app\'s private folder and won\'t sync.'**
  String get mainStorageLost;

  /// Banner button that hides the storage folder warning for now
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get mainLater;

  /// Banner button that opens the folder picker again
  ///
  /// In en, this message translates to:
  /// **'Select folder'**
  String get mainSelectFolder;

  /// Banner announcing sync conflicts
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A file has two conflicting versions.} other{{count} files have two conflicting versions.}}'**
  String mainConflictCount(int count);

  /// Banner button that opens the sync conflicts screen
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get mainResolve;

  /// Banner shown while the app reads every file, total not known yet
  ///
  /// In en, this message translates to:
  /// **'Building cache...'**
  String get mainBuildingCache;

  /// Banner shown while the app reads every file
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{Building cache... {done}/{total} file} other{Building cache... {done}/{total} files}}'**
  String mainBuildingCacheProgress(int done, int total);

  /// Button that goes back to today in the calendar
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// Tooltip of the search button
  ///
  /// In en, this message translates to:
  /// **'Search days and notes'**
  String get calendarSearchTooltip;

  /// Tooltip of the quick add button
  ///
  /// In en, this message translates to:
  /// **'Quick add event or todo'**
  String get calendarQuickAddTooltip;

  /// Tooltip of the button that opens the day in the editor
  ///
  /// In en, this message translates to:
  /// **'Edit daily notes'**
  String get calendarEditTooltip;

  /// Tooltip of the menu with more actions on the day
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get calendarMoreTooltip;

  /// Menu item that copies or moves undone todos of previous days to this one
  ///
  /// In en, this message translates to:
  /// **'Carry over undone todos'**
  String get calendarCarryOverMenu;

  /// Menu item that opens the week review
  ///
  /// In en, this message translates to:
  /// **'Week review'**
  String get calendarWeekReviewMenu;

  /// Prompt offering to carry over the todos left undone on a previous day
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 todo left undone on {day}} other{{count} todos left undone on {day}}}'**
  String calendarUndoneOn(int count, String day);

  /// Button that opens the carry-over dialog from the prompt
  ///
  /// In en, this message translates to:
  /// **'Carry over'**
  String get calendarCarryOver;

  /// Shown when today has no file yet
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet today'**
  String get calendarNothingToday;

  /// Shown when a day other than today has no file
  ///
  /// In en, this message translates to:
  /// **'Nothing for this day'**
  String get calendarNothingThisDay;

  /// Button that opens the editor on today's empty day
  ///
  /// In en, this message translates to:
  /// **'Start the day'**
  String get calendarStartDay;

  /// Button that opens the editor on another empty day
  ///
  /// In en, this message translates to:
  /// **'Write this day'**
  String get calendarWriteDay;

  /// Button that opens the quick add dialog on an empty day
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get calendarQuickAdd;

  /// Snack bar when the day could not be saved
  ///
  /// In en, this message translates to:
  /// **'Could not save: {error}'**
  String calendarSaveFailed(String error);

  /// Snack bar when the day's file could not be read
  ///
  /// In en, this message translates to:
  /// **'This day\'s file could not be read (is it valid UTF-8 text?). It was left untouched.'**
  String get calendarReadFailed;

  /// Snack bar when there is nothing to carry over
  ///
  /// In en, this message translates to:
  /// **'No undone todos found in previous days'**
  String get calendarNoUndoneTodos;

  /// Snack bar after todos were moved to a day
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Moved 1 todo to {date}} other{Moved {count} todos to {date}}}'**
  String calendarTodosMoved(int count, String date);

  /// Snack bar after todos were copied to a day
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copied 1 todo to {date}} other{Copied {count} todos to {date}}}'**
  String calendarTodosCopied(int count, String date);

  /// Snack bar after todos were copied to a day and put aside behind a > in the day they came from
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copied 1 todo to {date} and set it aside in its day} other{Copied {count} todos to {date} and set them aside in their days}}'**
  String calendarTodosHidden(int count, String date);

  /// Title of the quick add dialog
  ///
  /// In en, this message translates to:
  /// **'Quick Add'**
  String get quickAddTitle;

  /// Subtitle of the quick add dialog: the day the line goes to
  ///
  /// In en, this message translates to:
  /// **'Adding to {date}'**
  String quickAddAddingTo(String date);

  /// Quick add choice: an event at a time
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get quickAddEvent;

  /// Quick add checkbox: the event runs the whole day, at no hour
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get quickAddAllDay;

  /// Quick add checkbox: write the log with the hour it was added at, which is what lets the day list the thing it happened among its events
  ///
  /// In en, this message translates to:
  /// **'With the hour it happened at'**
  String get quickAddLogWithHour;

  /// Quick add choice: a todo
  ///
  /// In en, this message translates to:
  /// **'Todo'**
  String get quickAddTodo;

  /// Quick add choice: a timestamped line of the day's log
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get quickAddLog;

  /// Quick add choice: a new note (shared text only)
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get quickAddNote;

  /// Hint of the quick add text field
  ///
  /// In en, this message translates to:
  /// **'Enter title...'**
  String get quickAddTitleHint;

  /// Quick add button for an event
  ///
  /// In en, this message translates to:
  /// **'Add Event'**
  String get quickAddAddEvent;

  /// Quick add button for a todo
  ///
  /// In en, this message translates to:
  /// **'Add Todo'**
  String get quickAddAddTodo;

  /// Quick add button for a log line
  ///
  /// In en, this message translates to:
  /// **'Add Log'**
  String get quickAddAddLog;

  /// Quick add button for a note
  ///
  /// In en, this message translates to:
  /// **'Save Note'**
  String get quickAddSaveNote;

  /// Snack bar when the quick add text is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter a title'**
  String get quickAddTitleRequired;

  /// Snack bar after an event was added
  ///
  /// In en, this message translates to:
  /// **'Event added'**
  String get quickAddEventAdded;

  /// Snack bar after a todo was added
  ///
  /// In en, this message translates to:
  /// **'Todo added'**
  String get quickAddTodoAdded;

  /// Snack bar after a log line was added
  ///
  /// In en, this message translates to:
  /// **'Log added'**
  String get quickAddLogAdded;

  /// Snack bar after a note was saved
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get quickAddNoteSaved;

  /// Title of the dialog that copies or moves undone todos to the selected day
  ///
  /// In en, this message translates to:
  /// **'Carry over undone todos'**
  String get refillTitle;

  /// Choice: the todos leave their day
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get refillMove;

  /// Choice: the todos stay in their day too
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get refillCopy;

  /// Explains the Move choice
  ///
  /// In en, this message translates to:
  /// **'They leave their day and appear on the selected one.'**
  String get refillMoveHelp;

  /// Explains the Copy choice
  ///
  /// In en, this message translates to:
  /// **'They stay in their day and also appear on the selected one.'**
  String get refillCopyHelp;

  /// Button that ticks every todo
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get refillSelectAll;

  /// Button that unticks every todo
  ///
  /// In en, this message translates to:
  /// **'Select None'**
  String get refillSelectNone;

  /// Button that moves the ticked todos to the selected day
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get refillMoveHere;

  /// Button that copies the ticked todos to the selected day
  ///
  /// In en, this message translates to:
  /// **'Copy here'**
  String get refillCopyHere;

  /// Choice: the todos are copied to the selected day and put aside in their own
  ///
  /// In en, this message translates to:
  /// **'Copy and hide'**
  String get refillCopyAndHide;

  /// Explains the Copy and hide choice
  ///
  /// In en, this message translates to:
  /// **'They appear on the selected one, and are put aside in their day, which keeps them to read and shows them nowhere.'**
  String get refillCopyAndHideHelp;

  /// Button that copies the ticked todos to the selected day and puts them aside in the day they came from
  ///
  /// In en, this message translates to:
  /// **'Copy and hide here'**
  String get refillCopyAndHideHere;

  /// Settings tile title: the day a week begins on, which the month grid, the week review and the date pickers all follow
  ///
  /// In en, this message translates to:
  /// **'Week Starts On'**
  String get weekStartTitle;

  /// Subtitle of the week start settings row while the day comes from the app's language rather than from the person
  ///
  /// In en, this message translates to:
  /// **'{day}, where the language says'**
  String weekStartByLanguage(String day);

  /// Title of the settings dialog choosing the day a week begins on
  ///
  /// In en, this message translates to:
  /// **'Week Starts On'**
  String get weekStartDialogTitle;

  /// Explanation at the top of the week start dialog: the things that follow the choice
  ///
  /// In en, this message translates to:
  /// **'The month grid, the week review and the date pickers all begin a week on this day.'**
  String get weekStartExplanation;

  /// Choice in the week start dialog, the default: let the app's language decide where the week begins
  ///
  /// In en, this message translates to:
  /// **'Where the language says'**
  String get weekStartLanguageChoice;

  /// Explanation under the choice to let the app's language say where the week begins
  ///
  /// In en, this message translates to:
  /// **'French begins the week on Monday and American English on Sunday. The calendar follows the language of the app.'**
  String get weekStartLanguageDescription;

  /// Title of the week review screen
  ///
  /// In en, this message translates to:
  /// **'Week review'**
  String get weekReviewTitle;

  /// Tooltip of the button showing the previous week
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get weekReviewPreviousWeek;

  /// Tooltip of the button showing the next week
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get weekReviewNextWeek;

  /// The week's first and last days
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String weekReviewRange(String start, String end);

  /// Counts of the week: todos done, todos still open, events
  ///
  /// In en, this message translates to:
  /// **'{doneCount} done, {openCount} still open, {eventCount, plural, =1{1 event} other{{eventCount} events}}'**
  String weekReviewSummary(int doneCount, int openCount, int eventCount);

  /// Section of the todos carried over from day to day
  ///
  /// In en, this message translates to:
  /// **'Carried over'**
  String get weekReviewCarriedOver;

  /// How many days a carried-over todo appeared on
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{on 1 day} other{on {count} days}}'**
  String weekReviewOnDays(int count);

  /// Section of the todos still undone
  ///
  /// In en, this message translates to:
  /// **'Still open'**
  String get weekReviewStillOpen;

  /// Section of the todos done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get weekReviewDone;

  /// Section of the week's events
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get weekReviewEvents;

  /// Title of the day's events section
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get dayEvents;

  /// Title of the day's todos section
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get dayTasks;

  /// Title of the day's log section
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get dayLogs;

  /// Title of the day's free notes section
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get dayNotes;

  /// Menu item that opens the day's file on the line a row shows, from a long press on the row or its right click
  ///
  /// In en, this message translates to:
  /// **'Edit in the file'**
  String get dayEditInFile;

  /// Menu item that puts a todo out of the day's sight, from a long press on a todo row
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get todoHide;

  /// Menu item that sends a todo to a later day, from a long press on a todo row
  ///
  /// In en, this message translates to:
  /// **'Postpone'**
  String get todoPostpone;

  /// Reason said under the greyed entries of a checked todo's menu
  ///
  /// In en, this message translates to:
  /// **'A todo the day is done with stays where it is.'**
  String get todoMenuDone;

  /// Heading of the date picker that chooses the day a todo is postponed to
  ///
  /// In en, this message translates to:
  /// **'Which day should take it?'**
  String get todoPostponeHelp;

  /// Snack bar after a todo was hidden, with an Undo action
  ///
  /// In en, this message translates to:
  /// **'Todo set aside in its day'**
  String get todoHidden;

  /// Snack bar after a todo was sent to a later day, with an Undo action
  ///
  /// In en, this message translates to:
  /// **'Postponed to {date}'**
  String todoPostponed(String date);

  /// Snack bar when a todo reached the day it was sent to while the day it came from could not be written, so the day shows it twice; offers Undo
  ///
  /// In en, this message translates to:
  /// **'Postponed to {date}, but its day was not written and shows it still'**
  String todoStillInDay(String date);

  /// Snack bar when a todo was hidden or postponed but the file no longer holds it, so nothing was written
  ///
  /// In en, this message translates to:
  /// **'That todo is no longer in the day'**
  String get todoNoLongerThere;

  /// Error dialog message when the app could not start
  ///
  /// In en, this message translates to:
  /// **'Failed to initialize the application. Please restart app.'**
  String get errorInitFailed;

  /// Error message when reading or writing a file failed
  ///
  /// In en, this message translates to:
  /// **'Failed to perform file operation. Please check your storage permissions.'**
  String get errorFileOperation;

  /// Error message when a folder could not be accessed
  ///
  /// In en, this message translates to:
  /// **'Failed to access directory. Please check your storage permissions.'**
  String get errorDirectory;

  /// Error message when a system permission is missing
  ///
  /// In en, this message translates to:
  /// **'Permission denied. Please grant necessary permissions.'**
  String get errorPermissionDenied;

  /// Error message when a file could not be read as expected
  ///
  /// In en, this message translates to:
  /// **'Failed to parse content. The file format may be invalid.'**
  String get errorParse;

  /// Error message when what the user typed is not valid
  ///
  /// In en, this message translates to:
  /// **'Invalid input. Please check your data and try again.'**
  String get errorValidation;

  /// Error message after a network failure
  ///
  /// In en, this message translates to:
  /// **'Network error. Please check your internet connection.'**
  String get errorNetwork;

  /// Error message when the home screen widget could not be updated
  ///
  /// In en, this message translates to:
  /// **'Widget operation failed. Please try again.'**
  String get errorWidget;

  /// Error message when a notification could not be shown
  ///
  /// In en, this message translates to:
  /// **'Failed to send notification. Please check your notification settings.'**
  String get errorNotification;

  /// Error message for an error of unknown kind
  ///
  /// In en, this message translates to:
  /// **'An error occurred. Please try again.'**
  String get errorGeneric;

  /// Title of the screen shown in place of a part of the app that crashed
  ///
  /// In en, this message translates to:
  /// **'Oops! Something went wrong'**
  String get errorScreenTitle;

  /// Message of the crash screen for an unknown error
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Please restart the app.'**
  String get errorUnexpected;

  /// Settings, daily file name template: error when the field is empty
  ///
  /// In en, this message translates to:
  /// **'The template cannot be empty.'**
  String get errorTemplateEmpty;

  /// Settings, daily file name template: error when it contains a backslash
  ///
  /// In en, this message translates to:
  /// **'The template cannot hold a backslash \\ character.'**
  String get errorTemplatePathSeparator;

  /// Settings, daily file name template: error when a / does not sit between two plain folder names (empty part, . or ..)
  ///
  /// In en, this message translates to:
  /// **'Every folder between the / of the template needs a plain name.'**
  String get errorTemplateFolderName;

  /// Settings, daily file name template: error when it contains a character forbidden in file names; keep the list of characters as is
  ///
  /// In en, this message translates to:
  /// **'The template cannot hold : * ? \" < > | characters.'**
  String get errorTemplateIllegalCharacters;

  /// Settings, daily file name template: error when it starts with a dot
  ///
  /// In en, this message translates to:
  /// **'The template cannot start with a dot.'**
  String get errorTemplateLeadingDot;

  /// Settings, daily file name template: error when a date placeholder is missing
  ///
  /// In en, this message translates to:
  /// **'The template must hold {placeholder}.'**
  String errorTemplateMissing(String placeholder);

  /// Settings, daily file name template: error when a date placeholder appears twice
  ///
  /// In en, this message translates to:
  /// **'The template must hold {placeholder} only once.'**
  String errorTemplateRepeated(String placeholder);

  /// Snack bar when text shared from another app could not be saved
  ///
  /// In en, this message translates to:
  /// **'Could not save: {error}'**
  String shareSaveError(String error);

  /// Snack bar when a calendar file shared to the app is empty or unreadable
  ///
  /// In en, this message translates to:
  /// **'File is empty or could not be read'**
  String get icsFileEmpty;

  /// Snack bar when a file shared to the app could not be read
  ///
  /// In en, this message translates to:
  /// **'Error reading file: {error}'**
  String icsReadError(String error);

  /// Snack bar when the file shared to the app is not an .ics calendar
  ///
  /// In en, this message translates to:
  /// **'This is not a calendar file (.ics): nothing was imported'**
  String get icsNotACalendar;

  /// Snack bar when a shared calendar file holds no event
  ///
  /// In en, this message translates to:
  /// **'No events found in calendar file'**
  String get icsNoEvents;

  /// Snack bar when a shared calendar file could not be imported
  ///
  /// In en, this message translates to:
  /// **'Error processing calendar: {error}'**
  String icsProcessError(String error);

  /// Title of the dialog that confirms the import of events from a calendar file
  ///
  /// In en, this message translates to:
  /// **'Add Calendar Events'**
  String get icsAddTitle;

  /// Calendar import dialog: line above the list of the events to import
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Found 1 event to add:} other{Found {count} events to add:}}'**
  String icsFoundEvents(int count);

  /// Calendar import dialog: button that adds the events to the days
  ///
  /// In en, this message translates to:
  /// **'Add Events'**
  String get icsAddButton;

  /// Snack bar after a calendar import when every event was already in the days
  ///
  /// In en, this message translates to:
  /// **'These events are already in PlaneTxt'**
  String get icsAlreadyThere;

  /// Snack bar after a calendar import
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 event} other{Added {count} events}}'**
  String icsAdded(int count);

  /// Snack bar after a calendar import where some events were already in the days
  ///
  /// In en, this message translates to:
  /// **'{added, plural, =1{Added 1 event} other{Added {added} events}}, {skipped} already there'**
  String icsAddedSomeSkipped(int added, int skipped);

  /// Snack bar when imported events could not be written to the days
  ///
  /// In en, this message translates to:
  /// **'Error adding events: {error}'**
  String icsAddError(String error);

  /// Name of the Android notification channel of event reminders, shown in the system settings
  ///
  /// In en, this message translates to:
  /// **'Event Reminders'**
  String get notificationChannelName;

  /// Description of the Android notification channel of event reminders
  ///
  /// In en, this message translates to:
  /// **'Notifications for upcoming events in PlaneTxt'**
  String get notificationChannelDescription;

  /// Linux: label of the default action of a reminder notification
  ///
  /// In en, this message translates to:
  /// **'Open notification'**
  String get notificationOpenAction;

  /// Home screen widget when today's file is empty
  ///
  /// In en, this message translates to:
  /// **'No content for today'**
  String get homeWidgetNoContentToday;

  /// Home screen widget: title of the list of today's events
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get homeWidgetEvents;

  /// Home screen widget: title of the list of today's todos
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get homeWidgetTasks;

  /// Home screen widget when today has neither event nor todo
  ///
  /// In en, this message translates to:
  /// **'No events or tasks for today'**
  String get homeWidgetNoEventsOrTasks;

  /// Home screen widget when there is no note to show
  ///
  /// In en, this message translates to:
  /// **'No recent notes'**
  String get homeWidgetNoRecentNotes;

  /// Bottom navigation tab: the ideas and the undated todos of the backlog file
  ///
  /// In en, this message translates to:
  /// **'Backlog'**
  String get mainNavBacklog;

  /// The backlog's header, under its name: how many lines nobody has turned into anything yet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No idea to process} =1{1 idea to process} other{{count} ideas to process}}'**
  String backlogIdeaCount(int count);

  /// Tooltip for the count under the backlog's name, and for the dot on its tab
  ///
  /// In en, this message translates to:
  /// **'What the red dot counts: lines nobody has turned into anything yet'**
  String get backlogIdeaCountTooltip;

  /// Section of the backlog: the todos that are actionable, with no day chosen for them
  ///
  /// In en, this message translates to:
  /// **'Todos with no day'**
  String get backlogSectionTodos;

  /// Floating button on the backlog: writes a line at the end of the file
  ///
  /// In en, this message translates to:
  /// **'Write an idea'**
  String get backlogAddButton;

  /// Title of the dialog behind the backlog's capture button
  ///
  /// In en, this message translates to:
  /// **'Something with no day yet'**
  String get backlogAddTitle;

  /// Hint of the field the backlog line is typed in
  ///
  /// In en, this message translates to:
  /// **'Write it down'**
  String get backlogAddHint;

  /// Said when an idea is written down without anything typed in the field
  ///
  /// In en, this message translates to:
  /// **'Nothing was typed'**
  String get backlogAddEmpty;

  /// Confirmation once a line has been added to the backlog: it is in the file, and the dot counts it
  ///
  /// In en, this message translates to:
  /// **'Written down as an idea'**
  String get backlogAddDone;

  /// Backlog's action to open the whole file in the editor
  ///
  /// In en, this message translates to:
  /// **'Edit the file'**
  String get backlogEditFile;

  /// Hint under the backlog's path, saying what the file is
  ///
  /// In en, this message translates to:
  /// **'A plain Markdown file, which another program can write to as well'**
  String get backlogFileHint;

  /// The backlog when its file holds neither an idea nor a todo
  ///
  /// In en, this message translates to:
  /// **'Nothing to process'**
  String get backlogEmpty;

  /// Second line of the empty backlog, saying what would appear here
  ///
  /// In en, this message translates to:
  /// **'Any line that is no header and no todo is an idea, and shows here: one written below, or one another program pipes into the file.'**
  String get backlogEmptyHint;

  /// The backlog when no storage folder has been chosen, so its file cannot be looked at
  ///
  /// In en, this message translates to:
  /// **'There is no storage folder for a pile to live in'**
  String get backlogNoStorage;

  /// The backlog when its file cannot be read - said rather than shown as empty
  ///
  /// In en, this message translates to:
  /// **'The backlog could not be read'**
  String get backlogUnreadable;

  /// Said when a line's edit was refused because the file moved under it
  ///
  /// In en, this message translates to:
  /// **'The file changed elsewhere, so nothing was written. It is shown as it stands.'**
  String get backlogRefused;

  /// Menu action on an idea: writes the todo mark in front of the line
  ///
  /// In en, this message translates to:
  /// **'Make it a todo'**
  String get backlogMarkTodo;

  /// Reason under the greyed-out action, for a line that carries a mark of another program's
  ///
  /// In en, this message translates to:
  /// **'Another program marked this line: a note, a log or an event'**
  String get backlogMarkedByAnother;

  /// Tooltip of a backlog line's menu, which holds what it can become
  ///
  /// In en, this message translates to:
  /// **'What to do with this line'**
  String get backlogLineMenu;

  /// Tooltip on the mark that opens what is written under a todo, in the backlog or in a day
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line written under it} other{{count} lines written under it}}'**
  String bodyMoreLines(int count);

  /// Menu action on a backlog line: opens the file in the editor with that line in view
  ///
  /// In en, this message translates to:
  /// **'Find it in the file'**
  String get backlogFindLine;

  /// Menu action on a line: writes it out of the file, which no mark is doing
  ///
  /// In en, this message translates to:
  /// **'Take it out'**
  String get backlogDelete;

  /// Confirmation once a line has been written out of the backlog, with an Undo action beside it
  ///
  /// In en, this message translates to:
  /// **'Out of the file: {text}'**
  String backlogDeleted(String text);

  /// Menu action on a backlog todo: sends it, with what is written under it, to a day chosen in a picker
  ///
  /// In en, this message translates to:
  /// **'Give it a day'**
  String get backlogSchedule;

  /// Reason under the greyed action, for a backlog todo that has been ticked off
  ///
  /// In en, this message translates to:
  /// **'It is already ticked off'**
  String get backlogScheduleDone;

  /// Said when a backlog todo has no words on it, so there is nothing to send to a day
  ///
  /// In en, this message translates to:
  /// **'That line is nothing a day could hold'**
  String get backlogScheduleNothing;

  /// Confirmation once a backlog todo has been written into a day, with an Undo action beside it
  ///
  /// In en, this message translates to:
  /// **'Sent to {date}'**
  String backlogScheduled(String date);

  /// Said when a backlog todo reached its day while the backlog could not be written, so the two show it; offers Undo
  ///
  /// In en, this message translates to:
  /// **'Sent to {date}, but the backlog was not written and holds it still'**
  String backlogScheduledInBoth(String date);

  /// Said when the backlog or its day could not be written at all
  ///
  /// In en, this message translates to:
  /// **'The backlog could not be written: {error}'**
  String backlogWriteFailed(String error);

  /// Hint of the editor opened on the backlog file, saying what its lines mean
  ///
  /// In en, this message translates to:
  /// **'One line per thought. A header is structure, `- [ ]` is a todo with no day, and anything else is an idea.'**
  String get backlogEditorHint;

  /// Confirmation once the backlog file has been saved
  ///
  /// In en, this message translates to:
  /// **'Backlog saved'**
  String get backlogEditorSaved;

  /// Subtitle of the app bar of a file opened on a terminal, saying who writes the file
  ///
  /// In en, this message translates to:
  /// **'The program writes the file when you tell it to, and the app reads it back.'**
  String get terminalEditorSubtitle;

  /// Tooltip of the action that tells the program on the terminal to close itself
  ///
  /// In en, this message translates to:
  /// **'Ask the program to close; it refuses while something is unsaved, which is its rule and not this app\'s'**
  String get terminalQuitTooltip;

  /// Action that leaves the terminal page once the program on it has gone
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get terminalClose;

  /// Shown when the terminal command was left empty
  ///
  /// In en, this message translates to:
  /// **'There is no command to run. Name one in the settings.'**
  String get terminalNoCommand;

  /// Shown when the configured command could not be started at all
  ///
  /// In en, this message translates to:
  /// **'{command} did not start: {error}'**
  String terminalDidNotStart(String command, String error);

  /// Shown when the command died at once, usually because the program it names is not installed
  ///
  /// In en, this message translates to:
  /// **'The command ended as soon as it had started. What it said is on the screen.'**
  String get terminalEndedEarly;

  /// Shown by a build of the app with no way to start a program, which a phone or a web page is
  ///
  /// In en, this message translates to:
  /// **'This build of the app cannot open a program.'**
  String get terminalNotHere;

  /// Tooltip of the action that hands the file to the program named in the settings
  ///
  /// In en, this message translates to:
  /// **'Open in a terminal editor'**
  String get terminalOpenTooltip;

  /// Settings section holding the switch and the command of the terminal editor
  ///
  /// In en, this message translates to:
  /// **'A terminal editor'**
  String get prefsSectionTerminal;

  /// Settings switch title: files open in the machine's own program rather than in the app's editor
  ///
  /// In en, this message translates to:
  /// **'Edit text in a terminal editor'**
  String get terminalEnableTitle;

  /// Subtitle of the switch that hands files to the machine's own program
  ///
  /// In en, this message translates to:
  /// **'A day, a note or the pile open in the program you name, on a terminal drawn inside the app. The program writes the file when told to, and the app reads it back. Where the app\'s editor repairs a day\'s headers, this one writes what it is given.'**
  String get terminalEnableSubtitle;

  /// Title of the field naming the program a file is opened with
  ///
  /// In en, this message translates to:
  /// **'The command that opens a file'**
  String get terminalCommandTitle;

  /// Explanation under the field naming the program a file is opened with; the names are environment variables and stay as they are
  ///
  /// In en, this message translates to:
  /// **'It runs in a shell, so write it as you would type it. PLANETXT_FILE is the file and PLANETXT_LINE the line to open on, 0 when nothing was asked for; PLANETXT_BACKGROUND is dark or light, the colour of the page, and PLANETXT_SWAPDIR a folder for the droppings a program leaves beside an open file.'**
  String get terminalCommandExplanation;

  /// Title of the settings for the font the terminal editor draws its grid with
  ///
  /// In en, this message translates to:
  /// **'The terminal\'s letters'**
  String get terminalFontTitle;

  /// Hint of the field naming the terminal editor's font family
  ///
  /// In en, this message translates to:
  /// **'Font family, empty for the system\'s monospace'**
  String get terminalFontFamilyHint;

  /// Label of the slider for the terminal editor's font size
  ///
  /// In en, this message translates to:
  /// **'Size of the letters'**
  String get terminalFontSizeLabel;

  /// Said under the font settings: they take effect on the next file opened
  ///
  /// In en, this message translates to:
  /// **'A file already open keeps the letters it opened with.'**
  String get terminalFontNote;

  /// Tooltip of the button in the command field that puts the app's own command back
  ///
  /// In en, this message translates to:
  /// **'Back to the command the app suggests'**
  String get terminalCommandReset;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
