import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DailyFileProvider provider;

  const todoHeader = r'^#{1,2}\s+.*(Todos?|Tasks?)';
  const template = '# Todos\n';

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_provider_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    Directory('${root.path}/dailies').createSync();
    final private = Directory('${tempDir.path}/private')..createSync();
    StorageService().useStoreForTesting(IoFileStore(root), private);
    provider = DailyFileProvider();
  });

  tearDown(() {
    provider.dispose(); // cancels the post-save timers
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  File daily(String date) => File('${tempDir.path}/Org/dailies/$date.md');

  group('DailyFileProvider.refillTodos', () {
    test('moves the todos to the target day', () async {
      daily('20261009').writeAsStringSync('# Todos\n- [ ] a\n- [x] done');
      daily('20261010').writeAsStringSync('# Todos\n* [ ] b');

      await provider.refillTodos(
        '20261011',
        {
          '20261009': const [TaskItem(text: 'a', isCompleted: false)],
          '20261010': const [TaskItem(text: 'b', isCompleted: false)],
        },
        template: template,
        todoHeaderRegex: todoHeader,
      );

      expect(daily('20261011').readAsStringSync(),
          '# Todos\n\n- [ ] a\n- [ ] b');
      expect(daily('20261009').readAsStringSync(), '# Todos\n- [x] done');
      expect(daily('20261010').readAsStringSync(), '# Todos');
    });

    test('keeps the todos in place when the target cannot be written',
        () async {
      daily('20261009').writeAsStringSync('# Todos\n- [ ] a');
      // A directory where the target file should go: every write fails.
      Directory('${tempDir.path}/Org/dailies/20261011.md').createSync();

      await expectLater(
        provider.refillTodos(
          '20261011',
          {
            '20261009': const [
            TaskItem(text: 'a', isCompleted: false),
          ],
          },
          template: template,
          todoHeaderRegex: todoHeader,
        ),
        throwsA(anything),
      );
      expect(daily('20261009').readAsStringSync(), '# Todos\n- [ ] a');
    });

    test('does not recreate a source day deleted meanwhile', () async {
      await provider.refillTodos(
        '20261011',
        {
          '20261009': const [
            TaskItem(text: 'a', isCompleted: false),
          ],
        },
        template: template,
        todoHeaderRegex: todoHeader,
      );

      expect(daily('20261009').existsSync(), isFalse);
    });
  });
  group('a blind write to a day that lost a chapter', () {
    /// The shape a fresh install asks with: the four chapters of the
    /// shipped template, each recognised at the first level.
    final shape = DayShape(template: planetxtDailyTemplate, patterns: {
      DayChapter.events: FolderDefaults.eventHeaderRegex,
      DayChapter.todos: FolderDefaults.todoHeaderRegex,
      DayChapter.logs: FolderDefaults.logHeaderRegex,
      DayChapter.notes: FolderDefaults.notesHeaderRegex,
    });

    /// Quick-adding a todo: the same edit the modal makes, through the same
    /// door the provider queues writes behind.
    Future<DayRepair?> addTodo(String date, {DayShape? against}) =>
        provider.updateDailyFile(
            date,
            (content) => DailyContentHelper.insertAfterLastTodo(
                content, '- [ ] buy milk', FolderDefaults.todoHeaderRegex),
            shape: against ?? shape);

    test('the chapter is grown first, and the todo lands inside it', () async {
      daily('20261011').writeAsStringSync('# 🗒️ Notes\nprose of the day\n');

      final grew = await addTodo('20261011');

      expect(grew!.added,
          [DayChapter.events, DayChapter.todos, DayChapter.logs]);
      // The grown chapters stand in template order. The blank line the todo
      // brought with it lands where the insertion put it - the same blank
      // the write helpers leave behind in `daily_write_property_bad_cases`.
      expect(daily('20261011').readAsStringSync(), '''# 🗒️ Notes
prose of the day

# 📅 Events

# ✅ Todos
- [ ] buy milk


# 📝 Logs
''');
    });

    test('a day that holds its chapters is written as it stands', () async {
      daily('20261011')
          .writeAsStringSync('# 📅 Events\n\n# ✅ Todos\n\n# 📝 Logs\n\n'
              '# 🗒️ Notes\n');

      expect(await addTodo('20261011'), isNull); // nothing grew
    });

    test('a chapter the template cannot be trusted about is not grown',
        () async {
      // The template that started this: its chapters are all sub-chapters,
      // so repair says nothing about them and the write behaves as it
      // always did - the todo is left where the helper puts it, and the
      // warning about the template is the settings' to show.
      final untrusted = DayShape(
          template: '# My day\n\n## Events\n\n## Todos\n', patterns: {
        DayChapter.events: FolderDefaults.eventHeaderRegex,
        DayChapter.todos: FolderDefaults.todoHeaderRegex,
        DayChapter.logs: FolderDefaults.logHeaderRegex,
        DayChapter.notes: FolderDefaults.notesHeaderRegex,
      });
      daily('20261011').writeAsStringSync('# My day\n');

      await addTodo('20261011', against: untrusted);

      // Nothing grown, nothing said by the write: the template is the
      // settings' business, and the banner about it is shown where the
      // settings are read. The day is written as the helper has always
      // written it.
      expect(daily('20261011').readAsStringSync(), '# My day\n- [ ] buy milk');
    });

    test('checking a todo off grows nothing: no line needs a chapter',
        () async {
      daily('20261011').writeAsStringSync('- [ ] buy milk\n');
      final task = MarkdownParser.parseTasks('- [ ] buy milk').first;

      await provider.setTodoDone('20261011', task, true);

      expect(daily('20261011').readAsStringSync(), '- [x] buy milk\n');
    });

    test('carrying todos over grows the target, never the day they left',
        () async {
      daily('20261009').writeAsStringSync('- [ ] a\n');
      daily('20261011').writeAsStringSync('# 🗒️ Notes\nprose\n');

      await provider.refillTodos(
        '20261011',
        {
          '20261009': const [TaskItem(text: 'a', isCompleted: false)],
        },
        template: planetxtDailyTemplate,
        todoHeaderRegex: FolderDefaults.todoHeaderRegex,
        shape: shape,
      );

      expect(daily('20261011').readAsStringSync(), contains('# ✅ Todos'));
      expect(daily('20261011').readAsStringSync(), contains('- [ ] a'));
      // The todo left the day it came from; nothing grew there, and the
      // emptied day is written empty rather than deleted.
      expect(daily('20261009').readAsStringSync().trim(), isEmpty);
    });
  });

  group('DailyFileProvider free text', () {
    const logHeader = r'^#{1,2}\s+.*(Journal|Logs?)';

    /// The rules a day is read with: [logs] and [notes] are the patterns of
    /// the chapters they hold, and [only] says whether an unmarked line is
    /// prose outside the chapter of the notes.
    FreeTextRules read({String? logs, String? notes, bool only = false}) => (
          logHeaderRegex: logs ?? logHeader,
          notesHeaderRegex: notes,
          notesOnlyInNotesChapter: only,
        );

    List<String> texts(List<DayLine> lines) =>
        lines.map((l) => l.text).toList();

    test('splits logs from notes and follows the pattern', () async {
      daily('20261011')
          .writeAsStringSync('# Logs\n- 08:10 run\n\n# Notes\nidea');
      await provider.ensureDailyFileLoaded('20261011');

      expect(texts(provider.getLogs('20261011', read())), ['08:10 run']);
      expect(texts(provider.getNotes('20261011', read())), ['idea']);
      // Another pattern (the user edited it): parsed again.
      expect(
          texts(provider.getNotes('20261011', read(logs: r'^# Nothing'))),
          ['08:10 run', 'idea']);
    });

    test('keeps the notes of a day in the chapter it is asked to keep',
        () async {
      daily('20261011').writeAsStringSync('''
# Logs
- 08:10 run

# Todos
prose of the todos chapter

# Notes
an idea
### Ideas
a line of a sub-chapter

- & a note says what it is
''');
      await provider.ensureDailyFileLoaded('20261011');

      expect(
          texts(provider.getNotes('20261011', read())),
          [
            'prose of the todos chapter',
            'an idea',
            'a line of a sub-chapter',
            'a note says what it is',
          ]);

      // The switch on: the chapter of the notes holds the unmarked lines, and
      // so do its sub-chapters. Prose elsewhere is read and shown nowhere.
      expect(
          texts(provider.getNotes('20261011',
              read(notes: r'^#{1,2}\s+.*Notes?', only: true))),
          ['an idea', 'a line of a sub-chapter', 'a note says what it is']);

      // A note that says what it is stays a note, chapter or none. The
      // chapter may itself be a sub-chapter, when the pattern says so.
      expect(
          texts(provider.getNotes('20261011',
              read(notes: r'^#+\s+.*Ideas?', only: true))),
          ['a line of a sub-chapter', 'a note says what it is']);
    });

    test('reads a day again once the rules of the notes change', () async {
      daily('20261011')
          .writeAsStringSync('# Logs\n- 08:10 run\n\n# Notes\nidea');
      await provider.ensureDailyFileLoaded('20261011');

      final inChapter = read(notes: r'^# Nothing', only: true);
      expect(texts(provider.getNotes('20261011', inChapter)), isEmpty);
      // The same day, the switch back off: the memoised answer no longer
      // holds, and the note of the Notes chapter is a note again.
      expect(texts(provider.getNotes('20261011', read())), ['idea']);
    });
  });
  group('DailyFileProvider.getCalendarEvents', () {
    test('puts the events with no time above the timed ones', () async {
      daily('20261011').writeAsStringSync('# Events\n'
          '- @10:00 dentist\n- @ birthday\n- @09:00 standup\n');
      await provider.ensureDailyFileLoaded('20261011');

      final events = provider.getCalendarEvents('20261011');

      expect(events.map((e) => e.title),
          ['birthday', 'standup', 'dentist']);
    });

    test('events sharing an hour keep the order the day has them in', () async {
      daily('20261011').writeAsStringSync('# Events\n'
          '- @10:00 first\n- @ one\n- @10:00 second\n- @ two\n');
      await provider.ensureDailyFileLoaded('20261011');

      expect(provider.getCalendarEvents('20261011').map((e) => e.title),
          ['one', 'two', 'first', 'second']);
    });
  });

  group('DailyFileProvider.setTodoDone', () {
    test('taps on several todos of a day all land', () async {
      daily('20261011').writeAsStringSync(
          List.generate(6, (i) => '- [ ] task $i').join('\n'));
      await provider.ensureDailyFileLoaded('20261011');
      final tasks = provider.getTasks('20261011');

      // Not awaited one by one: taps arrive while the first write runs.
      await Future.wait(
          [for (final task in tasks) provider.setTodoDone('20261011', task, true)]);

      expect(daily('20261011').readAsStringSync(),
          List.generate(6, (i) => '- [x] task $i').join('\n'));
    });

    test('checks the todo in the file', () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] a\n- [ ] b');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011')[1];

      await provider.setTodoDone('20261011', task, true);

      expect(daily('20261011').readAsStringSync(), '# Todos\n- [ ] a\n- [x] b');
      expect(provider.getTasks('20261011')[1].isCompleted, isTrue);
    });
  });
  group('DailyFileProvider carry over', () {
    test('a copy leaves the todos in their day', () async {
      daily('20261009').writeAsStringSync('# Todos\n- [ ] a');

      await provider.refillTodos(
        '20261011',
        {
          '20261009': const [
            TaskItem(text: 'a', isCompleted: false),
          ],
        },
        template: template,
        todoHeaderRegex: todoHeader,
        carryOver: CarryOver.copy,
      );

      expect(daily('20261011').readAsStringSync(), '# Todos\n\n- [ ] a');
      expect(daily('20261009').readAsStringSync(), '# Todos\n- [ ] a');
    });

    test('a copy and a hide leaves the todo behind, put aside', () async {
      daily('20261009').writeAsStringSync('# Todos\n- [ ] a\n'
          '    what was written under it\n');
      await provider.ensureDailyFileLoaded('20261009');

      await provider.refillTodos(
        '20261011',
        {'20261009': provider.getTasks('20261009')},
        template: template,
        todoHeaderRegex: todoHeader,
        carryOver: CarryOver.copyAndHide,
      );

      // The todo arrived where it was asked for, description and all ...
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n\n- [ ] a\n    what was written under it');
      // ... and its day keeps the lines it was written on, behind the mark
      // that spends the day's sight on them and nothing else.
      expect(daily('20261009').readAsStringSync(), '# Todos\n'
          '>> - [ ] a\n    what was written under it\n');
      // Which is why the day no longer has it: nothing to carry over again,
      // no count, no dot on the calendar.
      expect(MarkdownParser.parseTasks(daily('20261009').readAsStringSync()),
          isEmpty);
    });

    test('a description travels with its todo', () async {
      daily('20261009').writeAsStringSync('# Todos\n- [ ] book the train\n'
          '    the 08:15 from platform 3\n');
      daily('20261010').writeAsStringSync('# Todos\n- [ ] run\n    6 km\n\n'
          '    faster than last week\n');
      await provider.ensureDailyFileLoaded('20261009');
      await provider.ensureDailyFileLoaded('20261010');

      await provider.refillTodos(
        '20261011',
        {
          '20261009': provider.getTasks('20261009'),
          '20261010': provider.getTasks('20261010'),
        },
        template: template,
        todoHeaderRegex: todoHeader,
      );

      // Written back the way it was read, its second paragraph and all —
      // an empty line around a description is a separator, not a paragraph.
      expect(
          daily('20261011').readAsStringSync(),
          '# Todos\n\n- [ ] book the train\n    the 08:15 from platform 3\n'
          '- [ ] run\n    6 km\n\n    faster than last week');
      expect(daily('20261009').readAsStringSync(), '# Todos\n');
      expect(daily('20261010').readAsStringSync(), '# Todos\n');
    });

    test('finds the latest earlier day with undone todos', () async {
      daily('20261008').writeAsStringSync('- [ ] old');
      daily('20261009').writeAsStringSync('- [x] all done');
      daily('20261011').writeAsStringSync('- [ ] today');
      await provider.loadDailyFiles();

      final latest = provider.latestUndoneBefore('20261011');
      expect(latest?.date, '20261008');
      expect(latest?.todos.map((t) => t.text), ['old']);
      expect(provider.latestUndoneBefore('20261008'), isNull);
    });

    test('counts a todo the day put aside as none at all', () async {
      daily('20261009').writeAsStringSync(
          '- [ ] shown\n> - [ ] hidden\n>> - [ ] hidden with its body\n'
          '    the body\n');
      daily('20261010')
          .writeAsStringSync('> - [ ] nothing but a hidden todo\n');
      await provider.loadDailyFiles();

      expect(provider.getTasks('20261009').map((t) => t.text), ['shown']);
      expect(provider.getUndoneTodoCount('20261009'), 1);
      // A day whose only todo stands behind a mark holds no todo: no count,
      // no dot on the calendar, no one to carry over.
      expect(provider.hasUndoneTodos('20261010'), isFalse);
      expect(provider.hasTodos('20261010'), isFalse);
      expect(provider.getUndoneTodoCount('20261010'), 0);
      expect(provider.latestUndoneBefore('20261011')?.date, '20261009');
    });
  });

  group('the writes of a todo menu', () {
    test('the signs of a todo are written, and the day is otherwise its own',
        () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] a\n    its note\n'
          '- [x] b\n\n# Notes\n- idea\n');
      await provider.ensureDailyFileLoaded('20261011');
      final tasks = provider.getTasks('20261011');

      expect(
          await provider.setTodoMarks('20261011', tasks.first, {
            TodoMark.important,
          }),
          isTrue);
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n- [ ] ! a\n    its note\n- [x] b\n\n# Notes\n- idea\n');
      // Read back the way a row reads the day: a screen learns what its tap did
      // from the file, not from what it asked for.
      expect(provider.getTasks('20261011').first.marks, {TodoMark.important});

      // A sign put on a todo the day is done with keeps the tick where it was.
      expect(
          await provider.setTodoMarks('20261011', tasks.last, {
            TodoMark.working,
          }),
          isTrue);
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n- [ ] ! a\n    its note\n- [x] _ b\n\n# Notes\n- idea\n');
    });

    test('the whole group is written, so one order stands in the day',
        () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] ?_ a\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').single;

      // Asked for by a row that reads `?_` as waiting and is asked to matter:
      // importance joins the state, and the sign that made the line claim two
      // states goes, because nothing can account for it now.
      expect(
          await provider.setTodoMarks('20261011', task, {
            TodoMark.important,
            TodoMark.parked,
          }),
          isTrue);
      expect(daily('20261011').readAsStringSync(), '# Todos\n- [ ] !? a\n');
    });

    test('a todo the folder carried away is marked nowhere', () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] a\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').single;
      daily('20261011')
          .writeAsStringSync('# Todos\n- [ ] written by another\n');

      expect(await provider.setTodoMarks('20261011', task, {TodoMark.important}),
          isFalse);
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n- [ ] written by another\n');
    });

    test('hiding takes the todo out of the day, and undo puts it back',
        () async {
      daily('20261011')
          .writeAsStringSync('# Todos\n- [ ] a\n    its note\n- [ ] b\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').first;

      expect(await provider.hideTodo('20261011', task), isTrue);
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n>> - [ ] a\n    its note\n- [ ] b\n');
      expect(provider.getTasks('20261011').map((t) => t.text), ['b']);

      expect(await provider.showTodoAgain('20261011', task), isTrue);
      expect(
          daily('20261011').readAsStringSync(), '# Todos\n- [ ] a\n    its note\n- [ ] b\n');
      expect(provider.getTasks('20261011').map((t) => t.text), ['a', 'b']);
    });

    test('a todo the folder carried away is hidden nowhere', () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] a\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').single;
      // The row on the screen outlived its line.
      daily('20261011').writeAsStringSync('# Todos\n- [ ] written by another\n');

      expect(await provider.hideTodo('20261011', task), isFalse);
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n- [ ] written by another\n');
    });

    test('postponing writes both days: the todo there, its note here',
        () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] Call the plumber\n'
          '    ask for the morning\n- [ ] Buy milk\n');
      daily('20261018')
          .writeAsStringSync('# Todos\n- [ ] Later thing\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').first;

      expect(
          await provider.postponeTodo('20261011', task, '20261018',
              template: template, todoHeaderRegex: todoHeader),
          TodoMove.moved);

      // The body went with the todo rather than being left under a todo this
      // day no longer has.
      expect(
          daily('20261018').readAsStringSync(),
          '# Todos\n- [ ] Later thing\n- [ ] Call the plumber\n'
          '    ask for the morning');
      expect(
          daily('20261011').readAsStringSync(),
          '# Todos\n>> moved to 18.10.2026 - [ ] Call the plumber\n'
          '- [ ] Buy milk\n');
      // The todo is the other day's now: this one has it neither to carry
      // over nor to count.
      expect(provider.getTasks('20261011').map((t) => t.text), ['Buy milk']);
      expect(provider.getTasks('20261018').map((t) => t.text),
          ['Later thing', 'Call the plumber']);
    });

    test('postponing into a day with no file writes it from the template',
        () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] Call the plumber\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').single;

      expect(
          await provider.postponeTodo('20261011', task, '20261018',
              template: template, todoHeaderRegex: todoHeader),
          TodoMove.moved);

      expect(daily('20261018').readAsStringSync(),
          '# Todos\n\n- [ ] Call the plumber');
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n>> moved to 18.10.2026 - [ ] Call the plumber\n');
    });

    test('a todo the folder carried away is postponed nowhere', () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] a\n');
      daily('20261018').writeAsStringSync('# Todos\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').single;
      daily('20261011').writeAsStringSync('# Todos\n- [ ] written by another\n');

      expect(
          await provider.postponeTodo('20261011', task, '20261018',
              template: template, todoHeaderRegex: todoHeader),
          TodoMove.notThere);
      // Neither day was opened for the question, so neither was left holding
      // a todo it was never given.
      expect(daily('20261018').readAsStringSync(), '# Todos\n');
      expect(daily('20261011').readAsStringSync(),
          '# Todos\n- [ ] written by another\n');
    });

    test('a todo stays home when the day it was sent to cannot be written',
        () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] a\n');
      // A directory where the target file should go: every write fails.
      Directory('${tempDir.path}/Org/dailies/20261018.md').createSync();
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').single;

      await expectLater(
          provider.postponeTodo('20261011', task, '20261018',
              template: template, todoHeaderRegex: todoHeader),
          throwsA(anything));
      // The todo is where it was, with no note saying it went anywhere: a
      // todo taken out first and not written second is a todo lost.
      expect(daily('20261011').readAsStringSync(), '# Todos\n- [ ] a\n');
    });

    test('undoing a postponement gives both days what they had', () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] Call the plumber\n'
          '    ask for the morning\n- [ ] Buy milk\n');
      daily('20261018')
          .writeAsStringSync('# Todos\n- [ ] Later thing\n');
      await provider.ensureDailyFileLoaded('20261011');
      final task = provider.getTasks('20261011').first;
      await provider.postponeTodo('20261011', task, '20261018',
          template: template, todoHeaderRegex: todoHeader);

      expect(
          await provider.undoPostpone('20261011', task, '20261018'), isTrue);

      expect(daily('20261011').readAsStringSync(),
          '# Todos\n- [ ] Call the plumber\n    ask for the morning\n'
          '- [ ] Buy milk\n');
      expect(daily('20261018').readAsStringSync(), '# Todos\n- [ ] Later thing');
    });

    test('an undo too late to find its note changes no file', () async {
      daily('20261011').writeAsStringSync('# Todos\n- [ ] a\n');
      daily('20261018').writeAsStringSync('# Todos\n- [ ] a\n');
      final task = MarkdownParser.parseTasks('# Todos\n- [ ] a\n').single;

      // Whoever reads the day first decides: unless the note is still there
      // to take back, nothing is taken out of the other day either.
      expect(
          await provider.undoPostpone('20261011', task, '20261018'), isFalse);
      expect(daily('20261011').readAsStringSync(), '# Todos\n- [ ] a\n');
      expect(daily('20261018').readAsStringSync(), '# Todos\n- [ ] a\n');
    });
  });

  group('giving a day a todo from the pile', () {
    test('a day that does not exist yet is written from the template',
        () async {
      await provider.addTodo(
        '20261018',
        const TaskItem(text: 'Call the plumber', isCompleted: false),
        template: template,
        todoHeaderRegex: todoHeader,
      );

      expect(daily('20261018').readAsStringSync(),
          '# Todos\n\n- [ ] Call the plumber');
    });

    test('the todo arrives among the day\'s own, with what it holds', () async {
      daily('20261018')
          .writeAsStringSync('# Todos\n- [ ] Later thing\n\n## Notes\n');

      await provider.addTodo(
        '20261018',
        const TaskItem(
            text: 'Call the plumber',
            isCompleted: false,
            description: 'ask for the morning'),
        template: template,
        todoHeaderRegex: todoHeader,
      );

      // The description travels and takes the day's own indentation: the pile
      // writes bodies at four spaces because that is what it has, and the day
      // has rules of its own about what is under a todo.
      expect(daily('20261018').readAsStringSync(),
          '# Todos\n- [ ] Later thing\n- [ ] Call the plumber\n'
          '    ask for the morning\n\n## Notes\n');
    });

    test('a todo already ticked off arrives ticked off', () async {
      await provider.addTodo(
        '20261018',
        const TaskItem(text: 'Booked the train', isCompleted: true),
        template: template,
        todoHeaderRegex: todoHeader,
      );

      expect(daily('20261018').readAsStringSync(),
          '# Todos\n\n- [x] Booked the train');
    });

    test('taking the todo back leaves the day as it was', () async {
      daily('20261018').writeAsStringSync('# Todos\n- [ ] Later thing\n');
      final before = daily('20261018').readAsStringSync();

      await provider.addTodo(
        '20261018',
        const TaskItem(
            text: 'Call the plumber',
            isCompleted: false,
            description: 'ask for the morning'),
        template: template,
        todoHeaderRegex: todoHeader,
      );
      expect(daily('20261018').readAsStringSync(), isNot(before));

      expect(await provider.takeTodoOut('20261018', 'Call the plumber'),
          isTrue);
      // The description went with the todo it belonged to, rather than being
      // left behind as prose of the day. What the day loses besides the todo is
      // its last newline: a write that appends leaves a file ending on its last
      // line, as a carried todo leaves every day it touches.
      expect(daily('20261018').readAsStringSync(), before.trimRight());

      // The Undo pressed again, on a day that has no such todo.
      expect(await provider.takeTodoOut('20261018', 'Call the plumber'),
          isFalse);
      expect(daily('20261018').readAsStringSync(), before.trimRight());
    });

    test('a day that lost its todos chapter is grown one', () async {
      final shape = DayShape(template: planetxtDailyTemplate, patterns: {
        DayChapter.events: FolderDefaults.eventHeaderRegex,
        DayChapter.todos: FolderDefaults.todoHeaderRegex,
        DayChapter.logs: FolderDefaults.logHeaderRegex,
        DayChapter.notes: FolderDefaults.notesHeaderRegex,
      });
      daily('20261018').writeAsStringSync('# 🗒️ Notes\nprose of the day\n');

      await provider.addTodo(
        '20261018',
        const TaskItem(text: 'Call the plumber', isCompleted: false),
        template: planetxtDailyTemplate,
        todoHeaderRegex: FolderDefaults.todoHeaderRegex,
        shape: shape,
      );

      // The line the pile wrote lands in a chapter the day's readers find,
      // which is the whole reason a scheduled todo is not simply the file's
      // last line.
      expect(daily('20261018').readAsStringSync(), contains('# ✅ Todos\n'
          '- [ ] Call the plumber'));
    });
  });
}
