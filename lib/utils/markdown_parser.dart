import 'package:planetxt/models/calendar_event.dart';
import 'package:planetxt/utils/logger.dart';

/// Single source of truth for the regular expressions used to recognise
/// task and event lines in daily markdown. Keeping these as `static final`
/// avoids re-compiling the patterns on every parse and also keeps the
/// recognition rules consistent across the parser, the content helpers,
/// and the notification service.
class MarkdownParser {
  /// Matches the shape of a todo line (with or without text after `]`).
  /// Used for "is this line part of the tasks section" detection.
  static final RegExp todoLine =
      RegExp(r'^\s*[-*+]\s*\[\s*[xX\s]\s*\]');

  /// Matches a todo line that has text. Group 1 is the checkbox content
  /// (`x`, `X` or whitespace), group 2 is the task text.
  static final RegExp _todoLineWithText =
      RegExp(r'^\s*[-*+]\s*\[\s*([xX\s])\s*\]\s+(.+)$');

  /// Matches an event line: bullet followed by `@HH:MM` (24h).
  /// Group 1 is hours (1-2 digits), group 2 is minutes (2 digits).
  static final RegExp eventLine =
      RegExp(r'^\s*[-*+]\s*@(\d{1,2}):(\d{2})\b\s*(.*)$');

  /// Matches any header (level 1-6).
  static final RegExp headerLine = RegExp(r'^\s*#{1,6}\s+');

  /// Matches a non-task bullet line (used by parseNotes).
  static final RegExp _bulletLine = RegExp(r'^\s*[-*+]\s+');

  static final RegExp _lineBreak = RegExp(r'\r?\n');

  /// Split [content] into lines, accepting CRLF as well as LF: files edited
  /// on Windows keep a trailing `\r` on every line otherwise, and none of
  /// the `...$` patterns above would match.
  static List<String> splitLines(String content) => content.split(_lineBreak);

  /// True if [line] is a markdown todo (checked or unchecked).
  static bool isTodoLine(String line) => todoLine.hasMatch(line);

  /// True if [line] is an event line — a bullet followed by `@HH:MM`.
  static bool isEventLine(String line) => eventLine.hasMatch(line);

  /// Parse tasks from markdown content.
  static List<TaskItem> parseTasks(String content) {
    final tasks = <TaskItem>[];
    final lines = splitLines(content);
    for (var i = 0; i < lines.length; i++) {
      final m = _todoLineWithText.firstMatch(lines[i]);
      if (m == null) continue;
      tasks.add(TaskItem(
        text: m.group(2)!.trim(),
        isCompleted: m.group(1)!.toLowerCase() == 'x',
        line: i,
      ));
    }
    return tasks;
  }

  /// Parse "free text" notes from markdown — everything that isn't a task,
  /// an event or its description, a header, or (with [logHeaderRegex]) a
  /// line of the logs section. Bullet markers are stripped.
  static List<String> parseNotes(String content, {String? logHeaderRegex}) =>
      parseFreeText(content, logHeaderRegex: logHeaderRegex).notes;

  /// Split the free text of [content] between the logs section - the one
  /// under the first header matching [logHeaderRegex], up to the next
  /// header - and the notes, i.e. everything else. Bullet markers are
  /// stripped.
  static ({List<String> notes, List<String> logs}) parseFreeText(
    String content, {
    String? logHeaderRegex,
  }) {
    final notes = <String>[];
    final logs = <String>[];
    final logHeader = _headerRegex(logHeaderRegex);
    final lines = splitLines(content);
    final seen = _read(lines);
    var inLogs = false;
    var logsSeen = false;
    for (var i = 0; i < lines.length; i++) {
      if (seen.kinds[i] == _LineKind.header) {
        // Only the first matching section holds the logs, as for inserts.
        inLogs = !logsSeen && logHeader != null && logHeader.hasMatch(lines[i]);
        logsSeen |= inLogs;
        continue;
      }
      // A line of a description is the event's, not a note of its own, and a
      // task line is a task even inside a description.
      if (seen.kinds[i] != _LineKind.text || seen.inBlock[i]) continue;
      final trimmed = lines[i].trim();
      final clean = _bulletLine.hasMatch(trimmed)
          ? trimmed.replaceFirst(_bulletLine, '').trim()
          : trimmed;
      if (clean.isEmpty) continue;
      (inLogs ? logs : notes).add(clean);
    }
    return (notes: notes, logs: logs);
  }

