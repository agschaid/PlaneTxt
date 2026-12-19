import 'package:planetxt_core/planetxt_core.dart';

/// Turn what the user typed into a note file name: letters (accented ones
/// included, "Réunion" stays "Réunion"), digits, `-` and `_`, with the spaces
/// crossed as the folder asks for them - an underscore where it says nothing,
/// a space where it asks to be read as written. Path separators and other
/// symbols are dropped.
///
/// The crossing is the folder's [NoteNaming], not this function's: a name is
/// written one way only, and which way travels in `conf.json` beside the
/// patterns that say which text files to read.
String sanitizeNoteName(String value, NoteNaming naming) => naming
    .fileBaseOf(value
        .trim()
        .replaceAll(RegExp(r'[/\\]'), ' ')
        .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}\s_-]', unicode: true), '')
        .trim());

/// Turn a typed folder (`Work/Projects`) into a relative folder path, each
/// segment cleaned like a note name - and crossed like one too, since a folder
/// named by the app has always spelt its spaces the same way its notes are
/// spelt. Empty and `..` segments are dropped.
String sanitizeNoteFolder(String value, NoteNaming naming) => value
    .trim()
    .replaceAll('\\', '/')
    .split('/')
    .map((part) => sanitizeNoteName(part, naming))
    .where((part) => part.isNotEmpty && part != '.' && part != '..')
    .join('/');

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
