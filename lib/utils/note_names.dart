import 'package:planetxt_core/planetxt_core.dart';

/// Turn what the user typed into a note file name: letters (accented ones
/// included, "Réunion" stays "Réunion"), digits, `-` and `_`, with the spaces
/// crossed as the folder asks for them - an underscore where it says nothing,
/// a space where it asks to be read as written. Path separators and other
/// symbols are dropped.
///
/// The crossing is the folder's [NoteNaming], not this function's: a name is
/// written one way only, and which way travels in `conf.json` beside the
/// patterns that say which text files to read. It is asked here and nowhere
/// else, because a note's own name is the one thing being named.
String sanitizeNoteName(String value, NoteNaming naming) =>
    naming.fileBaseOf(_keepingWhatANameMayCarry(value));

/// What no name may carry is taken out and nothing else: a separator would move
/// the file to another folder, and the rest are the symbols a name is safer
/// without. What a space becomes is the caller's, which is why one is left
/// standing here as a space.
String _keepingWhatANameMayCarry(String value) => value
    .trim()
    .replaceAll(RegExp(r'[/\\]'), ' ')
    .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}\s_-]', unicode: true), '')
    .trim();

/// Turn a typed folder (`Work/Projects`) into a relative folder path, each
/// segment cleaned like a name - and crossed like one, since a folder named here
/// is a folder being created and so is itself the thing being named. Empty and
/// `..` segments are dropped.
///
/// This is the leaf node of the change, which is the whole rule: what the app is
/// naming is what the folder's words are asked about, and nothing above it. A
/// note renamed inside `My Projects` moves one file and leaves the folder's own
/// name exactly as it stands - see [NoteNaming], and `renameNoteFile`, which
/// takes the folder off the note it was handed rather than spelling it again.
String sanitizeNoteFolder(String value, NoteNaming naming) => value
    .trim()
    .replaceAll('\\', '/')
    .split('/')
    .map((part) => sanitizeNoteName(part, naming))
    .where((part) => part.isNotEmpty && part != '.' && part != '..')
    .join('/');

/// Where a line typed in the notes' prompt says a note stands.
///
/// The prompt is the search field with a second job: what is typed is a path as
/// well as a search, `ideas/2026/winter` being the note *winter* in
/// `ideas/2026`, grown along it if the folder is not there - one gesture, as
/// `:e` has always done it. Enter opens the note if one is already called that
/// and writes it if none is; [promptPath] answers only *where*.
class PromptPath {
  const PromptPath({required this.folder, required this.name});

  /// The folders the `/`s name, cleaned as [sanitizeNoteFolder] cleans a typed
  /// folder - and crossed like one, the folder being created by this very act.
  /// Empty for a note at the top of the pile.
  final String folder;

  /// The note's name, spelled as the folder's words spell a file's stem. Never
  /// empty: a leaf that cleans to nothing leaves no path at all, which is what
  /// [promptPath] answers in that case.
  final String name;

  /// Whether a folder was typed, which decides what an exact match means: a
  /// path with a folder in it names that place, while a bare name is the note
  /// wherever it happens to stand.
  bool get namesFolder => folder.isNotEmpty;

  /// The note as the notes folder keeps it, `.md` and all.
  String get relativePath => folder.isEmpty ? '$name.md' : '$folder/$name.md';
}

/// Where a line typed in the notes' prompt would put its note, or `null` when
/// it names nothing: empty, a folder with no leaf after it, a leaf of nothing
/// but symbols the cleaning takes out.
///
/// The `/`s are segments and the last of them is the note's name; the leaf's
/// trailing `.md` is the extension being named rather than letters of the name,
/// because [sanitizeNoteName] drops dots and *todo.md* would be the note
/// *todomd*. A leaf carrying somebody else's extension - `map.txt`, `dump.json`
/// - is `null` as well: the app writes Markdown notes, and *map.txt* made into
/// one would be the note *maptxt.md*, a file whose name promises the other. Such
/// a file is still reached the way it always was, by the row the search shows;
/// it is only not written by this prompt.
///
/// Everything a leaf does survive goes through the same gate the add dialog goes
/// through, so a prompt and a dialog typing the same words file the same note.
PromptPath? promptPath(String text, NoteNaming naming) {
  final segments = text.trim().split(RegExp(r'[/\\]'));
  final leaf = segments.isEmpty ? '' : segments.last;
  final stem = withoutMarkdownExtension(leaf);
  if (stem.isEmpty || _foreignExtension.hasMatch(stem)) return null;
  final name = sanitizeNoteName(stem, naming);
  if (name.isEmpty) return null;
  return PromptPath(
    folder: sanitizeNoteFolder(
        segments.take(segments.length - 1).join('/'), naming),
    name: name,
  );
}

/// A leaf's tail that reads as an extension: a dot and up to six letters or
/// digits, `map.txt` and `v1.2` included - the last of which is a version people
/// do name notes after, and would rather have the prompt say nothing than get a
/// note called *v12*.
final _foreignExtension = RegExp(r'\.[A-Za-z0-9]{1,6}$');

/// The `.md` a note gets from the app anyway is not a letter of its name: typed
/// `todo.md`, the note asked for is *todo*, and the crossing is the name's gate
/// to be asked about, not the extension's. Any other dot is left standing for
/// that cleaning to deal with as it always has: `v1.2` is one name, and the app
/// writes Markdown notes.
String withoutMarkdownExtension(String value) => value.length > 3 &&
        value.toLowerCase().endsWith('.md')
    ? value.substring(0, value.length - 3)
    : value;

/// Turn what the user typed into the name of a file the app does not own: a
/// text file the notes folder was asked to list, which some other program
/// wrote and reads back. [sanitizeNoteName] is free to shape a note of the
/// app's own - this one keeps what was typed, extension included, since a
/// name rewritten is a file the other program cannot find. Only what no file
/// may carry, or what would move the file out of the list it came from, is
/// taken out.
String sanitizeFileName(String value) {
  // Separators would send the file to another folder, which a rename asked
  // for by name is not; the rest are the characters no filesystem, or no sync
  // tool crossing one, promises to keep.
  var name = value.trim().replaceAll(RegExp(r'[/\\:*?"<>|\u0000-\u001F]'), '');
  // A leading dot hides the file from the notes list, and a name of dots only
  // is a step out of the folder rather than a name. Dots and spaces at the
  // end are what Windows and several sync tools quietly drop, which would
  // leave the app holding a name the folder does not have.
  name = name.replaceFirst(RegExp(r'^\.+'), '');
  name = name.replaceAll(RegExp(r'[ .]+$'), '');
  return name.trim();
}
