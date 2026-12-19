class CalendarEvent {
  final String title;

  /// When the event starts, or null for one that runs the whole day.
  final DateTime? time;
  final String description;
  final String date; // YYYYMMDD format

  /// Which line of the day the event is written on, counting from zero, or -1
  /// for an event no day holds: an imported one, or one being made. The day
  /// view needs it to open the file where the event stands.
  final int line;

  CalendarEvent({
    required this.title,
    required this.time,
    required this.description,
    required this.date,
    this.line = -1,
  });

  /// Whether the event runs the whole day: `- @ <text>`, with no time.
  bool get isAllDay => time == null;

  /// `HH:mm` of the event, empty for one with no time to show.
  String get formattedTime {
    final moment = time;
    if (moment == null) return '';
    final hour = moment.hour.toString().padLeft(2, '0');
    final minute = moment.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// The line the event is written back as: `- @14:05 Dentist`, or
  /// `- @ Birthday` for one that runs the whole day.
  String get fileLine => isAllDay ? '- @ $title' : '- @$formattedTime $title';

  /// Where an event with no time stands among the events of a day: before its
  /// first minute, which is where a day puts what runs the whole day.
  static const int beforeAnyTime = -1;

  /// The minute of its day the event stands at, for anything that puts the
  /// events of a day in order: an event with no time stands before every time
  /// of the day, at [beforeAnyTime].
  int get orderMinutes => isAllDay
      ? beforeAnyTime
      : time!.hour * 60 + time!.minute;

  /// [events] in the order a day shows them: one with no time first, then by
  /// hour, and among events sharing an hour — or having none — in the order
  /// they came. Events are few in a day, and an ordinary sort would shuffle
  /// the ones it cannot tell apart.
  static List<CalendarEvent> inDayOrder(Iterable<CalendarEvent> events) {
    final ordered = <CalendarEvent>[];
    for (final event in events) {
      var at = 0;
      while (at < ordered.length &&
          ordered[at].orderMinutes <= event.orderMinutes) {
        at++;
      }
      ordered.insert(at, event);
    }
    return ordered;
  }

  String get displayTitle {
    // Remove the @HH:MM part from the title
    String cleaned = title.replaceAll(RegExp(r'@\d{1,2}:\d{2}'), '').trim();
    // Remove markdown list markers (-, *, +) from the beginning
    cleaned = cleaned.replaceFirst(RegExp(r'^[-*+]\s+'), '').trim();
    return cleaned;
  }

  CalendarEvent copyWith({
    String? title,
    DateTime? time,
    String? description,
    String? date,
  }) {
    return CalendarEvent(
      title: title ?? this.title,
      time: time ?? this.time,
      description: description ?? this.description,
      date: date ?? this.date,
      // The same event, changed: the copy stands where the original was
      // written, which is what its line says.
      line: line,
    );
  }
}
