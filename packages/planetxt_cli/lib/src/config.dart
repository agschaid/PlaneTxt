import 'dart:io';

import 'package:planetxt_core/planetxt_core.dart';

/// The exit code that says the folder's own words do not add up: the
/// command wrote nothing, because the chapter it was named with has no
/// place the folder can be trusted about. `planetxt-cli config check` says
/// which chapter, and why. See [CliFailure] for the other codes.
const int exitCodeUntrustedShape = 3;

/// A thing the shell can act on: why the cli stopped, and the exit code
/// that says so. Code 2 is "the cli could not even try"; 1 is reserved
/// for the day a command asked for not being there; [exitCodeUntrustedShape]
/// says the folder's own words contradict themselves, so what it would
/// write cannot be trusted to land where it means.
class CliFailure implements Exception {
  final String message;
  final int exitCode;

  CliFailure(this.message, {this.exitCode = 2});

  @override
  String toString() => message;
}

/// How the days are kept, as resolved for one run of a command.
///
/// What a folder of files *is* - where the days live, how they are
/// named, which chapters they hold - the folder itself says, in its
/// config folder ([FolderConfig]): the files outvote any one machine's
/// memory, because readers that disagree about those disagree about the
/// content of the very same files. What one machine works on - which
/// root folder holds the files - is no business of the files and has
/// three shell-natural channels: the `--root` flag, the `PLANETXT_ROOT`
/// environment, and the root the desktop app was told to keep its days
/// in, whichever speaks first.
class CliConfig {
  /// The Org folder that holds the days, unset until configured.
  final String? root;

  /// The folder the days live in, relative to [root]; the app keeps it
  /// under the name `dailies` unless its folder says otherwise.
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

  /// The text a missing day is written from, as the folder's own
  /// template keeps it.
  final String dailyTemplate;

  /// The pile's file, as the folder's `backlog.file` names it, relative to
  /// the root; null means the default beside the day files.
  final String? backlogFile;

  /// How the notes' files spell a space in a name, both ways, as the folder's
  /// `notes.spaceInNameSubstitution` says. The cli names no file of the notes
  /// folder yet, but it reads the same folder: a command that comes after must
  /// not have to guess whether `Winter Plans.md` and `winter_plans.md` are two
  /// notes or one folder's two words for one.
  final NoteNaming noteNaming;

  const CliConfig({
    this.root,
    this.dailiesFolder = FolderDefaults.dailiesFolder,
    this.dailyFileNameTemplate = FolderDefaults.dailyFileNameTemplate,
    this.todoHeaderRegex = FolderDefaults.todoHeaderRegex,
    this.eventHeaderRegex = FolderDefaults.eventHeaderRegex,
    this.logHeaderRegex = FolderDefaults.logHeaderRegex,
    this.notesHeaderRegex = FolderDefaults.notesHeaderRegex,
    this.notesOnlyInNotesChapter = FolderDefaults.notesOnlyInNotesChapter,
    this.dailyTemplate = FolderDefaults.dailyTemplate,
    this.backlogFile,
    this.noteNaming = FolderDefaults.spaceInNameSubstitution,
  });

  /// The defaults a machine that names nothing stands on.
  static const defaults = CliConfig();

  /// The pile's file, relative to the root: the folder's word when it has
  /// one, the dailies folder's own `backlog.md` otherwise.
  ///
  /// A word naming a place outside the root is the folder lying about its own
  /// files. The app falls back to the default and logs such a word; the cli
  /// stops and says so, because a command that silently writes the default
  /// file while the folder meant another has split the pile in two, and no one
  /// is standing in front of it to see which half it filled.
  String get backlogPath {
    try {
      return Backlog.pathFor(dailiesFolder: dailiesFolder, said: backlogFile);
    } on FormatException catch (e) {
      throw CliFailure('the backlog file "$backlogFile" names no file inside '
          'the root: ${e.message}');
    }
  }

  /// The shape a day is meant to have as these words say it: the template
  /// a missing day is written from, and the pattern naming each of its
  /// chapters. What [dayShape] says is trusted, a writer may write; what
  /// it warns about it leaves to the folder's owner to put right.
  DayShape get dayShape => DayShape(template: dailyTemplate, patterns: {
        DayChapter.events: eventHeaderRegex,
        DayChapter.todos: todoHeaderRegex,
        DayChapter.logs: logHeaderRegex,
        DayChapter.notes: notesHeaderRegex,
      });

  /// That every chapter of a day stands where the folder's words say it
  /// does: [DayShape.repair] over the day, headers only, and only for the
  /// chapters the template can be trusted about.
  DayRepair grow(String content) => dayShape.repair(content);

  /// Where the environment may name the root: the one channel a cron
  /// line has when no desktop app ever ran on the machine. Tests say
  /// with it what this machine's environment holds.
  static String? Function() environmentRoot =
      () => Platform.environment['PLANETXT_ROOT'];

  /// The root to work in: [flag], the environment, and the root the
  /// desktop app stored - the first that says a folder wins.
  static String? resolveRoot(
      {String? flag, Map<String, Object?> appValues = const {}}) {
    final stored = appValues['root'];
    if (stored != null && stored is! String) {
      throw CliFailure('the app setting "storage_path" is no text');
    }
    final root = stored as String?;
    for (final candidate in [flag, environmentRoot(), root]) {
      if (candidate != null && candidate.trim().isNotEmpty) {
        return candidate.trim();
      }
    }
    return null;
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
        backlogFile: backlogFile,
        noteNaming: noteNaming,
      );

