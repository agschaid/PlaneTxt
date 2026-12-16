import 'package:planetxt_core/planetxt_core.dart';

import 'config.dart';

/// The parts a day is made of, as its view shows them: the flag that
/// picks a part out, and the heading it stands under.
enum DayPart {
  events('events', 'Events'),
  todos('todos', 'Tasks'),
  logs('logs', 'Logs'),
  notes('notes', 'Notes');

  /// Name of the command-line flag that asks for this part.
  final String flag;

  /// The fixed English heading the part stands under, as the app's day
  /// view titles it.
  final String title;

  const DayPart(this.flag, this.title);

  /// The parts as the app's day view puts them under one another.
  static const List<DayPart> inDayViewOrder = [events, todos, logs, notes];

  /// The chapter of the day's shape this part is the view of. The two
  /// lists are the same four, each side naming them as it names them: the
  /// shape speaks of the todos chapter, the view of the Tasks part.
  DayChapter get chapter => switch (this) {
        DayPart.events => DayChapter.events,
        DayPart.todos => DayChapter.todos,
        DayPart.logs => DayChapter.logs,
        DayPart.notes => DayChapter.notes,
      };
}

/// The words of a folder that speak of one chapter of its days.
extension DayChapterWords on DayChapter {
  /// The part of the day view this chapter is the shape of.
  DayPart get part => switch (this) {
        DayChapter.events => DayPart.events,
        DayChapter.todos => DayPart.todos,
        DayChapter.logs => DayPart.logs,
        DayChapter.notes => DayPart.notes,
      };

  /// The heading the cli names this chapter by, in its own words.
  String get title => part.title;

  /// The pattern these words look for the chapter by.
  String pattern(CliConfig words) => switch (this) {
        DayChapter.events => words.eventHeaderRegex,
        DayChapter.todos => words.todoHeaderRegex,
        DayChapter.logs => words.logHeaderRegex,
        DayChapter.notes => words.notesHeaderRegex,
      };
}
