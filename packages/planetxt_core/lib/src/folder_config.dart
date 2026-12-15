import 'dart:convert';

import 'daily_template.dart';

/// What a storage folder says about itself, in `.planetxt.json` at its root.
///
/// The settings that describe the files - where the days live, how they
/// are named, which chapters they hold - travel with the files rather
/// than sitting in one device's preferences: every reader of the folder,
/// the app on each phone or a shell script, must agree about what a day
/// *is*, or they disagree about the content of the very same files.
///
/// The file holds the same keys as the cli's own config, so one JSON
/// dialect names everything; [FolderConfig.defaults] is what each setting
/// means when the file says nothing of it. The daily template is the one
/// prose-shaped setting, and it stands aside in `.templates/daily.md` -
/// Markdown that a Markdown editor can open, not a string of escaped
/// newlines. A [dailyTemplate] written in the JSON itself is read too,
/// for the hand that prefers one file, but the template file wins.
///
/// Everything is optional, and the file should hold only what differs
/// from the defaults: what is absent simply means "as ever". Unknown keys
/// are kept over a rewrite, so an older reader never erases what a newer
/// one added.
class FolderConfig {
  /// The file itself, at the root of the storage folder.
  static const fileName = '.planetxt.json';

  /// Where the daily template lives, beside the config.
  static const templateFileName = '.templates/daily.md';

  /// What the file says about the version of itself; readers from here on
  /// read whatever keys they know and ignore the rest.
  static const version = 1;

  /// The folder holding the day files, relative to the storage root.
  final String? dailiesFolder;

  /// The template naming the day files, as the app's setting keeps it.
  final String? dailyFileNameTemplate;

  /// The pattern naming the todos chapter.
  final String? todoHeaderRegex;

  /// The pattern naming the events chapter.
  final String? eventHeaderRegex;

  /// The pattern naming the logs chapter.
  final String? logHeaderRegex;

  /// The pattern naming the notes chapter.
  final String? notesHeaderRegex;

  /// Whether lines that say nothing about themselves are notes only in
  /// the notes chapter.
  final bool? notesOnlyInNotesChapter;

  /// The daily template written into the JSON itself; the template file
  /// at [templateFileName] takes it.
  final String? dailyTemplate;

  /// Keys from the file that this version does not know, kept for the
  /// reader that does.
  final Map<String, Object?> extras;

  const FolderConfig({
    this.dailiesFolder,
    this.dailyFileNameTemplate,
    this.todoHeaderRegex,
    this.eventHeaderRegex,
    this.logHeaderRegex,
    this.notesHeaderRegex,
    this.notesOnlyInNotesChapter,
    this.dailyTemplate,
    this.extras = const {},
  });

  /// Nothing said about anything: the folder is content to be read as
  /// ever it was.
  static const FolderConfig empty = FolderConfig();

  /// Reads what [source] says, or `null` when it is no object at all.
  /// A key of the wrong type, like an unknown one, is kept rather than
  /// trusted: it says nothing to this reader and nothing more. A file
  /// that is not JSON at all says nothing either - the reader is asked to
  /// answer `null` so the app can fall back and log, rather than fail a
  /// start over one bad line.
  static FolderConfig? tryParse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final json = decoded.cast<String, Object?>();

    String? text(String key) => json[key] is String ? json[key] as String : null;
    final onlyInChapter = json['notesOnlyInNotesChapter'];