  /// Parse events from markdown content. Only lines shaped like
  /// `- @HH:MM <title>` (with bullet) are considered events; a stray
  /// `@9:00` mention inside a note or description is ignored.
  static List<CalendarEvent> parseEvents(String date, String content) {
    final events = <CalendarEvent>[];
    final lines = splitLines(content);

    int year, month, day;
    try {
      year = int.parse(date.substring(0, 4));
      month = int.parse(date.substring(4, 6));
      day = int.parse(date.substring(6, 8));
    } catch (e) {
      Log.e('MarkdownParser: invalid date "$date"', error: e);
      return events;
    }

    final seen = _read(lines);
    for (var i = 0; i < lines.length; i++) {
      if (seen.kinds[i] != _LineKind.event) continue;
      final m = eventLine.firstMatch(lines[i])!;

      try {
        final hour = int.parse(m.group(1)!);
        final minute = int.parse(m.group(2)!);
        final title = m.group(3)!.trim();
        // Every line is trimmed, so an empty one is exactly ``: a block may
        // hold empty lines between its paragraphs, never around them.
        final description = [
          for (var j = i + 1; j < seen.blockEnd[i]; j++) //
            lines[j].trim(),
        ].join('\n').trim();
        events.add(CalendarEvent(
          title: title,
          time: DateTime(year, month, day, hour, minute),
          description: description,
          date: date,
        ));
      } catch (e) {
        Log.e('MarkdownParser: error parsing event on line ${i + 1}', error: e);
      }
    }
    return events;
  }

  /// Index just past the description of the event at [eventIndex] in
  /// [lines]: where a line written after that event must go. An event that
  /// sits inside another one's description goes along with the block around
  /// it, so an insert never lands between a block's paragraphs.
  static int eventBlockEnd(List<String> lines, int eventIndex) {
    final seen = _read(lines);
    for (var i = 0; i <= eventIndex; i++) {
      if (seen.blockEnd[i] > eventIndex) return seen.blockEnd[i];
    }
    return eventIndex + 1;
  }

  /// Lines after an event, indented no deeper than it, that still count as
  /// its description. Deeper lines always do, however many: the ICS import
  /// writes them.
  static const int _maxLooseDescriptionLines = 4;

  /// How far [line] is indented, counted in characters: a tab counts as one.
  /// A line deeper than another line belongs to it, whatever it looks like.
  static int indentOf(String line) => line.length - line.trimLeft().length;

  /// Whether the description block [lines] had up to [from] goes on at [from]:
  /// its first line that is not empty has to be indented deeper than the item
  /// the block belongs to and not be a header, which starts a new chapter
  /// wherever it sits. A task or an event found in the block is the block's
  /// own text and a task or event besides.
  ///
  /// The unindented lines the loose rule accepts are lazy continuation lines,
  /// and markdown knows no lazy *paragraph*: an empty line followed by a line
  /// that does not reach into the item ends the block. Only real indentation
  /// bridges an empty line.
  static bool _resumesBlock(List<String> lines, int from, int itemIndent) {
    for (var i = from; i < lines.length; i++) {
      if (lines[i].trim().isEmpty) continue;
      return indentOf(lines[i]) > itemIndent &&
          !headerLine.hasMatch(lines[i].trim());
    }
    return false;
  }