  /// This config with the storage folder's own words over it: what its
  /// config folder says - `conf.json` and the template file beside it -
  /// takes every setting that is spoken for. Without a root there is no
  /// folder to hear, and without a voice the config stands as it was. A
  /// file that is there yet says what the cli cannot read is named as
  /// such: the cli would rather stop than read a folder under words it
  /// only half understood.
  CliConfig withFolderWords() {
    final base = root;
    if (base == null || base.isEmpty) return this;
    final dir = _findConfigDir(base);
    if (dir == null) return this;

    var folder = FolderConfig.empty;
    final confPath = '$dir/${FolderConfig.fileName}';
    final confFile = File('$base/$confPath');
    if (confFile.existsSync()) {
      final source = _readStrict(confFile);
      final read = FolderConfig.tryParse(source);
      if (read == null) {
        throw CliFailure(
            'the folder config ${confFile.path} is no JSON object');
      }
      _checkKinds(read.json, confFile.path);
      folder = read;
    }
    // The prose stands alone by convention: a `templates/daily.md` is
    // heard whether or not the conf ever mentioned a template. A text
    // file ends in a newline, which a template is not.
    final templateFile = File('$base/$dir/${FolderConfig.templatePath}');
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
              where: 'the "folder" in ${confFile.path}') ??
          dailiesFolder,
      dailyFileNameTemplate:
          folder.dailyFileNameTemplate ?? dailyFileNameTemplate,
      todoHeaderRegex: folder.todoHeaderRegex ?? todoHeaderRegex,
      eventHeaderRegex: folder.eventHeaderRegex ?? eventHeaderRegex,
      logHeaderRegex: folder.logHeaderRegex ?? logHeaderRegex,
      notesHeaderRegex: folder.notesHeaderRegex ?? notesHeaderRegex,
      notesOnlyInNotesChapter:
          folder.notesOnlyInNotesChapter ?? notesOnlyInNotesChapter,
      dailyTemplate: template ?? folder.dailyTemplate ?? dailyTemplate,
      backlogFile: folder.backlogFile ?? backlogFile,
      noteNaming:
          folder.spaceInNameSubstitution ?? noteNaming,
    );
  }

  /// The config folder the root keeps, dotted name tried first; null
  /// when neither holds either of its files.
  static String? _findConfigDir(String base) {
    for (final name in const [FolderConfig.dotDirName, FolderConfig.dirName]) {
      bool kept(String relPath) {
        try {
          return File('$base/$name/$relPath').existsSync();
        } on FileSystemException {
          return false;
        }
      }

      if (kept(FolderConfig.fileName) || kept(FolderConfig.templatePath)) {
        return name;
      }
    }
    return null;
  }

  /// That every key the cli knows holds a value of the kind it speaks
  /// of: the core reading lets a key of the wrong kind pass for
  /// silence, the cli would rather stop than work off a default a
  /// number was meant to overrule.
  static void _checkKinds(Map<String, Object?> json, String where) {
    final dailies = _section(json, 'dailies', where);
    if (dailies != null) {
      for (final key in const ['folder', 'fileNameTemplate', 'template']) {
        final value = dailies[key];
        if (value != null && value is! String) {
          throw CliFailure('the "$key" in $where is no text');
        }
      }
      final headers = _section(dailies, 'headers', where);
      if (headers != null) {
        for (final entry in headers.entries) {
          if (entry.value is! String) {
            throw CliFailure(
                'the header "${entry.key}" in $where is no text');
          }
        }
      }
      final only = dailies['notesOnlyInNotesChapter'];
      if (only != null && only is! bool) {
        throw CliFailure(
            'the "notesOnlyInNotesChapter" in $where is no true or false');
      }
    }
    final backlog = _section(json, 'backlog', where);
    if (backlog != null) {
      final file = backlog['file'];
      if (file != null && file is! String) {
        throw CliFailure('the "file" in $where is no text');
      }
    }
    final notes = _section(json, 'notes', where);
    if (notes != null) {
      final items = notes['includeReadOnly'];
      if (items != null) {
        if (items is! List) {
          throw CliFailure('the "includeReadOnly" in $where is no list');
        }
        if (items.any((item) => item is! String)) {
          throw CliFailure('the "includeReadOnly" in $where holds an '
              'item that is no text');
        }
      }
      final crossing = _section(notes, 'spaceInNameSubstitution', where);
      if (crossing != null) {
        final reading = crossing['reading'];
        if (reading != null) {
          if (reading is! List) {
            throw CliFailure('the "reading" in $where is no list of what '
                'stands for a space');
          }
          if (reading.any((one) => one is! String)) {
            throw CliFailure('the "reading" in $where holds an '
                'item that is no text');
          }
        }
        final writing = crossing['writing'];
        if (writing != null && writing is! String) {
          throw CliFailure('the "writing" in $where is no text');
        }
      }
    }
  }

  static Map<String, Object?>? _section(
      Map<String, Object?> json, String name, String where) {
    final section = json[name];
    if (section == null) return null;
    if (section is! Map) {
      throw CliFailure('the "$name" in $where is no object');
    }
    return section.cast<String, Object?>();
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
}
