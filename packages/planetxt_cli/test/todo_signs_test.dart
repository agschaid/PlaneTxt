import 'dart:io';

import 'package:test/test.dart';

import 'runner_tools.dart';

late Directory temp;
late String root;

/// A day of the shape the app writes, in which four of the five todos say
/// something about themselves in the group of signs a todo carries between its
/// checkbox and its words.
const baseDay = '''# 📅 Events

- @09:30 Standup

# ✅ Todos

- [ ] ! Call the plumber
- [ ] ? Book the dentist
- [ ] _ Fix the gate
- [ ] Buy milk
- [x] ? Water the plants

# 📝 Logs

- ! Called the council

# 🗒️ Notes

- & Ring Alice
''';

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_signs');
    root = temp.path;
  });
  tearDown(() => temp.deleteSync(recursive: true));

  File writeDay([String text = baseDay]) {
    final file = File('$root/dailies/20261214.md');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
    return file;
  }

  Future<(int?, List<String>)> printTodos(List<String> extra) => runCli([
        'agenda',
        '--root',
        root,
        '--date',
        '2026-12-14',
        '--todos',
        ...extra,
      ]);

  test('a day printed says what its todos say', () async {
    writeDay();
    final (code, printed) = await printTodos([]);
    expect(code, 0);
    expect(sectionOf(printed, 'Tasks'), [
      '[ ] ! Call the plumber',
      '[ ] ? Book the dentist',
      '[ ] _ Fix the gate',
      '[ ] Buy milk',
    ]);
  });

  test('a todo that is done keeps its signs when it is shown', () async {
    writeDay();
    final (code, printed) = await printTodos(['--show-done-todos']);
    expect(code, 0);
    expect(sectionOf(printed, 'Tasks').last, '[x] ? Water the plants');
  });

  test('a day printed and read back is the day it was', () async {
    // `agenda --todos | replace --todos` is the pipe someone reaches for to
    // rewrite a chapter. The print is the only copy of the line the second
    // command gets, so a sign the print left out is a sign the day loses.
    final file = writeDay();
    final (_, printed) = await printTodos(['--show-done-todos']);
    final (code, _) = await runCli(
      ['replace', '--root', root, '--date', '2026-12-14', '--todos'],
      readInput: input('${sectionOf(printed, 'Tasks').join('\n')}\n'),
    );
    expect(code, 0);
    expect(file.readAsStringSync(), baseDay);
  });

  test('a mark read from stdin reaches the day intact', () async {
    // The other direction: a day written by hand or by a script.
    final file = writeDay('# ✅ Todos\n\n- [ ] Buy milk\n');
    final (code, _) = await runCli(
      ['replace', '--root', root, '--date', '2026-12-14', '--todos'],
      readInput: input('- [ ] !_ Call the plumber\n'),
    );
    expect(code, 0);
    expect(file.readAsStringSync(), contains('- [ ] !_ Call the plumber'));
  });
}
