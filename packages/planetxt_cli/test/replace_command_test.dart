import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'runner_tools.dart';

late Directory temp;
late String root;
late String configPath;

const baseDay = '''# 📅 Events

- @09:30 Standup

# ✅ Todos

- [ ] Old one
- [ ] Another old one

# 📝 Logs

- ! Called the council

# 🗒️ Notes

- & Ring Alice
''';

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_replace');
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

  Future<(int?, List<String>)> replace(String text, List<String> extra) =>
      runCli([
        'replace',
        '--config',
        configPath,
        '--date',
        '2026-12-14',
        ...extra,
      ], readInput: input(text));

  test('the part holds the new lines and none of the old', () async {
    final file = writeDay();
    final (code, _) = await replace('New one\nAnother', ['--todos']);
    expect(code, 0);
    final written = file.readAsStringSync();
    expect(written, contains('# ✅ Todos\n\n- [ ] New one\n- [ ] Another\n'));
    expect(written, isNot(contains('Old one')));
    // The chapters around it stand untouched.
    expect(written, contains('- @09:30 Standup'));
    expect(written, contains('- ! Called the council'));
    expect(written, contains('- & Ring Alice'));
  });

  test('--clear empties the part and reads nothing', () async {
    final file = writeDay();
    final (code, _) = await replace('never read', ['--todos', '--clear']);
    expect(code, 0);
    final written = file.readAsStringSync();
    expect(written, contains('# ✅ Todos\n\n# 📝 Logs'));
    expect(written, isNot(contains('Old one')));
  });

  test('nothing on stdin, without --clear, is the shell\'s mistake',
      () async {
    final file = writeDay();
    final (code, _) = await replace('', ['--todos']);
    expect(code, isUsage);
    expect(file.readAsStringSync(), baseDay);
  });

  test('exactly one part must be named', () async {
    writeDay();
    expect((await replace('x', [])).$1, isUsage);
    expect((await replace('x', ['--todos', '--notes', '--clear'])).$1,
        isUsage);
  });

  test('a missing day refuses, unless forced to a fresh template', () async {
    final (refused, lines) = await replace('x', ['--todos']);
    expect(refused, 1);
    expect(lines.join('\n'), contains('--force'));
    final (code, _) = await replace('First light', ['--todos', '--force']);
    expect(code, 0);
    final written = File('$root/dailies/20261214.md').readAsStringSync();
    expect(written, contains('# ✅ Todos\n\n- [ ] First light'));
    expect(written, contains('# 🗒️ Notes'));
  });

  test('the replaced day reads back through agenda', () async {
    writeDay();
    await replace('Only this', ['--notes']);
    final (_, lines) = await runCli([
      'agenda',
      '--config',
      configPath,
      '--date',
      '2026-12-14',
      '--notes',
    ]);
    expect(lines, ['Notes', '- Only this']);
  });

  test('replacing the notes with nothing leaves the chapter empty', () async {
    writeDay();
    await replace('', ['--notes', '--clear']);
    final (_, lines) = await runCli([
      'agenda',
      '--config',
      configPath,
      '--date',
      '2026-12-14',
      '--notes',
    ]);
    expect(lines, ['Notes']);
  });
}
