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
}
