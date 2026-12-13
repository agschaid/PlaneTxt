class CalendarEvent {
  final String title;

  /// When the event starts, or null for one that runs the whole day.
  final DateTime? time;
  final String description;
  final String date; // YYYYMMDD format

  CalendarEvent({
    required this.title,
    required this.time,
    required this.description,
    required this.date,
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

  /// The minute of its day the event stands at, for anything that puts the
  /// events of a day in order: an event with no time stands before every time
  /// of the day, at -1.
  int get orderMinutes => isAllDay ? -1 : time!.hour * 60 + time!.minute;

  /// The order the events of a day stand in: one with no time has no moment
  /// to wait for, so it comes before every timed event.
  static int inDayOrder(CalendarEvent a, CalendarEvent b) =>
      a.orderMinutes.compareTo(b.orderMinutes);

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
    );
  }
}
