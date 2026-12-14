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

/// How the days are kept: the handful of Settings the app also honours,
/// read from a small JSON file beside the app's own.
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
}
