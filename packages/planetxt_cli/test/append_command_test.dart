import 'dart:convert';
import 'dart:io';

import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

import 'runner_tools.dart';

late Directory temp;
late String root;
late String configPath;

const baseDay = '''# 📅 Events

- @09:30 Standup

# ✅ Todos

- [ ] Old one

# 📝 Logs

- ! Called the council

# 🗒️ Notes

- & Ring Alice
''';

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_append');
    root = temp.path;
    configPath = '${temp.path}/planetxt-cli.json';
    File(configPath).writeAsStringSync(jsonEncode({'root': root}));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  File writeDay([String text = baseDay]) {
    final file = File('$root/dailies/20261214.md');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
    return file;
  }

  Future<(int?, List<String>)> append(String text, List<String> extra) =>
      runCli([
        'append',
        '--config',
        configPath,
        '--date',
        '2026-12-14',
        ...extra,
      ], readInput: input(text));

  test('a todo joins the others below them', () async {
    final file = writeDay();
    final (code, _) = await append('Buy milk', ['--todos']);
    expect(code, 0);
    expect(file.readAsStringSync(), '''# 📅 Events

- @09:30 Standup

# ✅ Todos

- [ ] Old one
- [ ] Buy milk

# 📝 Logs

- ! Called the council

# 🗒️ Notes

- & Ring Alice
''');
  });

  test('several lines are several todos', () async {
    final file = writeDay();
    await append('one\ntwo', ['--todos']);
    expect(file.readAsStringSync(), contains('- [ ] one\n- [ ] two'));
  });

  test('an indented line keeps company with its todo', () async {
    final file = writeDay();
    await append('Buy milk\n  cold', ['--todos']);
    expect(file.readAsStringSync(),
        contains('- [ ] Buy milk\n    cold\n\n# 📝 Logs'));
  });

  test('a line handed in behind a > is written as it came and shows nowhere',
      () async {
    final file = writeDay();
    final (code, _) =
        await append('> - [ ] Buy milk\n  cold', ['--todos']);
    expect(code, 0);
    // The mark and the box it hides are kept as the shell wrote them, and the
    // line under them is a description like any other: no second mark.
    expect(file.readAsStringSync(),
        contains('- [ ] Old one\n> - [ ] Buy milk\n    cold'));

    final (_, lines) = await runCli([
      'agenda',
      '--config',
      configPath,
      '--date',
      '2026-12-14',
      '--todos',
      '--show-done-todos',
    ]);
    // The day shows the todo it had and not the one it put aside.
    expect(lines, ['Tasks', '[ ] Old one']);
  });

  test('a timed event joins the events chapter and stands in order',
      () async {
    final file = writeDay('''# 📅 Events

- @09:30 Standup
- @14:00 Dentist

# ✅ Todos

- [ ] Old one
''');
    await append('12:15 Lunch', ['--events']);
    expect(file.readAsStringSync(), contains('- @12:15 Lunch'));
    // The day shows its events in the order of the hours, wherever the
    // file keeps them.
    final (_, lines) = await runCli([
      'agenda',
      '--config',
      configPath,
      '--date',
      '2026-12-14',
      '--events',
    ]);
    expect(lines, [
      'Events',
      '09:30 Standup',
      '12:15 Lunch',
      '14:00 Dentist',
    ]);
  });

  test('a log lands in the logs chapter, marked', () async {
    final file = writeDay();
    await append('Fixed the sink', ['--logs']);
    expect(file.readAsStringSync(),
        contains('- ! Called the council\n- ! Fixed the sink'));
  });

  test('no part, or more than one, is the shell\'s mistake', () async {
    writeDay();
    expect((await append('x', [])).$1, isUsage);
    expect((await append('x', ['--todos', '--logs'])).$1, isUsage);
  });

  test('nothing on stdin is refused, and the day stays as it was',
      () async {
    final file = writeDay();
    final (code, _) = await append('  \n', ['--todos']);
    expect(code, isUsage);
    expect(file.readAsStringSync(), baseDay);
  });

  test('a missing day refuses the write, unless forced', () async {
    final (refused, lines) = await append('x', ['--todos']);
    expect(refused, 1);
    expect(lines.join('\n'), contains('--force'));
    final (code, _) = await append('First light', ['--todos', '--force']);
    expect(code, 0);
    final written = File('$root/dailies/20261214.md').readAsStringSync();
    expect(written, contains('# ✅ Todos\n- [ ] First light'));
    // The rest of the template stands too: the fresh day keeps its shape.
    expect(written, contains('# 📅 Events'));
    expect(written, contains('# 🗒️ Notes'));
  });

  test('the written day reads back through agenda', () async {
    writeDay();
    await append('Buy milk\n  cold', ['--todos']);
    final (_, lines) = await runCli([
      'agenda',
      '--config',
      configPath,
      '--date',
      '2026-12-14',
      '--todos',
    ]);
    expect(lines, [
      'Tasks',
      '[ ] Old one',
      '[ ] Buy milk',
      '  cold',
    ]);
  });

  test('CRLF days stay CRLF after the write', () async {
    final file = writeDay(baseDay.replaceAll('\n', '\r\n'));
    await append('Buy milk', ['--todos']);
    final written = file.readAsStringSync();
    expect(written, contains('- [ ] Old one\r\n- [ ] Buy milk'));
    expect(MarkdownParser.splitLines(written).first, '# 📅 Events');
  });
}
