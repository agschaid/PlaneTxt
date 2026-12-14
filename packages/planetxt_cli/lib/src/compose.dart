import 'package:planetxt_core/planetxt_core.dart';

import 'config.dart';
import 'day_parts.dart';

/// Turns the text a shell hands in into the lines of a part: every line
/// of its own says one item, a line indented under an item describes
/// it, and an empty line between them says nothing at all.
List<String> composeItems(DayPart part, String input) {
  final lines = <String>[];
  for (final raw in input.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (raw.startsWith(' ') || raw.startsWith('\t')) {
      if (lines.isEmpty) {
        throw CliFailure('a line of description must follow the item '
            'it describes: "$line" stands above every item');
      }
      lines.add('    $line');
      continue;
    }
    // A line the shell hands in behind a `>` says what it is behind the mark
    // and asks to be put aside: it is handed on as it stands, its own marker
    // and its mark alike, rather than written again as an item the day shows.
    if (MarkdownParser.isSetAsideItemLine(line)) {
      lines.add(line);
      continue;
    }
    lines.add(switch (part) {
      DayPart.todos => _asTodo(line),
      DayPart.events => _asEvent(line),
      DayPart.logs => _asMarked(line, '!'),
      DayPart.notes => _asMarked(line, '&'),
    });
  }
  return lines;
}

/// The text of one todo, given its mark unless it already carries one.
String _asTodo(String line) {
  if (MarkdownParser.isTodoLine(line)) return line;
  final text = _withoutBullet(line);
  if (text.startsWith('[')) return '- $text';
  return '- [ ] $text';
}

/// The text of one event: an hour at the front is kept and joined to
/// the `@`, a line without one becomes an event of the whole day.
String _asEvent(String line) {
  if (MarkdownParser.isEventLine(line)) return line;
  var text = _withoutBullet(line);
  if (text.startsWith('@')) return '- $text';
  if (RegExp(r'^\d{1,2}:\d{2}\s+\S').hasMatch(text)) return '- @$text';
  return '- @ $text';
}

/// A log or a note, carrying the `!` or `&` that tells the day which
/// of the two it is, wherever the line comes to lie.
String _asMarked(String line, String marker) {
  final marked = marker == '!'
      ? MarkdownParser.isLogLine(line)
      : MarkdownParser.isNoteLine(line);
  if (marked) return line;
  final text = _withoutBullet(line);
  if (text.startsWith(marker)) return '- $text';
  return '- $marker $text';
}

/// [line] without the `- `, `* ` or `+ ` it may be bulleted with.
String _withoutBullet(String line) =>
    line.replaceFirst(RegExp(r'^[-*+]\s+'), '');

/// The config's pattern for the chapter of [part].
String headerRegexFor(CliConfig config, DayPart part) => switch (part) {
      DayPart.todos => config.todoHeaderRegex,
      DayPart.events => config.eventHeaderRegex,
      DayPart.logs => config.logHeaderRegex,
      DayPart.notes => config.notesHeaderRegex,
    };
