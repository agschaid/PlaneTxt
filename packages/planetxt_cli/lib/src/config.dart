import 'dart:convert';
import 'dart:io';

import 'package:planetxt_core/planetxt_core.dart';

/// A thing the shell can act on: why the cli stopped, and the exit code
/// that says so. Code 2 is "the cli could not even try"; 1 is reserved
/// for the day a command asked for not being there.
class CliFailure implements Exception {
  final String message;
  final int exitCode;

  CliFailure(this.message, {this.exitCode = 2});

  @override
  String toString() => message;
}

/// How the days are kept: the handful of Settings the app also honours.
///
/// What a folder of files *is* - where the days live, how they are
/// named, which chapters they hold - the folder itself says in its
/// `.planetxt.json` (a [FolderConfig]); what one machine works on - the
/// root folder, where the app keeps its days - is no business of the
/// files and stays in the cli's own config file, under the flags. The
/// layers, from first word to last: the defaults, under them the
/// settings the desktop app stored (only the root), under them the
/// config file, under all of them the words of the folder itself.
class CliConfig {
  /// The Org folder that holds the days, unset until configured.
  final String? root;

  /// The folder the days live in, relative to [root]; the app keeps it
  /// under the name `dailies` unless its Settings say otherwise.
  final String dailiesFolder;

  /// The template naming the days' files, as the app's setting keeps it.
  final String dailyFileNameTemplate;

  /// The pattern naming the todos chapter.
  final String todoHeaderRegex;

  /// The pattern naming the events chapter.
  final String eventHeaderRegex;

  /// The pattern naming the logs chapter.
  final String logHeaderRegex;

  /// The pattern naming the notes chapter.
  final String notesHeaderRegex;

  /// Whether unmarked lines are notes only inside the notes chapter.
  final bool notesOnlyInNotesChapter;

  /// The text a missing day is written from, as the app's own setting
  /// keeps it.
  final String dailyTemplate;

  const CliConfig({
    this.root,
    this.dailiesFolder = 'dailies',
    this.dailyFileNameTemplate = 'YYYYMMDD',
    this.todoHeaderRegex = r'^#{1,2}\s+.*(Todos?|Tasks?)',
    this.eventHeaderRegex = r'^#{1,2}\s+.*Events?',
    this.logHeaderRegex = r'^#{1,2}\s+.*(Journal|Logs?)',
    this.notesHeaderRegex = r'^#{1,2}\s+.*Notes?',
    this.notesOnlyInNotesChapter = false,
    this.dailyTemplate = planetxtDailyTemplate,
  });

  /// The app's own defaults, as its constants name them.
  static const defaults = CliConfig();

  /// The config file, where the desktop app keeps its settings.
  static String defaultPath() {
    final env = Platform.environment;
    final configHome = env['XDG_CONFIG_HOME'];
    final base = (configHome == null || configHome.isEmpty)
        ? '${env['HOME'] ?? ''}/.config'
        : configHome;
    return '$base/fr.rvier.planetxt/planetxt-cli.json';
  }

  /// The settings to work with: the defaults, under them what the desktop
  /// app stored itself ([appValues], the words of
  /// [AppPrefs.asCliSettings]), under that the config file at [path], or
  /// at [defaultPath]. A file that is absent simply leaves every choice
  /// to the layers below it.
  factory CliConfig.load(String? path,
      {Map<String, Object?> appValues = const {}}) {
    final file = File(path ?? defaultPath());
    final json = Map<String, Object?>.of(appValues);
    if (file.existsSync()) {
      final Object? decoded;
      try {
        decoded = jsonDecode(file.readAsStringSync());
      } on FormatException catch (e) {
        throw CliFailure(
            'the config ${file.path} is no JSON: ${e.message}');
      }
      if (decoded is! Map) {
        throw CliFailure('the config ${file.path} holds no object');
      }
      final fromFile = decoded.cast<String, Object?>();
      for (final key in fromFile.keys) {
        if (!_known.contains(key)) {
          throw CliFailure(
              'the config ${file.path} holds no key "$key"');
        }
      }
      json.addAll(fromFile);
    }
    String? text(String key) {
      final value = json[key];
      if (value != null && value is! String) {
        throw CliFailure('the "$key" in ${file.path} is no text');
      }
      return value as String?;
    }

    final root = text('root');
    final dailiesFolder = normaliseFolder(text('dailiesFolder'),
            where: 'the "dailiesFolder" in ${file.path}') ??
        defaults.dailiesFolder;
    final onlyInChapter = json['notesOnlyInNotesChapter'];
    if (onlyInChapter != null && onlyInChapter is! bool) {
      throw CliFailure(
          '"notesOnlyInNotesChapter" in ${file.path} is no true or false');
    }
    return CliConfig(
      root: root,
      dailiesFolder: dailiesFolder,
      dailyFileNameTemplate:
          text('dailyFileNameTemplate') ?? defaults.dailyFileNameTemplate,
      todoHeaderRegex:
          text('todoHeaderRegex') ?? defaults.todoHeaderRegex,
      eventHeaderRegex:
          text('eventHeaderRegex') ?? defaults.eventHeaderRegex,
      logHeaderRegex: text('logHeaderRegex') ?? defaults.logHeaderRegex,
      notesHeaderRegex:
          text('notesHeaderRegex') ?? defaults.notesHeaderRegex,
      notesOnlyInNotesChapter: onlyInChapter as bool? ??
          defaults.notesOnlyInNotesChapter,
      dailyTemplate: text('dailyTemplate') ?? defaults.dailyTemplate,
    );
  }

