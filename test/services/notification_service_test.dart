import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/models/calendar_event.dart';
import 'package:planetxt/services/notification_service.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final event = DateTime(2026, 10, 11, 15, 0);
  final now = DateTime(2026, 10, 11, 14, 40);

  group('NotificationService.reminderTime', () {
    test('fires the chosen delay before the event', () {
      expect(NotificationService.reminderTime(event, 10, now),
          DateTime(2026, 10, 11, 14, 50));
      expect(NotificationService.reminderTime(event, 0, now), event);
    });

    test('skips a reminder whose time has passed, or when off', () {
      expect(NotificationService.reminderTime(event, 60, now), isNull);
      expect(NotificationService.reminderTime(event, null, now), isNull);
    });
  });

  group('NotificationService.reminderMinutes', () {
    Future<void> prefs(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    }

    test('defaults to one hour', () async {
      await prefs({});
      expect(NotificationService().reminderMinutes, 60);
    });

    test('reads the chosen delay, a negative one meaning off', () async {
      await prefs({AppConstants.reminderMinutesKey: 10});
      expect(NotificationService().reminderMinutes, 10);
      await prefs({AppConstants.reminderMinutesKey: -1});
      expect(NotificationService().reminderMinutes, isNull);
    });
  });

  group('NotificationService.allDayReminderMinutes', () {
    Future<void> prefs(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    }

    test('defaults to nine in the morning', () async {
      await prefs({});
      expect(NotificationService().allDayReminderMinutes, 9 * 60);
    });

    test('reads the chosen hour, a negative one meaning none', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: 7 * 60 + 30});
      expect(NotificationService().allDayReminderMinutes, 7 * 60 + 30);
      await prefs({AppConstants.allDayReminderMinutesKey: -1});
      expect(NotificationService().allDayReminderMinutes, isNull);
    });

    test('choosing none writes a negative hour back', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: 7 * 60});
      await NotificationService().setAllDayReminderMinutes(null);
      expect(NotificationService().allDayReminderMinutes, isNull);
      await NotificationService().setAllDayReminderMinutes(8 * 60);
      expect(NotificationService().allDayReminderMinutes, 8 * 60);
    });
  });

  group('NotificationService.allDayReminderTime', () {
    Future<void> prefs(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    }

    // Before nine, so the hour the reminders wait at still lies ahead.
    final morning = DateTime(2026, 10, 11, 7, 0);
    final service = NotificationService();

    test('waits at the chosen hour of the day the event belongs to', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: 9 * 60});
      expect(service.allDayReminderTime('20261011', now: morning),
          DateTime(2026, 10, 11, 9));
      // Tomorrow's day is not here yet: its reminders wait tomorrow.
      expect(service.allDayReminderTime('20261012', now: morning),
          DateTime(2026, 10, 12, 9));
    });

    test('nothing waits when none was chosen or the hour went by', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: -1});
      expect(service.allDayReminderTime('20261012', now: morning), isNull);

      await prefs({AppConstants.allDayReminderMinutesKey: 9 * 60});
      // It is already half past nine: today had its moment an hour and a half
      // ago, and yesterday is far behind.
      final later = DateTime(2026, 10, 11, 9, 30);
      expect(service.allDayReminderTime('20261011', now: later), isNull);
      expect(service.allDayReminderTime('20261010', now: morning), isNull);
    });

    test('a day that is no day gets no reminder', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: 9 * 60});
      expect(service.allDayReminderTime('', now: morning), isNull);
      expect(service.allDayReminderTime('notes.md', now: morning), isNull);
    });
  });

  group('NotificationService.reminderIdOf', () {
    Future<void> prefs(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    }

    // As MarkdownParser hands the two lines of a day over.
    final timed = CalendarEvent(
      title: 'Dentist',
      time: DateTime(2026, 10, 11, 15),
      description: '',
      date: '20261011',
    );
    final allDay = CalendarEvent(
      title: 'Birthday',
      time: null,
      description: '',
      date: '20261011',
    );

    test('a timed event goes by the hour it stands at', () async {
      await prefs({});
      expect(
          NotificationService().reminderIdOf(timed),
          NotificationService.generateEventId('Dentist',
              DateTime(2026, 10, 11, 15)));
    });

    test('an event with no time goes by the hour of its reminders', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: 9 * 60});
      // Whoever looks the reminder up afterwards — the day being written, the
      // files being watched, the review of stale alarms — names it the same.
      expect(
          NotificationService().reminderIdOf(allDay),
          NotificationService.generateEventId(
              'Birthday', DateTime(2026, 10, 11, 9)));
    });

    test('a changed hour gives the reminder another name', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: 9 * 60});
      final morning = NotificationService().reminderIdOf(allDay);
      await prefs({AppConstants.allDayReminderMinutesKey: 7 * 60});
      expect(NotificationService().reminderIdOf(allDay), isNot(morning));
    });

    test('an event nobody reminds of has no name', () async {
      await prefs({AppConstants.allDayReminderMinutesKey: -1});
      expect(NotificationService().reminderIdOf(allDay), isNull);
      // Timed reminders are a different question: those go on as before.
      expect(NotificationService().reminderIdOf(timed), isNotNull);
    });
  });

  test('a tapped reminder points to its day', () {
    expect(NotificationService.dateFromPayload('event_20261011_123'),
        '20261011');
    expect(NotificationService.dateFromPayload('test'), isNull);
    expect(NotificationService.dateFromPayload(null), isNull);
  });
}
