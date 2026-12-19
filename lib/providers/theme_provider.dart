import 'dart:async';

import 'package:home_widget/home_widget.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/material.dart';

import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/services/folder_config_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/services/theme_file_service.dart';
import 'package:planetxt/services/widget_service.dart';
import 'package:planetxt/themes/app_themes.dart';
import 'package:planetxt/utils/logger.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  AppTheme _appTheme = AppTheme.gruvbox;

  // A desktop's light or dark, heard from a file the person named: the file,
  // the pattern its first line is matched against, and which theme a match
  // brings. `_fileDark` is what that rule answered last - null while it answers
  // nothing, which is the whole of the difference between "the file says light"
  // and "the file has not answered": the first is a theme, the second leaves the
  // switch on screen to answer as it always did.
  String _themeModeFile = '';
  String _themeModeRegex = '';
  bool _triggerDark = true;
  bool? _fileDark;

  String? _customStoragePath;
  String? _storageTreeUri;
  String? _storageTreeName;
  String? _customDailiesPath;
  String _dailyTemplate = '';
  String _dailyFileNameTemplate = AppConstants.defaultDailyFileNameTemplate;
  bool _widgetDarkTheme = false;
  double _widgetTransparency =
      1.0; // 1.0 = fully opaque, 0.0 = fully transparent
  double _widgetTextSize = 14.0;
  String _todoHeaderRegex = AppConstants.defaultTodoHeaderRegex;
  String _eventHeaderRegex = AppConstants.defaultEventHeaderRegex;
  String _logHeaderRegex = AppConstants.defaultLogHeaderRegex;
  String _notesHeaderRegex = AppConstants.defaultNotesHeaderRegex;
  bool _notesOnlyInNotesChapter = false;

  /// A text file opened in the machine's own program rather than in the app's
  /// editor, wherever that is possible. See its setter for what it is worth.
  bool _editInTerminal = false;

  /// The command line that opens a file, and the letters it is drawn in. Both
  /// are read when an editor is opened, so a change reaches the next one.
  String _terminalCommand = AppConstants.defaultTerminalCommand;
  String _terminalFontFamily = '';
  double _terminalFontSize = AppConstants.defaultTerminalFontSize;

  // The folder's own words - `conf.json` and `templates/daily.md` within
  // its config folder, `.planetxt` or plain `planetxt` at its root, read
  // when storage opens and rewritten with every settings edit. Where the
  // folder speaks, it answers for every device alike; where it is silent,
  // this device's memory still does, until a first edit gives the folder
  // its voice.
  FolderConfig? _folder;
  String? _folderTemplate;

  // Where the folder keeps its words - the dotted or the plain name,
  // as read; null while it has kept none, in which case the first edit
  // creates the plain one.
  String? _folderDir;
  static const String _themeKey = 'theme_mode';
  static const String _appThemeKey = 'app_theme';
  static const String _storagePathKey = 'storage_path';
  static const String _templateKey = 'daily_template';
  // Legacy keys used by older versions (kept for migration).
  // Older code incorrectly included the `flutter.` prefix, which ends up being
  // double-prefixed on Android (`flutter.flutter.*`).
  static const String _legacyWidgetThemeKey = 'flutter.widget_dark_theme';
  static const String _legacyWidgetTransparencyKey =
      'flutter.widget_transparency';
  static const String _todoHeaderRegexKey = 'todo_header_regex';
  static const String _eventHeaderRegexKey = 'event_header_regex';
  static const String _logHeaderRegexKey = 'log_header_regex';

  ThemeMode get themeMode => _themeMode;

  /// The theme the window wears: what the file's rule answers while it answers
  /// anything, and the switch on screen otherwise.
  ///
  /// The rule outranks that switch, and the switch says so - the settings row is
  /// greyed out while this answers, rather than being quietly beaten. What was
  /// picked there is kept untouched, so clearing the path hands the switch back
  /// exactly as it was left.
  ThemeMode get effectiveThemeMode => _fileDark == null
      ? _themeMode
      : (_fileDark! ? ThemeMode.dark : ThemeMode.light);

  /// Whether the file has the theme right now, which is what greys the switch
  /// out. A rule with a hole in it - no file at the name, no pattern to match
  /// with - has not answered, and leaves the switch in hand.
  bool get themeFileHasTheme => _fileDark != null;

  /// The file the theme is heard from, as named in the settings; empty where
  /// none is named and the platform's own answer stands.
  String get themeModeFile => _themeModeFile;

  /// The pattern its first line is matched against, as typed; empty is a rule
  /// with the pattern still missing, which decides nothing.
  String get themeModeRegex => _themeModeRegex;

  /// Whether a match means dark. Its opposite, a match means light, is the other
  /// half of what the switch cannot hear on a desktop: a script that prints the
  /// name of a light theme is as common as one that prints a dark one.
  bool get themeModeTriggerIsDark => _triggerDark;

  /// What the rule is waiting for, where it is a field away from deciding
  /// anything: said on the settings row rather than left to be guessed, because
  /// a theme that never arrives looks exactly like a broken app.
  ThemeFileSilence? get themeFileSilence {
    if (!ThemeFileService.available ||
        _themeModeFile.isEmpty ||
        themeFileHasTheme) {
      return null;
    }
    return ThemeFileService().silentAbout;
  }

  /// Whether [pattern] is words an expression can be made of, which the settings
  /// field asks of every keystroke so a broken one is caught while it is typed.
  static bool patternIsSound(String pattern) =>
      pattern.trim().isEmpty || ThemeFileService.rule(pattern) != null;

  AppTheme get appTheme => _appTheme;
  String? get customStoragePath => _customStoragePath;
  String? get storageTreeUri => _storageTreeUri;
  String? get storageTreeName => _storageTreeName;

  /// The folder holding the days' files, relative to the storage root,
  /// while one was named - the folder's own words first, this device's
  /// memory while the folder says nothing (null: the default `dailies`
  /// folder).
  String? get customDailiesPath =>
      _folder != null ? _folder!.dailiesFolder : _customDailiesPath;

  /// Where the file of what has no day yet lives, as the folder says in
  /// `backlog.file`; null while it says nothing, and the default beside
  /// the days' files then answers. Nothing is remembered on the device for
  /// this one, unlike the days' folder: a pile of lines that some other
  /// program pipes into is one file of one folder, not one file per device
  /// that happens to be looking at it. Settings writes it to the folder, and
  /// [setBacklogFile] says whether the folder was reached.
  String? get backlogFile => _folder?.backlogFile;

  /// The template a missing day is written from: the folder's
  /// `.templates/daily.md` where it keeps one, its JSON's words failing
  /// that, the device's memory where the folder is silent, and the
  /// built-in day beneath everything.
  String get dailyTemplate =>
      _folderTemplate ??
      _folder?.dailyTemplate ??
      (_folder != null ? FolderDefaults.dailyTemplate : _dailyTemplate);

  /// Template naming the days' files, e.g. `YYYY-MM-DD-Agenda`.
  String get dailyFileNameTemplate => _folder != null
      ? _folder!.dailyFileNameTemplate ?? FolderDefaults.dailyFileNameTemplate
      : _dailyFileNameTemplate;
  bool get widgetDarkTheme => _widgetDarkTheme;
  double get widgetTransparency => _widgetTransparency;
  double get widgetTextSize => _widgetTextSize;
  String get todoHeaderRegex => _folder != null
      ? _folder!.todoHeaderRegex ?? FolderDefaults.todoHeaderRegex
      : _todoHeaderRegex;
  String get eventHeaderRegex => _folder != null
      ? _folder!.eventHeaderRegex ?? FolderDefaults.eventHeaderRegex
      : _eventHeaderRegex;
  String get logHeaderRegex => _folder != null
      ? _folder!.logHeaderRegex ?? FolderDefaults.logHeaderRegex
      : _logHeaderRegex;

  /// The chapter whose lines the day keeps as notes, once the day is asked to
  /// keep its unmarked lines there.
  String get notesHeaderRegex => _folder != null
      ? _folder!.notesHeaderRegex ?? FolderDefaults.notesHeaderRegex
      : _notesHeaderRegex;

  /// Whether a line that says nothing about itself is a note only in the
  /// chapter of the notes, and prose everywhere else.
  bool get notesOnlyInNotesChapter => _folder != null
      ? _folder!.notesOnlyInNotesChapter ??
          FolderDefaults.notesOnlyInNotesChapter
      : _notesOnlyInNotesChapter;

  /// Whether editing a day, a note or the pile open hands the file to the
  /// machine's own program on a terminal drawn inside the app, in place of the
  /// app's editor. The switch is one for all three: the same program is a good
  /// editor of a day, of a note and of the backlog, and a person who wants one
  /// of them in the app's editor wants all of them there.
  bool get editInTerminal => _editInTerminal;

  /// The command line run to open a file, with the file and the line in its
  /// environment rather than in its arguments - see `terminalLaunch`.
  String get terminalCommand => _terminalCommand;

  /// The command line as the person's own, or the app's current suggestion.
  ///
  /// A stored copy of a command the app itself suggested is nobody's choice: the
  /// field writes what it holds when it is left, so an untouched suggestion gets
  /// stored, and a suggestion of ours has been corrected once already. Only a
  /// word-for-word copy of an old one counts for nothing, which is what leaves a
  /// command someone typed - even one that reads like ours - exactly as they left
  /// it.
  static String _commandStillTheirs(String? stored) {
    final written = stored?.trim() ?? '';
    if (written.isEmpty ||
        AppConstants.retiredTerminalCommands.contains(written)) {
      return AppConstants.defaultTerminalCommand;
    }
    return written;
  }

  /// The terminal's letters: an empty family is the system's own monospace.
  String get terminalFontFamily => _terminalFontFamily;
  double get terminalFontSize => _terminalFontSize;

  bool get isInitialized => true;

  // The shape a day is meant to have, built from the five settings that say
  // so and kept until one of them changes. Cached rather than rebuilt on
  // every read: a build method asks what the chapters are, and the answer
  // compiles four expressions to give it.
  String? _shapedFrom;
  DayShape? _dayShape;
  ShapeCheck? _shapeCheck;

  /// The shape a day is meant to have as these settings now say it: the
  /// template a fresh day is written from, and the four patterns that
  /// recognise its chapters. Whatever the folder's words or a settings edit
  /// leaves behind, this reads the same five words the writers do, so a day
  /// and a warning can never disagree about the shape of the day.
  DayShape get dayShape {
    _mindTheSettings();
    return _dayShape!;
  }

  /// What the template answers when each pattern asks where its chapter
  /// belongs: a warning per chapter that cannot be trusted, never a
  /// refusal. Read this to say what is wrong; read [dayShape] to fix it.
  ShapeCheck get shapeCheck {
    // The settings are asked about here too, and not left to [dayShape]:
    // this getter may answer from memory, never asking the shape at all,
    // so nothing else would notice an edit of the template.
    _mindTheSettings();
    return _shapeCheck ??= _dayShape!.check();
  }

  /// Starts afresh when any of the five settings moved: the joined word of
  /// them stands for all five, joined by a character none can hold.
  void _mindTheSettings() {
    final said = [
      dailyTemplate,
      eventHeaderRegex,
      todoHeaderRegex,
      logHeaderRegex,
      notesHeaderRegex,
    ].join('\u0000');
    if (said == _shapedFrom) return;
    _shapedFrom = said;
    _shapeCheck = null;
    _dayShape = DayShape(template: dailyTemplate, patterns: _patterns);
  }

  /// The four patterns as they now stand.
  Map<DayChapter, String> get _patterns => {
        DayChapter.events: eventHeaderRegex,
        DayChapter.todos: todoHeaderRegex,
        DayChapter.logs: logHeaderRegex,
        DayChapter.notes: notesHeaderRegex,
      };

  /// The shape one edit would add up to: the five words with one of them read
  /// as typed, whether that is the template or one chapter's pattern. For a
  /// settings dialog to say what a person is writing while they write it;
  /// nothing here is kept or saved, and the shape a day is grown from stays
  /// [dayShape] until the edit is made.
  DayShape shapeWith(
      {String? template, DayChapter? chapter, String? pattern}) {
    final patterns = Map.of(_patterns);
    if (chapter != null) patterns[chapter] = pattern ?? '';
    return DayShape(template: template ?? dailyTemplate, patterns: patterns);
  }

  ThemeProvider() {
    Log.i('🚀 ThemeProvider: Constructor called');
    _initialize();
  }

  /// SharedPreferences is loaded before runApp (SharedPrefsService), so all
  /// values are available synchronously - no loading gate needed. Only the
  /// side effects (widget sync, legacy key migration) stay async.
  void _initialize() {
    final prefs = SharedPrefsService.instance;

    _themeMode = ThemeMode.values[prefs.getInt(_themeKey) ?? 0];
    // A desktop's file, pattern and trigger, and the answer the first two gave
    // before the first frame (see ThemeFileService.prime, which main awaits):
    // the window should not open in the wrong theme and correct itself once this
    // read lands. The trigger is applied here rather than heard, since the
    // service only ever says whether a line matched.
    final desktop = ThemeFileService.available;
    _themeModeFile = desktop
        ? (prefs.getString(AppConstants.themeModeFileKey) ?? '').trim()
        : '';
    _themeModeRegex = desktop
        ? (prefs.getString(AppConstants.themeModeRegexKey) ?? '').trim()
        : '';
    _triggerDark =
        !desktop || (prefs.getBool(AppConstants.themeModeTriggerKey) ?? true);
    _fileDark = _heard(ThemeFileService().matched);
    _appTheme =
        AppTheme.values[prefs.getInt(_appThemeKey) ?? AppTheme.gruvbox.index];
    _customStoragePath = prefs.getString(_storagePathKey);
    _storageTreeUri = prefs.getString(AppConstants.storageTreeUriKey);
    _storageTreeName = prefs.getString(AppConstants.storageTreeNameKey);
    _customDailiesPath = prefs.getString(AppConstants.dailiesPathKey);
    _dailyTemplate = prefs.getString(_templateKey) ?? _getDefaultTemplate();
    _dailyFileNameTemplate =
        prefs.getString(AppConstants.dailyFileNameTemplateKey) ??
            AppConstants.defaultDailyFileNameTemplate;
    DailyFileNaming.useTemplate(_dailyFileNameTemplate);
    _widgetDarkTheme = prefs.getBool(AppConstants.widgetThemeKey) ??
        prefs.getBool(_legacyWidgetThemeKey) ??
        false;
    _widgetTransparency = prefs.getDouble(AppConstants.widgetTransparencyKey) ??
        prefs.getDouble(_legacyWidgetTransparencyKey) ??
        1.0;
    _widgetTextSize =
        prefs.getDouble(AppConstants.widgetTextSizeKey) ?? _widgetTextSize;
    _todoHeaderRegex = prefs.getString(_todoHeaderRegexKey) ??
        AppConstants.defaultTodoHeaderRegex;
    _eventHeaderRegex = prefs.getString(_eventHeaderRegexKey) ??
        AppConstants.defaultEventHeaderRegex;
    _logHeaderRegex = prefs.getString(_logHeaderRegexKey) ??
        AppConstants.defaultLogHeaderRegex;
    _notesHeaderRegex = prefs.getString(AppConstants.notesHeaderRegexKey) ??
        AppConstants.defaultNotesHeaderRegex;
    _notesOnlyInNotesChapter =
        prefs.getBool(AppConstants.notesOnlyInNotesChapterKey) ?? false;
    _editInTerminal =
        prefs.getBool(AppConstants.editInTerminalKey) ?? false;
    _terminalCommand = _commandStillTheirs(
        prefs.getString(AppConstants.terminalCommandKey));
    _terminalFontFamily =
        prefs.getString(AppConstants.terminalFontFamilyKey) ?? '';
    _terminalFontSize = prefs.getDouble(AppConstants.terminalFontSizeKey) ??
        AppConstants.defaultTerminalFontSize;

    unawaited(_runInitSideEffects(prefs));
    Log.i('🚀 ThemeProvider: Initialization completed');
  }

  Future<void> _runInitSideEffects(SharedPreferences prefs) async {
    await _mindThemeFile();

    // Migrate legacy (double-prefixed) keys to their canonical names.
    if (prefs.getBool(AppConstants.widgetThemeKey) == null &&
        prefs.getBool(_legacyWidgetThemeKey) != null) {
      await prefs.setBool(AppConstants.widgetThemeKey, _widgetDarkTheme);
    }
    if (prefs.getDouble(AppConstants.widgetTransparencyKey) == null &&
        prefs.getDouble(_legacyWidgetTransparencyKey) != null) {
      await prefs.setDouble(
          AppConstants.widgetTransparencyKey, _widgetTransparency);
    }

    try {
      if (_customStoragePath != null && _customStoragePath!.isNotEmpty) {
        await HomeWidget.saveWidgetData<String>(
          AppConstants.storagePathKey,
          _customStoragePath!,
        );
      }
      // The Android widget reads the SAF tree URI to fetch today's file.
      await HomeWidget.saveWidgetData<String>(
        AppConstants.storageTreeUriKey,
        _storageTreeUri ?? '',
      );
      await HomeWidget.saveWidgetData<String>(
        AppConstants.dailyFileNameTemplateKey,
        _dailyFileNameTemplate,
      );
    } catch (e, stackTrace) {
      Log.w('⚠️ ThemeProvider: Failed to sync widget storage config on load',
          error: e, stackTrace: stackTrace);
    }
  }

  String _getDefaultTemplate() {
    return FolderDefaults.dailyTemplate;
  }

  // --- the folder's own words ---------------------------------------------

  /// Listens to what the storage folder says about itself - its config
  /// folder's `conf.json` and daily template - and lets it answer for
  /// every setting it speaks of. Called while storage opens, before the
  /// days' folder settles; a folder with nothing to say leaves this
  /// device's own memory in charge, until a settings edit gives the
  /// folder its voice.
  Future<void> readFolderConfig(FileStore store) async {
    final dir = await FolderConfigService.findDir(store);
    _folderDir = dir;
    // A folder that keeps a config folder speaks even when its conf is
    // empty or broken: it then holds the folder to its defaults, for
    // every device alike, rather than letting each fall back to its own
    // past. Only a folder with no config folder at all stays silent.
    _folder = dir == null
        ? null
        : await FolderConfigService.read(store, dir) ?? FolderConfig.empty;
    _folderTemplate =
        dir == null ? null : await FolderConfigService.readTemplate(store, dir);
    // Naming reaches everywhere the moment it is heard: whatever names a
    // day from now on follows the folder.
    DailyFileNaming.useTemplate(dailyFileNameTemplate);
    notifyListeners();
    unawaited(_syncWidgetNaming());
  }

  Future<void> _syncWidgetNaming() async {
    try {
      // The Android widget builds today's file name itself.
      await HomeWidget.saveWidgetData<String>(
        AppConstants.dailyFileNameTemplateKey,
        dailyFileNameTemplate,
      );
    } catch (e, stackTrace) {
      Log.w('⚠️ ThemeProvider: Failed to sync the widget file naming',
          error: e, stackTrace: stackTrace);
    }
  }

  /// Tells the folder what it now means: [edit] over what it said - or,
  /// where it never spoke, over what this device remembers, so the first
  /// edit gives the folder its voice complete. A folder that cannot be
  /// written keeps the words on this device only, logged - which is the
  /// whole story for a setting with a copy in the device's own settings, and
  /// none at all for one without, so the answer says whether the folder was
  /// reached and lets the setting say what its own failure costs.
  Future<bool> _folderTell(
      FolderConfig Function(FolderConfig folder) edit) async {
    final store = StorageService().store;
    if (store == null) {
      // Nothing to write to, and no folder to keep a word for later.
      Log.w('⚠️ ThemeProvider: No storage folder to tell');
      return false;
    }
    // The first word creates the config folder, and it takes the plain
    // name: a setting behind a dotted one might never leave this phone.
    final dir = _folderDir ?? FolderConfig.dirName;
    final wasSilent = _folder == null;
    try {
      final words = edit(_folder ?? _prefsWording());
      await FolderConfigService.write(store, dir, words);
      _folderDir = dir;
      _folder = words;
      if (wasSilent &&
          _folderTemplate == null &&
          _dailyTemplate != FolderDefaults.dailyTemplate) {
        // The voice arrives complete: a device's template that differs
        // from the default travels with it, in prose of its own.
        await FolderConfigService.writeTemplate(store, dir, _dailyTemplate);
        _folderTemplate = _dailyTemplate;
      }
      return true;
    } catch (e) {
      Log.w(
          '⚠️ ThemeProvider: the folder could not be told; the setting '
          'stands on this device only',
          error: e);
      return false;
    }
  }

  /// What this device remembers, in the folder's words: the shape a
  /// silent folder takes when a first edit gives it voice. Only what
  /// differs from the defaults is said - the rest the silence already
  /// means.
  FolderConfig _prefsWording() => FolderConfig.empty.copyWith(
        dailiesFolder: _customDailiesPath,
        dailyFileNameTemplate: _saidIfChanged(
            _dailyFileNameTemplate, FolderDefaults.dailyFileNameTemplate),
        todoHeaderRegex:
            _saidIfChanged(_todoHeaderRegex, FolderDefaults.todoHeaderRegex),
        eventHeaderRegex:
            _saidIfChanged(_eventHeaderRegex, FolderDefaults.eventHeaderRegex),
        logHeaderRegex:
            _saidIfChanged(_logHeaderRegex, FolderDefaults.logHeaderRegex),
        notesHeaderRegex:
            _saidIfChanged(_notesHeaderRegex, FolderDefaults.notesHeaderRegex),
        notesOnlyInNotesChapter: _notesOnlyInNotesChapter ? true : null,
      );

  /// A word worth writing: a setting is said to the folder only where it
  /// differs from the default, which the folder's silence already means.
  static String? _saidIfChanged(String value, String default_) =>
      value == default_ ? null : value;

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = SharedPrefsService.instance;
    await prefs.setInt(_themeKey, mode.index);
    notifyListeners();
  }

  /// What the file's answer means as a theme: a match brings the trigger's theme
  /// and no match brings the other one. Nothing said is no theme at all, which is
  /// how a missing file stays out of deciding a dark window for someone whose
  /// trigger is light - the case where "anything else" would be the wrong rule.
  bool? _heard(bool? matched) => matched == null ? null : matched == _triggerDark;

  /// Keeps a desktop's own setting, or forgets it when the field was left empty:
  /// an empty string kept in the settings is a thing to clean up later, an absent
  /// one is a machine that never had it.
  Future<void> _keep(SharedPreferences prefs, String key, String value) async {
    if (value.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  }

  /// Says the rule again with the parts brought: the file to hear, the pattern
  /// its first line is matched against, and whether a match means dark. A part
  /// left out stays as it was, which is what lets a dialog that holds all three
  /// and a test that changes one thing speak through the same door.
  ///
  /// One write and one re-hearing rather than three of each: setting the file and
  /// the pattern one after the other leaves a frame between them in which the
  /// file is read under the pattern it is about to lose, and a theme decided by a
  /// rule that no longer exists is the exact confusion the rest of this file is
  /// written against.
  ///
  /// The path and the pattern are kept as typed. A field that rewrites `~/theme`
  /// into an absolute path the moment it is saved shows a person words they did
  /// not write and cannot recognise as their own, and an unsound pattern kept
  /// unsound is a pattern the field can still go on complaining about - the rule
  /// answers nothing until it compiles, which the settings row says rather than
  /// letting a theme go missing quietly.
  ///
  /// The choice made on the switch is kept through all of it, untouched: the rule
  /// only answers in that switch's place while it answers anything, and an empty
  /// file gives the switch back exactly as it was left.
  Future<void> setThemeFileRule({
    String? path,
    String? regex,
    bool? dark,
  }) async {
    final prefs = SharedPrefsService.instance;
    // Whether a beat has to be restarted. The dialog hands over all three parts
    // whatever a person touched, so this is asked of the words themselves rather
    // than of what the write carries: a Save that rewrote the same path beside the
    // same pattern moved nothing but what the answer means, and that costs no
    // reading of the disk.
    var moved = false;
    if (path != null) {
      final named = path.trim();
      moved = named != _themeModeFile;
      _themeModeFile = named;
      Log.d('🌗 ThemeProvider: Hearing the theme from: $_themeModeFile');
      await _keep(prefs, AppConstants.themeModeFileKey, _themeModeFile);
    }
    if (regex != null) {
      final written = regex.trim();
      moved = moved || written != _themeModeRegex;
      _themeModeRegex = written;
      Log.d('🌗 ThemeProvider: Matching the theme against: $_themeModeRegex');
      await _keep(prefs, AppConstants.themeModeRegexKey, _themeModeRegex);
    }
    if (dark != null) {
      Log.d('🌗 ThemeProvider: A match now means ${dark ? 'dark' : 'light'}');
      _triggerDark = dark;
      await prefs.setBool(AppConstants.themeModeTriggerKey, dark);
      // What the answer on hand means has moved, so what is on screen moves with
      // it, whatever else this write carried.
      _fileDark = _heard(ThemeFileService().matched);
    }
    if (!moved && ThemeFileService().matched != null) {
      // The trigger alone, and the file has answered under the rule that stands:
      // no beat is restarted and nothing read again, which is the whole point of
      // asking for the choice rather than making a person rewrite the file. Where
      // no answer is on hand the rule is asked again - it is a `stat`, and the
      // alternative is a switch put aside for a file nobody has been told about.
      notifyListeners();
      return;
    }
    // The file or the pattern moved, so the answer on hand belongs to a rule that
    // is gone: the switch is put aside at once and the beat told what to hear now.
    await _retell();
  }

  /// Tells the window what it is waiting for, then what the answer is: said
  /// before the read as well, so a row edited a moment ago shows the hole in its
  /// rule in the same frame rather than a moment later.
  Future<void> _retell() async {
    notifyListeners();
    await _mindThemeFile();
    notifyListeners();
  }

  /// Starts or stops the beat that hears the named file, and takes its answer
  /// through the trigger. The pattern goes with the path: the answer of a file is
  /// only ever as good as the rule it was read under.
  Future<void> _mindThemeFile() async {
    if (!ThemeFileService.available || _themeModeFile.isEmpty) {
      ThemeFileService().stop();
      _fileDark = null;
      return;
    }
    await ThemeFileService().keepHearing(
      words: _themeModeFile,
      pattern: _themeModeRegex,
      onMoved: (matched) {
        _fileDark = _heard(matched);
        notifyListeners();
      },
    );
    _fileDark = _heard(ThemeFileService().matched);
  }

  @override
  void dispose() {
    // The beat belongs to this provider's answer, and outliving it would be a
    // timer waking every second for a window that is gone.
    ThemeFileService().stop();
    super.dispose();
  }

  Future<void> setAppTheme(AppTheme theme) async {
    _appTheme = theme;
    final prefs = SharedPrefsService.instance;
    await prefs.setInt(_appThemeKey, theme.index);
    notifyListeners();

    await WidgetService.updateWidgetColors();
  }

  /// Configure a raw filesystem custom path (desktop). Clears any SAF tree.
  Future<void> setStoragePath(String? path) async {
    Log.d('💾 ThemeProvider: Setting storage path to: $path');
    _customStoragePath = path;
    _storageTreeUri = null;
    _storageTreeName = null;
    if (path == null) _customDailiesPath = null;
    final prefs = SharedPrefsService.instance;
    if (path != null) {
      await prefs.setString(_storagePathKey, path);
    } else {
      await prefs.remove(_storagePathKey);
      await prefs.remove(AppConstants.dailiesPathKey);
    }
    await prefs.remove(AppConstants.storageTreeUriKey);
    await prefs.remove(AppConstants.storageTreeNameKey);
    await _syncWidgetStorageConfig();
    notifyListeners();
  }

  /// Configure an Android SAF document tree as storage root. Clears any raw
  /// custom path.
  Future<void> setStorageTree(String? treeUri, String? displayName) async {
    Log.d('💾 ThemeProvider: Setting storage tree to: $treeUri ($displayName)');
    _storageTreeUri = treeUri;
    _storageTreeName = displayName;
    _customStoragePath = null;
    if (treeUri == null) _customDailiesPath = null;
    final prefs = SharedPrefsService.instance;
    if (treeUri != null) {
      await prefs.setString(AppConstants.storageTreeUriKey, treeUri);
      await prefs.setString(
          AppConstants.storageTreeNameKey, displayName ?? treeUri);
    } else {
      await prefs.remove(AppConstants.storageTreeUriKey);
      await prefs.remove(AppConstants.storageTreeNameKey);
      await prefs.remove(AppConstants.dailiesPathKey);
    }
    await prefs.remove(_storagePathKey);
    await _syncWidgetStorageConfig();
    notifyListeners();
  }

  /// Move the days' files to [path], a folder relative to the storage root
  /// (see [StorageService.normalizeDailiesSubPath]); null or empty puts them
  /// back into the default `dailies` folder. Returns the folder now in
  /// effect, null when the default took over. Throws [FormatException] for a
  /// path that is not a folder inside the storage root, changing nothing.
  Future<String?> setCustomDailiesPath(String? path) async {
    final normalized = StorageService.normalizeDailiesSubPath(path ?? '');
    Log.d('💾 ThemeProvider: Setting dailies folder to: $normalized');
    _customDailiesPath = normalized;
    final prefs = SharedPrefsService.instance;
    if (normalized != null) {
      await prefs.setString(AppConstants.dailiesPathKey, normalized);
    } else {
      await prefs.remove(AppConstants.dailiesPathKey);
    }
    await _folderTell((folder) => folder.copyWith(dailiesFolder: normalized));
    notifyListeners();
    return normalized;
  }

  /// Move the pile of lines with no day to [path], a file relative to the
  /// storage root (see [StorageService.normalizeBacklogFile]); null or empty
  /// puts it back beside the days' files. Throws [FormatException] for a path
  /// that is no file inside the storage root, changing nothing.
  ///
  /// Answers whether the folder was told, which is the whole of the setting's
  /// honesty. There is no copy of this word in the device's own settings -
  /// deliberately, see [backlogFile] - so a folder that could not be written
  /// has not been told at all: the pile is where it was, and the screen that
  /// asked says so rather than letting a word that went nowhere look like a
  /// pile that moved.
  Future<bool> setBacklogFile(String? path) async {
    final normalized = StorageService.normalizeBacklogFile(path ?? '');
    Log.d('💾 ThemeProvider: Setting the backlog file to: $normalized');
    await _folderTell((folder) => folder.copyWith(backlogFile: normalized));
    notifyListeners();
    // Whether the folder says it, rather than whether this call wrote it: a
    // folder that already said this word tells the truth whether or not it
    // could be written again just now.
    return _folder != null && _folder!.backlogFile == normalized;
  }

  Future<void> _syncWidgetStorageConfig() async {
    try {
      await HomeWidget.saveWidgetData<String>(
        AppConstants.storagePathKey,
        _customStoragePath ?? '',
      );
      await HomeWidget.saveWidgetData<String>(
        AppConstants.storageTreeUriKey,
        _storageTreeUri ?? '',
      );
    } catch (e, stackTrace) {
      Log.w('⚠️ ThemeProvider: Failed to sync widget storage config',
          error: e, stackTrace: stackTrace);
    }
  }

  Future<void> setDailyTemplate(String template) async {
    _dailyTemplate = template;
    final prefs = SharedPrefsService.instance;
    await prefs.setString(_templateKey, template);
    // The prose of a template stands in its own file, not in the JSON:
    // the folder keeps `templates/daily.md`, or none when the built-in
    // day is meant, and the JSON's saying of a template is taken back.
    final store = StorageService().store;
    if (store != null) {
      final dir = _folderDir ?? FolderConfig.dirName;
      final keepsOne = template != FolderDefaults.dailyTemplate;
      await FolderConfigService.writeTemplate(
          store, dir, keepsOne ? template : null);
      _folderDir = dir;
      _folderTemplate = keepsOne ? template : null;
      await _folderTell((folder) => folder.copyWith(clearDailyTemplate: true));
    }
    notifyListeners();
  }

  /// Name the days' files after [template] (see [DailyFileNaming]). The
  /// days that already have a file keep it; only the days written from now
  /// on take the new name.
  Future<void> setDailyFileNameTemplate(String template) async {
    final normalized = DailyFileNaming.normalize(template);
    _dailyFileNameTemplate = normalized;
    DailyFileNaming.useTemplate(normalized);
    await SharedPrefsService.instance
        .setString(AppConstants.dailyFileNameTemplateKey, normalized);
    await _folderTell((folder) => folder.copyWith(
        dailyFileNameTemplate:
            _saidIfChanged(normalized, FolderDefaults.dailyFileNameTemplate)));
    try {
      // The Android widget builds today's file name itself.
      await HomeWidget.saveWidgetData<String>(
        AppConstants.dailyFileNameTemplateKey,
        normalized,
      );
    } catch (e, stackTrace) {
      Log.w('⚠️ ThemeProvider: Failed to sync the widget file naming',
          error: e, stackTrace: stackTrace);
    }
    notifyListeners();
  }

  Future<void> setWidgetTheme(bool isDark) async {
    _widgetDarkTheme = isDark;
    final prefs = SharedPrefsService.instance;
    await prefs.setBool(AppConstants.widgetThemeKey, isDark);
    notifyListeners();

    // Update widget with new theme
    await _updateWidgetWithNewTheme(isDark);
  }

  Future<void> setWidgetTransparency(double transparency) async {
    _widgetTransparency = transparency.clamp(0.0, 1.0);
    final prefs = SharedPrefsService.instance;
    await prefs.setDouble(
        AppConstants.widgetTransparencyKey, _widgetTransparency);
    notifyListeners();

    // Update widget with new transparency
    await _updateWidgetWithNewTransparency(_widgetTransparency);
  }

  Future<void> setWidgetTextSize(double size) async {
    _widgetTextSize = size.clamp(10.0, 24.0);
    await SharedPrefsService.instance
        .setDouble(AppConstants.widgetTextSizeKey, _widgetTextSize);
    notifyListeners();
    await WidgetService.updateWidgetTextSize(_widgetTextSize);
  }

  Future<void> setTodoHeaderRegex(String regex) async {
    _todoHeaderRegex = regex;
    final prefs = SharedPrefsService.instance;
    await prefs.setString(_todoHeaderRegexKey, regex);
    await _folderTell((folder) => folder.copyWith(
        todoHeaderRegex:
            _saidIfChanged(regex, FolderDefaults.todoHeaderRegex)));
    notifyListeners();
  }

  Future<void> setEventHeaderRegex(String regex) async {
    _eventHeaderRegex = regex;
    final prefs = SharedPrefsService.instance;
    await prefs.setString(_eventHeaderRegexKey, regex);
    await _folderTell((folder) => folder.copyWith(
        eventHeaderRegex:
            _saidIfChanged(regex, FolderDefaults.eventHeaderRegex)));
    notifyListeners();
  }

  Future<void> setLogHeaderRegex(String regex) async {
    _logHeaderRegex = regex;
    final prefs = SharedPrefsService.instance;
    await prefs.setString(_logHeaderRegexKey, regex);
    await _folderTell((folder) => folder.copyWith(
        logHeaderRegex: _saidIfChanged(regex, FolderDefaults.logHeaderRegex)));
    notifyListeners();
  }

  Future<void> setNotesHeaderRegex(String regex) async {
    _notesHeaderRegex = regex;
    final prefs = SharedPrefsService.instance;
    await prefs.setString(AppConstants.notesHeaderRegexKey, regex);
    await _folderTell((folder) => folder.copyWith(
        notesHeaderRegex:
            _saidIfChanged(regex, FolderDefaults.notesHeaderRegex)));
    notifyListeners();
  }

  /// Keeps the lines that say nothing about themselves in the chapter of the
  /// notes, and reads them as prose everywhere else.
  Future<void> setNotesOnlyInNotesChapter(bool value) async {
    _notesOnlyInNotesChapter = value;
    await SharedPrefsService.instance
        .setBool(AppConstants.notesOnlyInNotesChapterKey, value);
    await _folderTell((folder) => folder.copyWith(
        notesOnlyInNotesChapter:
            value == FolderDefaults.notesOnlyInNotesChapter ? null : value));
    notifyListeners();
  }

  Future<void> setEditInTerminal(bool value) async {
    _editInTerminal = value;
    await SharedPrefsService.instance
        .setBool(AppConstants.editInTerminalKey, value);
    notifyListeners();
  }

  /// Names the program a file is opened with. An empty command is kept as the
  /// default rather than remembered as a way of opening nothing: a person who
  /// clears the field is clearing a mistake, not asking for a broken app.
  Future<void> setTerminalCommand(String value) async {
    final command = value.trim();
    _terminalCommand =
        command.isEmpty ? AppConstants.defaultTerminalCommand : command;
    await SharedPrefsService.instance
        .setString(AppConstants.terminalCommandKey, _terminalCommand);
    notifyListeners();
  }

  Future<void> setTerminalFontFamily(String value) async {
    _terminalFontFamily = value.trim();
    await SharedPrefsService.instance
        .setString(AppConstants.terminalFontFamilyKey, _terminalFontFamily);
    notifyListeners();
  }

  /// The size of the terminal's letters. The editor is told at the moment it
  /// opens, so a change reaches the next one rather than disturbing a file
  /// half-edited at another size.
  Future<void> setTerminalFontSize(double value) async {
    _terminalFontSize = value;
    await SharedPrefsService.instance
        .setDouble(AppConstants.terminalFontSizeKey, value);
    notifyListeners();
  }

  String getDisplayStoragePath() {
    if (_storageTreeUri != null) {
      return _storageTreeName ?? _storageTreeUri!;
    }
    if (_customStoragePath != null) {
      return _customStoragePath!;
    }
    return 'Default (App Documents/Org)';
  }

  /// Kept for API compatibility - initialization is now synchronous.
  Future<void> waitForInitialization() async {}

  ThemeData get lightTheme {
    return AppThemes.getTheme(_appTheme).lightTheme;
  }

  ThemeData get darkTheme {
    return AppThemes.getTheme(_appTheme).darkTheme;
  }

  /// Update widget with new theme
  Future<void> _updateWidgetWithNewTheme(bool isDarkTheme) async {
    try {
      // We need to get the daily file content, but we don't have access to FileProvider here
      // So we'll just update the widget with the theme preference
      // The widget will use the existing content with the new theme
      await WidgetService.updateWidgetTheme(isDarkTheme);
    } catch (e) {
      Log.e('❌ ThemeProvider: Error updating widget with new theme', error: e);
    }
  }

  /// Update widget with new transparency
  Future<void> _updateWidgetWithNewTransparency(double transparency) async {
    try {
      // Update widget with new transparency
      await WidgetService.updateWidgetTransparency(transparency);
    } catch (e) {
      Log.e('❌ ThemeProvider: Error updating widget with new transparency',
          error: e);
    }
  }
}
