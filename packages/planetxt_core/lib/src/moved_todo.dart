/// What a day keeps where a todo it sent to another day used to stand.
///
/// The todo's own line, set apart behind the mark a day uses for that, with
/// the day it went to written in front of it:
///
///     >> moved to 18.12.2026 - [ ] Call the plumber
///
/// The mark takes the todo out of the day's sight and out of the questions
/// the day is asked about its todos - it is another day's todo now. The date
/// is what the line exists to say, and is said where the todo was, which is
/// where its absence is noticed. A mark in front of words rather than of an
/// item is a quotation, which the day shows: this line is written to be
/// seen, being nothing else.
///
/// The day is written `dd.MM.yyyy` whatever language reads the file, and the
/// words themselves are English whatever language the app speaks: they are
/// part of the day, like a header or a checkbox, and a day is read back
/// years later by the app, the command line and whoever diffs it. A format
/// written into someone's files is a format kept.
class MovedTodo {
  const MovedTodo._();

  /// A note as a day wrote it: the indentation the todo stood at, the day it
  /// went to, and the todo's line as it stood.
  static final RegExp _note =
      RegExp(r'^(\s*)>> moved to (\d{2})\.(\d{2})\.(\d{4})\s+(.*)$');

  /// The note a day writes for [todoLine], which it sent to [date]
  /// (`yyyyMMdd`). The line is kept as it was written, so a day taking the
  /// note back gives up nothing it did not get.
  static String write(String todoLine, String date) {
    final at = todoLine.length - todoLine.trimLeft().length;
    return '${todoLine.substring(0, at)}'
        '>> moved to ${_dotted(date)} ${todoLine.substring(at)}';
  }

  /// The day [line] says its todo went to, as `yyyyMMdd`, or null for a line
  /// that is no such note.
  static String? dateOf(String line) {
    final note = _note.firstMatch(line);
    if (note == null) return null;
    return '${note[4]}${note[3]}${note[2]}';
  }

  /// The todo's own line, as [write] left it behind the note, at the
  /// indentation it stood at - or null for a line that is no such note.
  static String? todoOf(String line) {
    final note = _note.firstMatch(line);
    if (note == null) return null;
    return '${note[1]}${note[5]}';
  }

  /// `20261218` as the day writes it: `18.12.2026`. A date the day cannot
  /// name is left as it came, which no reader will mistake for a note.
  static String _dotted(String yyyyMMdd) => yyyyMMdd.length != 8
      ? yyyyMMdd
      : '${yyyyMMdd.substring(6, 8)}'
          '.${yyyyMMdd.substring(4, 6)}'
          '.${yyyyMMdd.substring(0, 4)}';
}
