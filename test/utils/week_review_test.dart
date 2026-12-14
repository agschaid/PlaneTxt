import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/utils/week_review.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  // Monday 5 to Sunday 11 October 2026, plus days around it.
  final files = {
    '20261004': '- [ ] outside the week',
    '20261005': '- [ ] call the bank\n- [x] gym\n- @09:00 Standup',
    '20261007': '- [ ] call the bank\n- [ ] Book train',
    '20261009': '- [x] call the bank',
    '20261011': '- [ ] book train',
    '20261012': '- [x] next week',
  };

  WeekReview review(DateTime day) => WeekReview.of(
        day,
        tasksOf: (date) => MarkdownParser.parseTasks(files[date] ?? ''),
        eventsOf: (date) =>
            MarkdownParser.parseEvents(date, files[date] ?? ''),
      );

  test('covers Monday to Sunday of the given day', () {
    final week = review(DateTime(2026, 10, 8));
    expect(week.monday, DateTime(2026, 10, 5));
    expect(week.dates.first, '20261005');
    expect(week.dates.last, '20261011');
  });

  test('splits done and still open todos, each open one once', () {
    final week = review(DateTime(2026, 10, 11));
    expect(week.done.map((t) => '${t.date} ${t.task.text}'),
        ['20261005 gym', '20261009 call the bank']);
    expect(week.open.map((t) => '${t.date} ${t.task.text}'),
        ['20261011 book train']);
  });

  test('lists the todos carried over several days', () {
    final week = review(DateTime(2026, 10, 5));
    expect(week.carried.map((c) => '${c.text} ${c.days} ${c.done}'),
        // As last written.
        ['call the bank 3 true', 'book train 2 false']);
  });

  test('gathers the events of the week', () {
    expect(review(DateTime(2026, 10, 6)).events.single.displayTitle,
        'Standup');
  });

  test('holds no todo the day put aside, and no event either', () {
    final withHidden = {
      ...files,
      '20261008': '- [ ] shown one\n> - [ ] hidden one\n'
          '>> - [ ] hidden with its body\n    the body\n'
          '> - @11:00 an event, set aside',
    };
    final week = WeekReview.of(
      DateTime(2026, 10, 8),
      tasksOf: (date) => MarkdownParser.parseTasks(withHidden[date] ?? ''),
      eventsOf: (date) =>
          MarkdownParser.parseEvents(date, withHidden[date] ?? ''),
    );

    // One open todo for the day, the shown one: what stands behind a mark is
    // neither open, nor done, nor carried, whatever day it was written on.
    expect(week.open.where((t) => t.date == '20261008').map((t) => t.task.text),
        ['shown one']);
    expect(week.done.map((t) => t.task.text), isNot(contains('hidden one')));
    expect(week.carried.map((c) => c.text), isNot(contains('hidden one')));
    // The event behind a mark is no event of the week, and the body of a todo
    // put aside with two marks goes with it — still in the file to read there.
    expect(withHidden['20261008'], contains('the body'));
    expect(week.events.map((e) => e.displayTitle), ['Standup']);
  });
}
