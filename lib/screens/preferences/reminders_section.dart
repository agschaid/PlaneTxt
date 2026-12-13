import 'package:flutter/material.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/notification_service.dart';
import 'package:provider/provider.dart';

/// How long before an event its reminder fires, or no reminders at all.
class RemindersTile extends StatefulWidget {
  const RemindersTile({super.key});

  /// The choices offered: minutes before the event, null for off.
  static const List<int?> choices = [null, 0, 10, 30, 60];

  static String describe(AppLocalizations l10n, int? minutes) =>
      switch (minutes) {
        null => l10n.remindersOff,
        0 => l10n.remindersAtStart,
        60 => l10n.remindersOneHourBefore,
        final m => l10n.remindersMinutesBefore(m),
      };

  @override
  State<RemindersTile> createState() => _RemindersTileState();
}

class _RemindersTileState extends State<RemindersTile> {
  int? _minutes = NotificationService().reminderMinutes;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(_minutes == null
          ? Icons.notifications_off_outlined
          : Icons.notifications_active_outlined),
      title: Text(context.l10n.remindersTitle),
      subtitle: Text(RemindersTile.describe(context.l10n, _minutes)),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: _choose,
    );
  }

  Future<void> _choose() async {
    // -1 stands for "off" in the dialog: a null radio value would read as
    // "nothing selected".
    const off = -1;
    final l10n = context.l10n;
    final chosen = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.remindersTitle),
        children: [
          RadioGroup<int>(
            groupValue: _minutes ?? off,
            onChanged: (value) => Navigator.of(dialogContext).pop(value),
            child: Column(
              children: [
                for (final minutes in RemindersTile.choices)
                  RadioListTile<int>(
                    value: minutes ?? off,
                    title: Text(RemindersTile.describe(l10n, minutes)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    final minutes = chosen == off ? null : chosen;
    if (minutes == _minutes) return;

    final dailyFiles = context.read<DailyFileProvider>().dailyFiles;
    setState(() => _minutes = minutes);
    await NotificationService().setReminderMinutes(minutes);
    // Reschedule every upcoming event with the new delay.
    await FileMonitorService().scheduleExistingEvents(dailyFiles: dailyFiles);
  }
}

/// When the events that run the whole day are reminded at. Such an event names
/// no hour, so the day it belongs to is reminded of at one hour of the morning,
/// which is what the box below takes away: no hour of the day suits an event
/// that fills it, so a day can as well be left in peace as reminded at one.
class AllDayRemindersTile extends StatefulWidget {
  const AllDayRemindersTile({super.key});

  /// `HH:mm` of the hour [minutes] since midnight stands for.
  static String describe(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}'
      ':${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  State<AllDayRemindersTile> createState() => _AllDayRemindersTileState();
}

class _AllDayRemindersTileState extends State<AllDayRemindersTile> {
  /// The hour of the reminders, null for none. Unticking the box gives it back
  /// as it stood, rather than as it was never set.
  int? _minutes = NotificationService().allDayReminderMinutes;
  int _hour = NotificationService().allDayReminderMinutes ??
      NotificationService.defaultAllDayReminderMinutes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      leading: const Icon(AppConstants.allDayEventMark),
      title: Text(l10n.allDayRemindersTitle),
      subtitle: Text(_minutes == null
          ? l10n.remindersOff
          : l10n.allDayRemindersEveryDay(
              AllDayRemindersTile.describe(_minutes!))),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.allDayRemindersNone),
          Checkbox(
            value: _minutes == null,
            onChanged: (none) => _choose(none == true ? null : _hour),
          ),
          OutlinedButton(
            // The hour is asked for as long as there are reminders waiting at
            // it; a box ticked leaves nothing to ask.
            onPressed: _minutes == null ? null : _chooseHour,
            child: Text(AllDayRemindersTile.describe(_hour)),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseHour() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour ~/ 60, minute: _hour % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final minutes = picked.hour * 60 + picked.minute;
    setState(() => _hour = minutes);
    if (_minutes != null) await _apply(minutes);
  }

  Future<void> _choose(int? minutes) async {
    if (minutes != null) _hour = minutes;
    await _apply(minutes);
  }

  Future<void> _apply(int? minutes) async {
    // Read before the awaits: the tile may be gone by the time they end.
    final dailyFiles = context.read<DailyFileProvider>().dailyFiles;
    setState(() => _minutes = minutes);
    await NotificationService().setAllDayReminderMinutes(minutes);
    // The reminders of a whole day wait at this one hour: changing it moves
    // every one of them, which is what the reschedule is for.
    await FileMonitorService().scheduleExistingEvents(dailyFiles: dailyFiles);
  }
}