  /// What [lines] say: what each line [kinds] is, where the description of
  /// each event line [blockEnd]s — the line just past its last one, -1 for a
  /// line that is no event — and which lines [inBlock] an event holds.
  ///
  /// Blocks nest: a task or an event written inside a description is the
  /// block's own text and a task or event of the day besides, and the lines
  /// under it reach into it as well, so it is an event with a description of
  /// its own and a line of the one around it. The block that was opened first
  /// holds everything the ones inside it hold.
  static _Seen _read(List<String> lines) {
    final kinds = List.filled(lines.length, _LineKind.text);
    final blockEnd = List.filled(lines.length, -1);
    final inBlock = List.filled(lines.length, false);
    var heldUntil = 0; // one past the deepest line a block above has taken
    for (var i = 0; i < lines.length; i++) {
      kinds[i] = _kindOf(lines[i]);
      inBlock[i] = i < heldUntil;
      if (kinds[i] != _LineKind.event) continue;
      // An event inside another event's description holds only what reaches
      // deeper than it: prose that stops there belongs to the outer one.
      final looseLines = inBlock[i] ? 0 : _maxLooseDescriptionLines;
      blockEnd[i] = _descriptionEnd(lines, i, looseLines);
      if (blockEnd[i] > heldUntil) heldUntil = blockEnd[i];
    }
    return (kinds: kinds, blockEnd: blockEnd, inBlock: inBlock);
  }

  /// The line just past the description of the event at [from]: the lines that
  /// reach deeper than it, whatever they look like, over as many empty lines
  /// and paragraphs as they like, up to a header or a line that does not reach
  /// deeper. [looseLines] is how many lines that do not reach deeper are
  /// taken as well, as long as they are plain text.
  static int _descriptionEnd(List<String> lines, int from, int looseLines) {
    final indent = indentOf(lines[from]);
    var end = from + 1;
    while (end < lines.length) {
      final trimmed = lines[end].trim();
      if (trimmed.isEmpty) {
        if (!_resumesBlock(lines, end + 1, indent)) break;
      } else if (headerLine.hasMatch(trimmed)) {
        break; // the chapter is over, and with it the description
      } else if (indentOf(lines[end]) <= indent) {
        final holdsIt = looseLines > 0 &&
            _isLooseDescriptionLine(_kindOf(lines[end]), trimmed);
        if (!holdsIt) break; // a sibling item, or prose the day keeps itself
        looseLines--;
      }
      end++;
    }
    return end;
  }

  /// Whether [line] is, on its own: empty, a header, a task, an event, or
  /// plain text.
  static _LineKind _kindOf(String line) {
    final trimmed = line.trim();
    return trimmed.isEmpty
        ? _LineKind.blank
        : headerLine.hasMatch(trimmed)
            ? _LineKind.header
            : isTodoLine(trimmed)
                ? _LineKind.todo
                : isEventLine(trimmed)
                    ? _LineKind.event
                    : _LineKind.text;
  }

  /// Whether a line at the event's own level is still taken as its
  /// description: plain text only — a bullet, a task or an event there is a
  /// line of the day of its own.
  static bool _isLooseDescriptionLine(_LineKind kind, String trimmed) =>
      kind == _LineKind.text && !_bulletLine.hasMatch(trimmed);

  /// [pattern] compiled, or null when empty or invalid (it comes from the
  /// user's settings).
  static RegExp? _headerRegex(String? pattern) {
    if (pattern == null || pattern.isEmpty) return null;
    try {
      return RegExp(pattern, multiLine: true);
    } on FormatException catch (e) {
      Log.w('MarkdownParser: invalid header pattern "$pattern"', error: e);
      return null;
    }
  }
}

/// What the reader made of a file's lines: what each one [kinds] is, which
/// lines [inBlock] an event holds as its description, and where the block of
/// each event line [blockEnd]s — -1 for a line that is no event. See
/// `MarkdownParser._read`.
typedef _Seen = ({
  List<_LineKind> kinds,
  List<bool> inBlock,
  List<int> blockEnd,
});

enum _LineKind { blank, header, todo, event, text }

class TaskItem {
  final String text;
  final bool isCompleted;

  /// Index of the task's line in the parsed content, -1 if unknown.
  final int line;

  TaskItem({required this.text, required this.isCompleted, this.line = -1});
}
