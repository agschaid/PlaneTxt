import 'package:planetxt_core/planetxt_core.dart';

import 'config.dart';
import 'day_parts.dart';

/// A day as a text report: the chosen [parts], in their given order,
/// each standing under its heading — a part with nothing in it stands
/// empty under its heading, as the day leaves a chapter it cannot find.
String renderDay(
  String content,
  String dateKey, {
  required CliConfig config,
  required List<DayPart> parts,
  required bool showDoneTodos,
}) {
  final freeText = MarkdownParser.parseFreeText(
    content,
    logHeaderRegex: config.logHeaderRegex,
    notesHeaderRegex: config.notesHeaderRegex,
    notesOnlyInNotesChapter: config.notesOnlyInNotesChapter,
  );
  final lines = <DayPart, List<String>>{
    DayPart.events: _eventLines(content, dateKey),
    DayPart.todos: _todoLines(content, showDoneTodos),
    DayPart.logs: _textLines(freeText.logs),
    DayPart.notes: _textLines(freeText.notes),
  };
  final sections = parts.map((part) {
    final body = lines[part]!;
    return body.isEmpty ? part.title : ([part.title, ...body]).join('\n');
  });
  return sections.join('\n\n');
}

/// The events, as the day view lists them: the hour where the line
/// starts, six spaces where an all-day event keeps its mark.
List<String> _eventLines(String content, String dateKey) {
  final lines = <String>[];
  final events =
      CalendarEvent.inDayOrder(MarkdownParser.parseEvents(dateKey, content));
  for (final event in events) {
    final hour = event.isAllDay ? '      ' : event.formattedTime;
    lines.add('$hour ${event.displayTitle}');
    lines.addAll(_described(event.description));
  }
  return lines;
}

/// The todos with their boxes and their group of signs, the checked ones only
/// when asked for.
///
/// The signs are printed because this very text is what `replace --todos` takes
/// back for the day: a line printed without them is a line written back without
/// them, and a chapter passed through `agenda --parts todos` in a shell pipeline
/// would come out of it unmarked.
List<String> _todoLines(String content, bool showDoneTodos) {
  final lines = <String>[];
  for (final task in MarkdownParser.parseTasks(content)) {
    if (task.isCompleted && !showDoneTodos) continue;
    final signs = TodoMark.write(task.marks);
    lines.add([
      '[${task.isCompleted ? 'x' : ' '}]',
      if (signs.isNotEmpty) signs,
      task.text,
    ].join(' '));
    lines.addAll(_described(task.description));
  }
  return lines;
}

/// Logs and notes with a plain dash, whatever `!` or `&` they were
/// written with having told the day what they are, not what they say.
List<String> _textLines(List<DayLine> dayLines) {
  final lines = <String>[];
  for (final line in dayLines) {
    lines.add('- ${line.text}');
    lines.addAll(_described(line.description));
  }
  return lines;
}

/// The lines under an item, standing indented under its own; an empty
/// line between paragraphs stays empty, without trailing spaces.
List<String> _described(String description) => description.isEmpty
    ? const []
    : description
        .split('\n')
        .map((line) => line.isEmpty ? '' : '  $line')
        .toList();
