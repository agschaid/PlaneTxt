import 'dart:convert';

import 'daily_template.dart';
import 'note_naming.dart';

/// What a storage folder says about itself, in `conf.json` within a
/// config folder at its root.
///
/// The settings that describe the files - where the days live, how they
/// are named, which chapters they hold, which loose text may be read -
/// travel with the files rather than sitting in one device's
/// preferences: every reader of the folder, the app on each phone or a
/// shell script, must agree about what a day *is*, or they disagree
/// about the content of the very same files.
///
/// The config lives in a folder of its own, named `.planetxt` or
/// `planetxt`. Readers try the dotted name first and the plain one
/// after; the app creates the plain one, because a setting that no
/// sync tool carries and no file manager shows is no setting worth
/// having - Android is known to hide the dotted kind. Within the folder
/// the words are `conf.json` and, for the daily template, prose at
/// `templates/daily.md`: Markdown that a Markdown editor can open, not
/// a string of escaped newlines. The prose is heard whether or not the
/// JSON mentions it; a [dailyTemplate] written in the JSON is heard
/// too, for the hand that prefers one file, but the template file wins.
///
/// Everything is optional and nested by whose files it describes -
/// `dailies` and `notes` - so that one file can outlive any one
/// reader's knowing:
///
/// ```json
/// {
///   "version": 1,
///   "dailies": {
///     "folder": "notes/Dailies",
///     "headers": {"todos": "^#\\s+Done"}
///   },
///   "backlog": {"file": "Inbox.md"},
///   "notes": {
///     "includeReadOnly": ["mindmaps/", "*.txt"],
///     "spaceInNameSubstitution": {"reading": ["_"], "writing": "_"}
///   }
/// }
/// ```
///
/// What is absent simply means "as ever" - [FolderDefaults] is what
/// each setting means when the file says nothing of it. The file should
/// hold only what differs from those defaults, and the reading keeps
/// every key this version does not know - wherever it sits in the
/// nesting - so an older reader never erases what a newer one added.
class FolderConfig {
  /// The config folder's dotted name, which readers try first.
  static const dotDirName = '.planetxt';

  /// The config folder's plain name: what readers try after, and what
  /// a writer creates when there is no config folder yet.
  static const dirName = 'planetxt';

  /// The words themselves, within the config folder.
  static const fileName = 'conf.json';

  /// The daily template's place, within the config folder.
  static const templatePath = 'templates/daily.md';

  /// What the file says about the version of itself; readers from here
  /// on read whatever keys they know and ignore the rest.
  static const version = 1;

  /// The JSON words, held as written - known keys read through typed
  /// getters, unknown ones kept for the reader that knows them.
  final Map<String, Object?> json;

  const FolderConfig([this.json = const {}]);

  /// Nothing said about anything: the folder is content to be read as
  /// ever it was.
  static const FolderConfig empty = FolderConfig();

