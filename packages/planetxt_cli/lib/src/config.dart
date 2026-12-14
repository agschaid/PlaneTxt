import 'dart:convert';
import 'dart:io';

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
  /// The Org folder that holds the `dailies/`, unset until configured.
  final String? root;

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

  const CliConfig({
    this.root,
    this.dailyFileNameTemplate = 'YYYYMMDD',
    this.todoHeaderRegex = r'^#{1,2}\s+.*(Todos?|Tasks?)',
    this.eventHeaderRegex = r'^#{1,2}\s+.*Events?',
    this.logHeaderRegex = r'^#{1,2}\s+.*(Journal|Logs?)',
    this.notesHeaderRegex = r'^#{1,2}\s+.*Notes?',
    this.notesOnlyInNotesChapter = false,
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

  /// The config at [path], or at [defaultPath]; a file that is absent
  /// simply leaves every choice at the app's default.
  factory CliConfig.load(String? path) {
    final file = File(path ?? defaultPath());
    if (!file.existsSync()) return defaults;
    final Object? decoded;
    try {
      decoded = jsonDecode(file.readAsStringSync());
    } on FormatException catch (e) {
      throw CliFailure('the config ${file.path} is no JSON: ${e.message}');
    }
    if (decoded is! Map) {
      throw CliFailure('the config ${file.path} holds no object');
    }
    final json = decoded.cast<String, Object?>();
    for (final key in json.keys) {
      if (!_known.contains(key)) {
        throw CliFailure('the config ${file.path} holds no key "$key"');
      }
    }
    String? text(String key) {
      final value = json[key];
      if (value != null && value is! String) {
        throw CliFailure('the "$key" in ${file.path} is no text');
      }
      return value as String?;
    }

    final root = text('root');
    final onlyInChapter = json['notesOnlyInNotesChapter'];
    if (onlyInChapter != null && onlyInChapter is! bool) {
      throw CliFailure(
          '"notesOnlyInNotesChapter" in ${file.path} is no true or false');
    }
    return CliConfig(
      root: root,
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
    );
  }

  static const _known = {
    'root',
    'dailyFileNameTemplate',
    'todoHeaderRegex',
    'eventHeaderRegex',
    'logHeaderRegex',
    'notesHeaderRegex',
    'notesOnlyInNotesChapter',
  };

  /// This config with the given pieces replaced.
  CliConfig copyWith({String? root}) => CliConfig(
        root: root ?? this.root,
        dailyFileNameTemplate: dailyFileNameTemplate,
        todoHeaderRegex: todoHeaderRegex,
        eventHeaderRegex: eventHeaderRegex,
        logHeaderRegex: logHeaderRegex,
        notesHeaderRegex: notesHeaderRegex,
        notesOnlyInNotesChapter: notesOnlyInNotesChapter,
      );
}
