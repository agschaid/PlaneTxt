import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/services/widget_service.dart';
import 'package:planetxt_core/planetxt_core.dart';

const _date = '20261212';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WidgetService.widgetEvents', () {
    test('lists the events with no time first, then by hour', () {
      const content = '''
# Events
- @18:00 dinner
- @ birthday
  call mum
- @09:30 standup
''';

      expect(WidgetService.widgetEvents(_date, content),
          ['birthday', '09:30 standup', '18:00 dinner']);
    });

    test('sorts the hours it lists', () {
      const content = '# Events\n- @07:00 run\n- @06:45 wake up\n';

      expect(WidgetService.widgetEvents(_date, content),
          ['06:45 wake up', '07:00 run']);
    });

    test('holds to three events', () {
      const content =
          '# Events\n- @ birthday\n- @09:00 a\n- @10:00 b\n- @11:00 c\n';

      expect(WidgetService.widgetEvents(_date, content),
          ['birthday', '09:00 a', '10:00 b']);
    });

    test('leaves out what is no event', () {
      const content = '''
# Events
- @
- @alice is prose
meet me at @09:00
- [ ] a task
''';

      expect(WidgetService.widgetEvents(_date, content), isEmpty);
    });

    test('leaves out the event the day put aside', () {
      const content = '''
# Events
- @09:30 standup
> - @10:00 standup, again
''';

      expect(WidgetService.widgetEvents(_date, content), ['09:30 standup']);
    });
  });

  group('WidgetService.widgetTodos', () {
    test('draws the box of each todo as a mark', () {
      const content = '# Todos\n- [ ] buy milk\n- [x] call mom\n';

      expect(WidgetService.widgetTodos(content), ['○ buy milk', '✓ call mom']);
    });

    test('leaves out the todo the day put aside', () {
      // A line behind a `>` is no todo, so the home screen never sees it. What
      // the mark hides is prose, a quotation, which the widget never listed
      // either: it lists the day's boxes and nothing else.
      const content = '# Todos\n- [ ] buy milk\n> - [ ] hidden milk\n'
          '> Churchill said: buy milk\n';

      expect(WidgetService.widgetTodos(content), ['○ buy milk']);
    });

    test('the todo in hand leads the five, and the one that waits is not one',
        () {
      // Five lines beside the app's icon answer "what now", which is the
      // question a parked todo cannot answer. The one being worked on is put
      // first for the same reason, and what the day is done with last.
      const content = '# Todos\n- [ ] buy milk\n- [ ] ? wait for Ana\n'
          '- [ ] _ fix the gate\n- [ ] ! call the plumber\n'
          '- [x] water the plants\n';

      expect(WidgetService.widgetTodos(content), [
        '○ fix the gate',
        '○ buy milk',
        '○ call the plumber',
        '✓ water the plants',
      ]);
    });

    test('the signs are read and not printed, unless they are the words', () {
      // A `?` on a home screen is a character whose meaning is a legend away, so
      // the signs are said by a line's place in the list rather than written
      // out. Words that only happen to begin with a sign are said as written.
      const content = '# Todos\n- [ ] !important thing\n- [ ] !\n'
          '- [ ] !_ fix the gate\n';

      expect(WidgetService.widgetTodos(content), [
        '○ fix the gate',
        '○ !important thing',
        '○ !',
      ]);
    });
  });

  group('WidgetService.shortcutRows', () {
    // The list the widget that lists the folders within reach is painted from,
    // which is the one thing the app can say about its notes with the phone
    // locked. The names are made here rather than in Kotlin because a widget is
    // painted out of a preferences file, with none of the app alive to work
    // anything out.
    NoteFile note(String path, int day) => NoteFile(
          path: path,
          relativePath: path,
          content: '',
          lastModified: DateTime(2026, 12, day),
        );
    List<String> texts(List<Map<String, Object>> rows) =>
        rows.map((row) => row['text']! as String).toList();

    test('names each folder and puts its notes under it', () {
      final rows = WidgetService.shortcutRows([
        note('work/meeting.md', 3),
        note('work/2026/retro.md', 6),
        note('garden/beds.md', 4),
      ], [
        'work',
        'garden',
      ]);

      // The whole path is said rather than the leaf: two folders named `notes`
      // under different parents are not the same folder to reach for.
      expect(
          rows.map((row) => row['header']), [true, false, true, false, false]);
      expect(texts(rows), [
        'garden',
        'beds',
        'work',
        'retro',
        'meeting',
      ]);
    });

    test('the folders sort by name rather than by when they were ticked', () {
      // Settings keeps the ticks in the order they were made; the screen the
      // tile opens sorts the same list by name, and a lock screen showing a
      // third order would be the one a person has to keep up with.
      final rows = WidgetService.shortcutRows(
          [note('zoo/a.md', 1), note('apple/b.md', 1)], ['zoo', 'apple']);

      expect(texts(rows), ['apple', 'b', 'zoo', 'a']);
    });

    test('keeps the most recent notes of a folder, and reaches into subfolders',
        () {
      // Three is what a line of glanceable rows holds, and what is left out is
      // the oldest: the widget is for the note reached for again, not the archive.
      // A note in a subfolder counts as the folder's, which is how the folder's
      // own count on the screen reads it.
      final rows = WidgetService.shortcutRows([
        note('work/old.md', 1),
        note('work/deep/newer.md', 9),
        note('work/mid.md', 5),
        note('work/new.md', 8),
      ], [
        'work',
      ]);

      expect(texts(rows), ['work', 'newer', 'new', 'mid']);
    });

    test('leaves a ticked folder with nothing under it', () {
      // The folder is within reach because it was ticked, not because a note is
      // standing in it now; the screen says the same with a folder and no rows.
      final rows =
          WidgetService.shortcutRows([note('elsewhere/a.md', 1)], ['gone']);

      expect(texts(rows), ['gone']);
      expect(rows.single['header'], isTrue);
    });

    test('cuts off at a whole folder rather than a header and no notes', () {
      // Four rows is all the widget has and the first folder takes them. The
      // other folder is then absent rather than a fifth row saying its name with
      // no note under it - which on a lock screen would read as a folder with
      // nothing in it, and be a row over what was asked for besides.
      final rows = WidgetService.shortcutRows([
        note('a/one.md', 1),
        note('a/two.md', 2),
        note('a/three.md', 3),
        note('b/four.md', 4),
        note('b/five.md', 5),
      ], [
        'a',
        'b',
      ], notesPerFolder: 3, maxRows: 4);

      expect(texts(rows), ['a', 'three', 'two', 'one']);
    });

    test('is nothing at all when nothing is ticked', () {
      // The widget has a sentence for this rather than an empty square.
      expect(WidgetService.shortcutRows([note('a/b.md', 1)], []), isEmpty);
    });
  });
}
