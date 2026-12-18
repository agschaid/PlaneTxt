import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:planetxt/l10n/first_day_of_week.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/week_provider.dart';
import 'package:provider/provider.dart';

/// The row that says where a week starts, and the dialog that chooses it.
///
/// The row states the day in use rather than the setting behind it, because the
/// day is the thing a person is looking at when they come here: the calendar
/// below has been breaking their week in the wrong place and they want to know
/// why. So when the answer came from the language rather than from them, the row
/// says so - `Monday, where the language says` - which is both the answer and
/// the reason someone who wants Tuesdays is not going to get it by guessing.
class WeekStartTile extends StatelessWidget {
  const WeekStartTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<WeekProvider>(
      builder: (context, weekProvider, child) {
        final l10n = context.l10n;
        final chosen = weekProvider.weekStart;
        final day = _startWord(context, chosen);
        return ListTile(
          leading: const Icon(Icons.view_week),
          title: Text(l10n.weekStartTitle),
          subtitle:
              Text(chosen == WeekStart.locale ? l10n.weekStartByLanguage(day) : day),
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () => _showWeekStartDialog(context, weekProvider),
        );
      },
    );
  }
}

/// The week's first day in the words of the app's language: `Monday`, `lundi`.
///
/// Where a day was chosen the row says *that* day rather than whatever the
/// calendar is answering at the moment of asking: a person who has just picked
/// Saturday should not be told Sunday because the answer has not caught up with
/// the choice, and the two are apart by a frame at most in any case.
String _startWord(BuildContext context, WeekStart start) => _dayWord(context,
    start == WeekStart.locale ? context.firstDayOfWeek : start.weekday!);

/// The day's own name in the language of the app: `Monday`, `lundi`. The names
/// come from the same calendar data the month grid is drawn from, which is what
/// makes the dialog's choices read like the columns they name.
///
/// 1 January 2024 was a Monday, so a January of that year has the weekday
/// numbers as its days of the month and any weekday can be had for the asking.
String _dayWord(BuildContext context, int weekday) =>
    DateFormat('EEEE', context.l10n.dateLocale)
        .format(DateTime(2024, DateTime.january, weekday));

void _showWeekStartDialog(
    BuildContext context, WeekProvider weekProvider) {
  final l10n = context.l10n;
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.weekStartDialogTitle),
      content: RadioGroup<WeekStart>(
        groupValue: weekProvider.weekStart,
        onChanged: (value) {
          if (value == null) return;
          weekProvider.setWeekStart(value);
          Navigator.of(context).pop();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l10n.weekStartExplanation),
            ),
            ListTile(
              title: Text(l10n.weekStartLanguageChoice),
              subtitle: Text(l10n.weekStartLanguageDescription),
              leading: const Radio<WeekStart>(value: WeekStart.locale),
              onTap: () {
                weekProvider.setWeekStart(WeekStart.locale);
                Navigator.of(context).pop();
              },
            ),
            for (final start in [
              WeekStart.monday,
              WeekStart.saturday,
              WeekStart.sunday,
            ])
              ListTile(
                title: Text(_dayWord(context, start.weekday!)),
                leading: Radio<WeekStart>(value: start),
                onTap: () {
                  weekProvider.setWeekStart(start);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    ),
  );
}