  static const _known = {
    'root',
    'dailiesFolder',
    'dailyFileNameTemplate',
    'todoHeaderRegex',
    'eventHeaderRegex',
    'logHeaderRegex',
    'notesHeaderRegex',
    'notesOnlyInNotesChapter',
    'dailyTemplate',
  };

  /// A dailies folder typed or configured, turned into a root-relative
  /// posix path: null when [raw] is absent or empty, a [CliFailure]
  /// naming [where] it came from when it is absolute or leaves the root.
  static String? normaliseFolder(String? raw, {required String where}) {
    if (raw == null) return null;
    final slashed = raw.trim().replaceAll(r'\', '/');
    if (slashed.isEmpty) return null;
    final segments = slashed
        .split('/')
        .where((s) => s.isNotEmpty && s != '.')
        .toList();
    final outside = slashed.startsWith('/') ||
        RegExp(r'^[A-Za-z]:').hasMatch(slashed) ||
        segments.isEmpty ||
        segments.contains('..');
    if (outside) {
      throw CliFailure(
          '$where must name a folder inside the root, not "$raw"');
    }
    return segments.join('/');
  }

  /// This config with the given pieces replaced.
  CliConfig copyWith({String? root, String? dailiesFolder}) => CliConfig(
        root: root ?? this.root,
        dailiesFolder: dailiesFolder ?? this.dailiesFolder,
        dailyFileNameTemplate: dailyFileNameTemplate,
        todoHeaderRegex: todoHeaderRegex,
        eventHeaderRegex: eventHeaderRegex,
        logHeaderRegex: logHeaderRegex,
        notesHeaderRegex: notesHeaderRegex,
        notesOnlyInNotesChapter: notesOnlyInNotesChapter,
        dailyTemplate: dailyTemplate,
      );

  /// This config with the storage folder's own words over it: what the
  /// root's `.planetxt.json` says, and the template file beside it, take
  /// every setting they speak of - the files outvote any one machine's
  /// memory. Without a root there is no folder to hear, and without a
  /// voice the config stands as it was. A file that is there yet no JSON
  /// is named as such: the cli would rather stop than read a folder
  /// under words it only half understood.
  CliConfig withFolderWords() {
    final base = root;
    if (base == null || base.isEmpty) return this;

    var folder = FolderConfig.empty;
    final configFile = File('$base/${FolderConfig.fileName}');
    if (configFile.existsSync()) {
      final source = _readStrict(configFile);
      final read = FolderConfig.tryParse(source);
      if (read == null) {
        throw CliFailure(
            'the folder config ${configFile.path} is no JSON object');
      }
      _checkKinds(source, configFile.path);
      folder = read;
    }
    // The prose stands alone by convention: a `.templates/daily.md` is
    // heard whether or not the JSON ever mentioned a template. A text
    // file ends in a newline, which a template is not.
    final templateFile = File('$base/${FolderConfig.templateFileName}');
    String? template;
    if (templateFile.existsSync()) {
      template = _readStrict(templateFile);
      if (template.endsWith('\n')) {
        template = template.substring(0, template.length - 1);
      }
    }

    return CliConfig(
      root: root,
      dailiesFolder: CliConfig.normaliseFolder(folder.dailiesFolder,
              where: 'the "dailiesFolder" in ${configFile.path}') ??
          dailiesFolder,
      dailyFileNameTemplate:
          folder.dailyFileNameTemplate ?? dailyFileNameTemplate,
      todoHeaderRegex: folder.todoHeaderRegex ?? todoHeaderRegex,
      eventHeaderRegex: folder.eventHeaderRegex ?? eventHeaderRegex,
      logHeaderRegex: folder.logHeaderRegex ?? logHeaderRegex,
      notesHeaderRegex: folder.notesHeaderRegex ?? notesHeaderRegex,
      notesOnlyInNotesChapter:
          folder.notesOnlyInNotesChapter ?? notesOnlyInNotesChapter,
      dailyTemplate:
          template ?? folder.dailyTemplate ?? dailyTemplate,
    );
  }

  /// The file's text, or a [CliFailure] naming it: silence is a missing
  /// file, not an unreadable one.
  static String _readStrict(File file) {
    try {
      return file.readAsStringSync();
    } on FileSystemException catch (e) {
      throw CliFailure('cannot read ${file.path}: ${e.message}');
    }
  }

  /// That a key the cli knows holds a value the cli can read: the core
  /// reading lets a key of the wrong kind pass for silence, the cli
  /// would rather stop than work off a default a number was meant to
  /// overrule. Only the keys' kinds are weighed, [source] having just
  /// parsed as an object.
  static void _checkKinds(String source, String path) {
    final raw = (jsonDecode(source) as Map).cast<String, Object?>();
    for (final key in _known) {
      final value = raw[key];
      if (value == null || key == 'version') continue;
      if (key == 'notesOnlyInNotesChapter') {
        if (value is! bool) {
          throw CliFailure('the "$key" in $path is no true or false');
        }
      } else if (value is! String) {
        throw CliFailure('the "$key" in $path is no text');
      }
    }
  }
}
