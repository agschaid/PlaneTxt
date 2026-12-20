import 'package:test/test.dart';

import 'package:planetxt_core/planetxt_core.dart';

/// The group of signs a todo carries between its checkbox and its words, and
/// everything that has to survive one trip through a writer with them on.
///
/// The shape is `<space><signs><space>`: the space is what every other reader
/// of the file needs in order to see a task at all, so the signs stand after
/// it and never inside the box.
void main() {
  /// The signs as they are written, which state the line says it is in, and
  /// what the day takes to be its words.
  String said(String line) {
    final tasks = MarkdownParser.parseTasks(line);
    if (tasks.isEmpty) return 'no todo';
    final task = tasks.single;
    final posture = task.posture == null ? '-' : task.posture!.name;
    return '[${TodoMark.write(task.marks)}] $posture "${task.text}"';
  }

  group('reading the group', () {
    test('the three meanings, singly and together', () {
      expect(said('- [ ] ! is important'), '[!] - "is important"');
      expect(said('- [ ] !_ is a group and working'),
          '[!_] working "is a group and working"');
      expect(said('- [ ] ! _ is only important'), '[!] - "_ is only important"');
    });

    test('the words are the words, with nothing taken off the front', () {
      // Every writer finds its todo by what the todo says, so a sign left in
      // the text would make each of them miss the line it came for.
      final task =
          MarkdownParser.parseTasks('- [ ] ?! Call the plumber').single;
      expect(task.text, 'Call the plumber');
      expect(task.marks, {TodoMark.important, TodoMark.parked});
      expect(task.isImportant, isTrue);
      // And one space inside the group ends it, so what follows is words.
      expect(
          MarkdownParser.parseTasks('- [ ] ? ! Call the plumber').single.text,
          '! Call the plumber');
    });

    test('a sign written twice, or in another order, means the same once', () {
      expect(said('- [ ] ?? doubled'), '[?] parked "doubled"');
      expect(said('- [ ] _? both at once'), '[?_] parked "both at once"');
    });

    test('waiting beats being in hand', () {
      // A line that claims both cannot be both, and the quieter of the two
      // answers asks nothing of a day. Important is no answer here at all: it
      // is said alongside a state, not instead of one.
      expect(TodoMark.posture({TodoMark.working, TodoMark.parked}),
          TodoMark.parked);
      expect(TodoMark.posture({TodoMark.parked, TodoMark.working}),
          TodoMark.parked);
      expect(TodoMark.posture({TodoMark.working}), TodoMark.working);
      expect(TodoMark.posture({TodoMark.important}), isNull);
      expect(TodoMark.posture({}), isNull);
    });

    test('words that begin with a sign are words', () {
      // No space after the sign, or nothing after it at all: either way the
      // line says what it says and is no marked todo.
      expect(said('- [ ] !important thing'), '[] - "!important thing"');
      expect(said('- [ ] !'), '[] - "!"');
      expect(said('- [ ] !_'), '[] - "!_"');
      expect(said('- [ ] _no space'), '[] - "_no space"');
    });

    test('the spelling someone types in a hurry still shows a todo', () {
      // `- [ ]!x` is one key away from `- [ ] ! x`. The signs take the missing
      // space themselves rather than the line vanishing from the day, which is
      // what an unreadable mark would otherwise do to a synced folder.
      expect(said('- [ ]!_ abutting'), '[!_] working "abutting"');
      expect(MarkdownParser.isTodoLine('- [ ]!_ abutting'), isTrue);
    });

    test('a marked todo keeps the block under it and its place in the file',
        () {
      const day = '''
# Todos
- [ ] ! Call the plumber
  waiting for Ana
- [ ] Buy milk

# Notes
- a note
''';
      final tasks = MarkdownParser.parseTasks(day);
      expect(tasks.map((t) => t.text), ['Call the plumber', 'Buy milk']);
      expect(tasks.first.description, 'waiting for Ana');
      expect(tasks.first.line, 1);
      expect(tasks.last.line, 3);
    });

    test('a ticked todo keeps its signs, and is still a ticked todo', () {
      expect(said('- [x] ? finished while parked'),
          '[?] parked "finished while parked"');
      expect(MarkdownParser.isDoneTodoLine('- [x] ? finished'), isTrue);
    });

    test('a marked todo put aside is no todo of the day, signs and all', () {
      // The `>` is looked through before the line is read, so the signs travel
      // behind the marks unchanged and come back with the line.
      expect(MarkdownParser.parseTasks('# Todos\n>> - [ ] ! Call the plumber'),
          isEmpty);
      expect(MarkdownParser.isSetAsideItemLine('>> - [ ] ! x'), isTrue);
    });
  });

  group('writing the group', () {
    const line = '- [ ] Call the plumber';
    final todo = MarkdownParser.parseTasks(line).single;
    const day = '''
# Todos
- [ ] Call the plumber
- [ ] Buy milk

# Notes
- a note
''';

    test('a sign goes on, and the day is otherwise as it was', () {
      expect(
        DailyContentHelper.setTodoMarks(day, todo, {TodoMark.important}),
        '''
# Todos
- [ ] ! Call the plumber
- [ ] Buy milk

# Notes
- a note
''',
      );
    });

    test('the whole group is written, in the order the app writes in', () {
      // Hand-written in the other order, and the tap that follows sorts it
      // out rather than leaving a sign nobody could account for.
      expect(
        DailyContentHelper.setTodoMarks(
            '- [ ] ?_ Call the plumber', todo, {
          TodoMark.important,
          TodoMark.working,
        }),
        '- [ ] !_ Call the plumber',
      );
      expect(TodoMark.write(TodoMark.values.toSet()), '!?_');
    });

    test('the last sign off leaves an ordinary todo behind', () {
      const marked = '- [ ] !_ Call the plumber';
      final both = DailyContentHelper.setTodoMarks(
          marked, todo, {TodoMark.parked});
      expect(both, '- [ ] ? Call the plumber');
      expect(DailyContentHelper.setTodoMarks(both, todo, {}), line);
    });

    test('a ticked todo takes its sign without losing its tick', () {
      final done = MarkdownParser.parseTasks('- [x] Call the plumber').single;
      final written =
          DailyContentHelper.setTodoMarks('- [x] Call the plumber', done, {
        TodoMark.important,
      });
      expect(written, '- [x] ! Call the plumber');
      expect(MarkdownParser.isDoneTodoLine(written), isTrue);
    });

    test('a todo the day no longer holds leaves the day alone', () {
      final gone = TaskItem(text: 'Not in this day', isCompleted: false);
      expect(DailyContentHelper.setTodoMarks(day, gone, {TodoMark.important}),
          day);
    });

    test('a line of Windows endings keeps them', () {
      expect(
        DailyContentHelper.setTodoMarks(
            '- [ ] Call the plumber\r\n- [ ] Buy milk\r\n',
            todo,
            {TodoMark.parked}),
        '- [ ] ? Call the plumber\r\n- [ ] Buy milk\r\n',
      );
    });
  });

  group('the marks of a todo a day moves about', () {
    const marked = '- [ ] ! Call the plumber';
    const day = '''
# Todos
$marked
  waiting for Ana

# Notes
- a note
''';
    // Read from the day itself, as a row is: a writer falls back to the todo's
    // line in the file, and a hand-built todo knows nothing of it.
    final todo = MarkdownParser.parseTasks(day).single;

    test('a tick keeps what the line said about itself', () {
      // The box is all `setTodoDone` writes, which is what lets a tap and the
      // tap back restore the row exactly.
      final ticked = DailyContentHelper.setTodoDone(day, todo, true);
      expect(ticked.split('\n')[1], '- [x] ! Call the plumber');
      expect(
        DailyContentHelper.setTodoDone(ticked, todo, false).split('\n')[1],
        marked,
      );
    });

    test('put aside and taken back, the line is what it was', () {
      final aside = DailyContentHelper.hideTodo(day, todo);
      expect(aside.split('\n')[1], '>> - [ ] ! Call the plumber');
      expect(DailyContentHelper.showTodoAgain(aside, todo), day);
    });

    test('the end of the day takes a marked todo as it takes any other', () {
      expect(
        DailyContentHelper.hideUndoneTodos(day, ['Call the plumber'])
            .split('\n')[1],
        '>> - [ ] ! Call the plumber',
      );
      expect(DailyContentHelper.removeUndoneTodos(day, ['Call the plumber']),
          isNot(contains('Call the plumber')));
    });

    test('a todo sent to a later day carries its signs there', () {
      expect(MovedTodo.write(marked, '20261228'),
          '>> moved to 28.12.2026 - [ ] ! Call the plumber');
    });

    test('a todo rebuilt from what was parsed keeps them', () {
      // The body travels with the line, as it does for any todo.
      expect(DailyContentHelper.todoBlock(todo),
          '- [ ] ! Call the plumber\n    waiting for Ana');
      final two = TaskItem(
        text: 'Call the plumber',
        isCompleted: false,
        marks: const {TodoMark.important, TodoMark.parked},
        description: 'waiting for Ana',
      );
      expect(DailyContentHelper.todoBlock(two),
          '- [ ] !? Call the plumber\n    waiting for Ana');
    });

    test('an idea made into a todo is one; a marked todo keeps its line', () {
      // The checkbox is what an idea gets; a line that already carries one is
      // left as whoever wrote it wrote it, signs included.
      expect(Backlog.markTodo(marked), marked);
      expect(Backlog.markTodo('- fix the gate'), '- [ ] fix the gate');
    });

    test('a marked todo scheduled from the pile arrives marked', () {
      const pile = '''
- [ ] ! Call the plumber
  waiting for Ana

- just a thought
''';
      final todo = Backlog.todoFor(pile, Backlog.read(pile).todos.single)!;
      expect(todo.text, 'Call the plumber');
      expect(todo.marks, {TodoMark.important});
      expect(todo.description, 'waiting for Ana');
      // And the day it is written into says the same of it.
      expect(DailyContentHelper.todoBlock(todo),
          '- [ ] ! Call the plumber\n    waiting for Ana');
    });
  });
}