    const known = {
      'version',
      'dailiesFolder',
      'dailyFileNameTemplate',
      'todoHeaderRegex',
      'eventHeaderRegex',
      'logHeaderRegex',
      'notesHeaderRegex',
      'notesOnlyInNotesChapter',
      'dailyTemplate',
    };
    return FolderConfig(
      dailiesFolder: text('dailiesFolder'),
      dailyFileNameTemplate: text('dailyFileNameTemplate'),
      todoHeaderRegex: text('todoHeaderRegex'),
      eventHeaderRegex: text('eventHeaderRegex'),
      logHeaderRegex: text('logHeaderRegex'),
      notesHeaderRegex: text('notesHeaderRegex'),
      notesOnlyInNotesChapter:
          onlyInChapter is bool ? onlyInChapter : null,
      dailyTemplate: text('dailyTemplate'),
      extras: {
        for (final entry in json.entries)
          if (!known.contains(entry.key)) entry.key: entry.value,
      },
    );
  }

  /// This config with the named settings replaced - each one said anew,
  /// or, through `null`, unsaid: the file stays sparse, and what no word
  /// touches stands as it was, unknown keys included.
  /// [clearDailyTemplate] takes back the template written into the JSON
  /// itself, which a template file then no longer competes with.
  FolderConfig copyWith({
    Object? dailiesFolder = _keep,
    Object? dailyFileNameTemplate = _keep,
    Object? todoHeaderRegex = _keep,
    Object? eventHeaderRegex = _keep,
    Object? logHeaderRegex = _keep,
    Object? notesHeaderRegex = _keep,
    Object? notesOnlyInNotesChapter = _keep,
    Object? dailyTemplate = _keep,
    bool clearDailyTemplate = false,
  }) {
    Object? kept(Object? said, Object? was) =>
        identical(said, _keep) ? was : said;
    return FolderConfig(
      dailiesFolder: kept(dailiesFolder, this.dailiesFolder) as String?,
      dailyFileNameTemplate:
          kept(dailyFileNameTemplate, this.dailyFileNameTemplate) as String?,
      todoHeaderRegex: kept(todoHeaderRegex, this.todoHeaderRegex) as String?,
      eventHeaderRegex:
          kept(eventHeaderRegex, this.eventHeaderRegex) as String?,
      logHeaderRegex: kept(logHeaderRegex, this.logHeaderRegex) as String?,
      notesHeaderRegex:
          kept(notesHeaderRegex, this.notesHeaderRegex) as String?,
      notesOnlyInNotesChapter: kept(notesOnlyInNotesChapter,
          this.notesOnlyInNotesChapter) as bool?,
      dailyTemplate: clearDailyTemplate
          ? null
          : kept(dailyTemplate, this.dailyTemplate) as String?,
      extras: extras,
    );
  }

  /// What [copyWith] passes for "said nothing about this one".
  static const Object _keep = Object();

  /// The file's words: the settings that were said, and nothing that was
  /// merely not contradicted - so the file holds only what the folder
  /// actually asks differently from [FolderConfig.defaults].
  Map<String, Object?> toJson() => {
        'version': version,
        if (dailiesFolder != null) 'dailiesFolder': dailiesFolder,
        if (dailyFileNameTemplate != null)
          'dailyFileNameTemplate': dailyFileNameTemplate,
        if (todoHeaderRegex != null) 'todoHeaderRegex': todoHeaderRegex,
        if (eventHeaderRegex != null) 'eventHeaderRegex': eventHeaderRegex,
        if (logHeaderRegex != null) 'logHeaderRegex': logHeaderRegex,
        if (notesHeaderRegex != null) 'notesHeaderRegex': notesHeaderRegex,
        if (notesOnlyInNotesChapter != null)
          'notesOnlyInNotesChapter': notesOnlyInNotesChapter,
        if (dailyTemplate != null) 'dailyTemplate': dailyTemplate,
        ...Map.fromEntries(extras.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key))),
      };

  /// [toJson] as the file holds it: indented for the human who reads it
  /// in a diff, one newline at its end like any text file.
  String toJsonString() =>
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n';
}

/// What each setting of a [FolderConfig] means when nothing says
/// otherwise: the app's own defaults, which the cli repeats.
class FolderDefaults {
  static const dailiesFolder = 'dailies';
  static const dailyFileNameTemplate = 'YYYYMMDD';
  static const todoHeaderRegex = r'^#{1,2}\s+.*(Todos?|Tasks?)';
  static const eventHeaderRegex = r'^#{1,2}\s+.*Events?';
  static const logHeaderRegex = r'^#{1,2}\s+.*(Journal|Logs?)';
  static const notesHeaderRegex = r'^#{1,2}\s+.*Notes?';
  static const notesOnlyInNotesChapter = false;
  static const dailyTemplate = planetxtDailyTemplate;
}
