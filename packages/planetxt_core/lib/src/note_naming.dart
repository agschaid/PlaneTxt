/// How the notes' files spell a space in a name, in both directions.
///
/// A note's name and its file's stem are two things, and the app has always
/// known it: the person writes *winter plans* and the folder holds
/// `winter_plans.md`, and the name read back from `project-plan.md` is
/// *project plan*. The crossing was hard-coded into both ends of that trip,
/// which suited the folder that likes underscores and no other: a person whose
/// files read the way their notes do - written by a shell, or by a program that
/// knows nothing of the app's habit - had their names mangled on the way back.
///
/// So the rule travels with the folder, in `conf.json`, beside
/// `notes.includeReadOnly`:
///
/// ```json
/// "notes": {
///   "spaceInNameSubstitution": { "reading": ["_"], "writing": "_" }
/// }
/// ```
///
/// Both halves say their own thing, and the object says what the folder wants
/// overall:
///
///  * absent, or not an object: [NoteNaming], which is what the app has done
///    since the beginning - a file's `_` and `-` read as spaces, a name's
///    spaces written as `_`;
///  * `reading` - the sequences that stand for a space when a file's stem is
///    read as a name, usually one character each. Absent, empty, `null` or no
///    list of text *within the object*: nothing is crossed, so the stem is the
///    name;
///  * `writing` - what a space in a name becomes when the app names a file.
///    Absent, `null` or empty: the space stands, and a run of them settles to
///    one.
///
/// A note is its file: [fileBaseOf] is asked only when the app names one, and
/// [nameOf] only when it shows or finds one. That asymmetry is the point of
/// keeping the two halves apart, and it is what keeps a file from being renamed
/// by being looked at. It also means the two directions need not be inverses:
/// `{"writing": "_"}` with nothing to read names `winter plans` as
/// `winter_plans.md` and shows it as `winter_plans`, which is a folder's right
/// - and is why *two* names can land on one file, an answer the app gives as it
/// always has: a note named that already exists.
///
/// What is crossed is the leaf node of the change: the file being named, or a
/// folder being created, and nothing above it. A note renamed inside
/// `My_Projects` is one file moving; its folder keeps the name it has, because
/// rewriting a folder is every note on it moved, which is a larger act than the
/// one asked for.
class NoteNaming {
  const NoteNaming({
    this.readsAsSpace = defaultReadsAsSpace,
    this.writesSpace = defaultWritesSpace,
  });

  /// What a folder that says nothing asks for: today's crossing, kept exactly,
  /// dashes included - `project-plan.md` has shown as *project plan* since
  /// there were notes, and a default that quietly stopped prettifying them
  /// would be this setting changing a folder on the day it was added.
  static const List<String> defaultReadsAsSpace = ['_', '-'];

  /// The one space a name is written with when nothing is said: an underscore,
  /// which is what the folders written by the app hold.
  static const String defaultWritesSpace = '_';

  /// Nothing crossed either way: a file's stem is the note's name and a note's
  /// name is a file's stem, spaces and all. What a folder asking to be read as
  /// written asks for.
  static const NoteNaming asWritten =
      NoteNaming(readsAsSpace: [], writesSpace: null);

  /// What becomes a space when a file's stem is read as a name, each entry in
  /// the order it is replaced. An empty entry is skipped: crossing *nothing*
  /// with a space would put one between every pair of letters.
  final List<String> readsAsSpace;

  /// What a space in a name is written as, or `null` for the space to stand.
  final String? writesSpace;

  /// What the folder's words say, or `null` when they say nothing of this and
  /// [NoteNaming] answers - see the class comment for what each shape means.
  static NoteNaming? fromConfig(Object? value) {
    if (value is! Map) return null;
    final reading = value['reading'];
    return NoteNaming(
      readsAsSpace: reading is List && reading.every((one) => one is String)
          ? List.unmodifiable(
              reading.cast<String>().where((one) => one.isNotEmpty))
          : const [],
      writesSpace:
          value['writing'] is String && (value['writing'] as String).isNotEmpty
              ? value['writing'] as String
              : null,
    );
  }

  /// The file's stem as the note's name: every sequence the folder reads as a
  /// space, crossed to one - `winter_plans` and `project-plan` to *winter
  /// plans* and *project plan* under what the app has always done.
  ///
  /// A run of them becomes a run of spaces rather than one: `notes__2` is not
  /// the same stem as `notes_2`, and a name that hides the difference is a name
  /// that cannot be typed back.
  String nameOf(String fileStem) {
    var name = fileStem;
    for (final sequence in readsAsSpace) {
      if (sequence.isEmpty) continue;
      name = name.replaceAll(sequence, ' ');
    }
    return name;
  }

  /// The note's name as a file's stem: a run of whitespace settles to one
  /// space, which is then written as the folder asks for it - `winter  plans`
  /// to `winter_plans`, or to `winter plans` where nothing is asked.
  String fileBaseOf(String name) {
    final spaced = name.replaceAll(RegExp(r'\s+'), ' ');
    return writesSpace == null ? spaced : spaced.replaceAll(' ', writesSpace!);
  }

  /// Said anew, in the folder's own words, for whoever writes `conf.json`.
  Map<String, Object?> toJson() => {
        'reading': readsAsSpace,
        'writing': writesSpace,
      };
}