  /// Reads what [source] says, or `null` when it is no object at all.
  /// A file that is not JSON at all says nothing either - the reader is
  /// asked to answer `null` so the app can fall back and log, rather
  /// than fail a start over one bad line. A key of the wrong type,
  /// like an unknown one, is kept rather than trusted: it says nothing
  /// to this reader and nothing more.
  static FolderConfig? tryParse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    return FolderConfig(_plain(decoded));
  }

  // --- the dailies' words ------------------------------------------------

  /// The folder holding the day files, relative to the storage root.
  String? get dailiesFolder => _text(['dailies', 'folder']);

  /// The template naming the day files, as the app's setting keeps it.
  String? get dailyFileNameTemplate => _text(['dailies', 'fileNameTemplate']);

  /// The pattern naming the todos chapter.
  String? get todoHeaderRegex => _header('todos');

  /// The pattern naming the events chapter.
  String? get eventHeaderRegex => _header('events');

  /// The pattern naming the logs chapter.
  String? get logHeaderRegex => _header('logs');

  /// The pattern naming the notes chapter.
  String? get notesHeaderRegex => _header('notes');

  /// Whether lines that say nothing about themselves are notes only in
  /// the notes chapter.
  bool? get notesOnlyInNotesChapter =>
      _at(['dailies', 'notesOnlyInNotesChapter']) is bool
          ? _at(['dailies', 'notesOnlyInNotesChapter']) as bool
          : null;

  /// The daily template written into the JSON itself; the file at
  /// [templatePath] takes it.
  String? get dailyTemplate => _text(['dailies', 'template']);

  // --- the backlog's words -----------------------------------------------

  /// The file holding what has no day yet, relative to the storage root:
  /// `notes/backlog.md`, say, or `Inbox.md` at the root. Absent means the
  /// default, which is the dailies folder's own `backlog.md` - the folder
  /// the app watches, so a line an outside program pipes in is seen on the
  /// monitor's beat rather than whenever some other read happens to pass.
  /// A path elsewhere is honoured and costs that beat, which is worth
  /// saying where the setting is offered rather than left to be found.
  String? get backlogFile => _text(['backlog', 'file']);

  // --- the notes' words --------------------------------------------------

  /// The patterns naming the plain text files the notes folder may be
  /// read for, each item behaving as a line of a gitignore file: the
  /// last pattern that speaks of a file answers, `!` takes one back.
  /// Absent, or no list of text, says nothing is asked for.
  List<String>? get includeReadOnly {
    final value = _at(['notes', 'includeReadOnly']);
    if (value is! List) return null;
    if (value.any((item) => item is! String)) return null;
    return List.unmodifiable(value.cast<String>());
  }

  /// How the notes' files spell a space in a name, both ways, or `null`
  /// when the folder says nothing of it - which means
  /// [FolderDefaults.spaceInNameSubstitution], the crossing the app has
  /// always done. What the object says when it is there, and what each
  /// half of it means when it is not, is [NoteNaming]'s to say.
  NoteNaming? get spaceInNameSubstitution =>
      NoteNaming.fromConfig(_at(['notes', 'spaceInNameSubstitution']));

  // --- reading and saying ------------------------------------------------

  /// This config with the named settings replaced - each one said anew,
  /// or, through `null`, unsaid: the file stays sparse, and what no
  /// word touches stands as it was, keys this reader does not know
  /// included. [clearDailyTemplate] takes back the template written
  /// into the JSON itself, which a template file then no longer
  /// competes with.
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
    Object? backlogFile = _keep,
    Object? includeReadOnly = _keep,
    Object? spaceInNameSubstitution = _keep,
  }) {
    final said = _plain(json);
    void tell(List<String> path, Object? value) {
      if (identical(value, _keep)) return;
      _place(said, path, value);
    }

    tell(['dailies', 'folder'], dailiesFolder);
    tell(['dailies', 'fileNameTemplate'], dailyFileNameTemplate);
    tell(['dailies', 'headers', 'todos'], todoHeaderRegex);
    tell(['dailies', 'headers', 'events'], eventHeaderRegex);
    tell(['dailies', 'headers', 'logs'], logHeaderRegex);
    tell(['dailies', 'headers', 'notes'], notesHeaderRegex);
    tell(['dailies', 'notesOnlyInNotesChapter'], notesOnlyInNotesChapter);
    tell(['backlog', 'file'], backlogFile);
    if (clearDailyTemplate) {
      _place(said, ['dailies', 'template'], null);
    } else {
      tell(['dailies', 'template'], dailyTemplate);
    }
    tell(['notes', 'includeReadOnly'], includeReadOnly);
    tell(['notes', 'spaceInNameSubstitution'],
        spaceInNameSubstitution is NoteNaming
            ? spaceInNameSubstitution.toJson()
            : spaceInNameSubstitution);
    _prune(said);
    return FolderConfig(said);
  }

  /// What [copyWith] passes for "said nothing about this one".
  static const Object _keep = Object();

  /// The file's words, version at the front: only what the folder
  /// actually asks differently from [FolderDefaults] stands in it,
  /// beside whatever keys newer readers asked to be kept.
  Map<String, Object?> toJson() {
    final said = _plain(json)..remove('version');
    return {'version': version, ...said};
  }

  /// [toJson] as the file holds it: indented for the human who reads it
  /// in a diff, one newline at its end like any text file.
  String toJsonString() =>
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n';

  Object? _at(List<String> path) {
    Object? node = json;
    for (final key in path) {
      if (node is! Map) return null;
      node = node[key];
    }
    return node;
  }

  String? _text(List<String> path) =>
      _at(path) is String ? _at(path) as String : null;

  String? _header(String name) => _text(['dailies', 'headers', name]);
}

/// Says [value] at [path] within [node], making the sections the path
/// needs; a null [value] unsays it, emptying sections that end up with
/// nothing left to say.
void _place(Map<String, Object?> node, List<String> path, Object? value) {
  for (final key in path.take(path.length - 1)) {
    final next = node[key];
    if (next == null) {
      final made = <String, Object?>{};
      node[key] = made;
      node = made;
    } else if (next is Map) {
      // Take the section over as a plain one, contents and all: what
      // this reader does not know stays for those that do.
      final plain =
          next.map<String, Object?>((k, v) => MapEntry(k.toString(), v));
      node[key] = plain;
      node = plain;
    } else {
      return; // a word in the way: this reader leaves the place be
    }
  }
  final last = path.last;
  if (value == null) {
    node.remove(last);
  } else {
    node[last] = value;
  }
}

/// Takes back the sections left with nothing to say: an absent section
/// already means "as ever", and saying it empty only muddies the diff.
void _prune(Map<String, Object?> node) {
  node.removeWhere(
      (key, value) => value is Map<String, Object?> && value.isEmpty);
  for (final value in node.values) {
    if (value is Map<String, Object?>) _prune(value);
  }
}

/// A decoded JSON tree as plain Dart maps, so the whole file can be
/// kept, rewritten and compared without surprises.
Map<String, Object?> _plain(Map source) => {
      for (final entry in source.entries)
        entry.key.toString(): _plainWord(entry.value),
    };

Object? _plainWord(Object? value) => value is Map
    ? _plain(value)
    : value is List
        ? value.map(_plainWord).toList()
        : value;

/// What each setting of a [FolderConfig] means when nothing says
/// otherwise: the app's own defaults, which the cli repeats.
class FolderDefaults {
  static const dailiesFolder = 'dailies';
  static const dailyFileNameTemplate = 'YYYYMMDD';
  static const todoHeaderRegex = r'^#\s+.*(Todos?|Tasks?)';
  static const eventHeaderRegex = r'^#\s+.*Events?';
  static const logHeaderRegex = r'^#\s+.*(Journal|Logs?)';
  static const notesHeaderRegex = r'^#\s+.*Notes?';
  static const notesOnlyInNotesChapter = false;
  static const dailyTemplate = planetxtDailyTemplate;

  /// How a note's name and its file's stem cross over each other where the
  /// folder says nothing: [NoteNaming], whose own defaults are this app's
  /// habit - `_` and `-` read as spaces, spaces written as `_`.
  static const spaceInNameSubstitution = NoteNaming();
}
