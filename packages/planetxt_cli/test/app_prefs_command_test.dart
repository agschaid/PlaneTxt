import 'dart:convert';
import 'dart:io';

import 'package:planetxt_cli/src/app_prefs.dart';
import 'package:test/test.dart';

import 'runner_tools.dart';

late Directory temp;
late String root;
late String configPath;

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_prefs_cmd');
    root = '${temp.path}/Org';
    configPath = '${temp.path}/planetxt-cli.json';
  });
  tearDown(() => temp.deleteSync(recursive: true));

  /// What the desktop app stored: its root, its custom dailies folder.
  AppPrefs storedApp() => appPrefs({
        'storage_path': root,
        'dailies_path': 'notes/Dailies',
      });

  File storedDay(String text) {
    final file = File('$root/notes/Dailies/20261214.md')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    return file;
  }

  test('agenda reads the day where the app keeps it', () async {
    storedDay('# 🗒️ Notes\n- Buy gifts\n');

    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14'],
      appPrefs: storedApp,
    );

    expect(code, 0);
    expect(sectionOf(lines, 'Notes'), contains('- Buy gifts'));
  });

  test('append writes a missing day from the template the app holds',
      () async {
    Directory('$root/notes/Dailies').createSync(recursive: true);
    final template = '# 📅 Agenda\n\n# ✅ Things\n\n# 📔 Lines\n';

    final (code, _) = await runCli(
      ['append', '--todos', '--force', '--date', '2026-12-14'],
      readInput: input('- [ ] From the shell\n'),
      appPrefs: () => appPrefs({
        'storage_path': root,
        'dailies_path': 'notes/Dailies',
        'daily_template': template,
        'todo_header_regex': r'^#\s+Things',
      }),
    );

    expect(code, 0);
    final written =
        File('$root/notes/Dailies/20261214.md').readAsStringSync();
    expect(written, startsWith('# 📅 Agenda'));
    expect(written, contains('- [ ] From the shell'));
    // The line landed among the app's own chapters, not at the top.
    expect(written.indexOf('- [ ] From the shell'),
        greaterThan(written.indexOf('# ✅ Things')));
  });

  test('--root overrides the app, and only the root', () async {
    storedDay('# 🗒️ Notes\n- Buy gifts\n');

    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14', '--root', '${temp.path}/Else'],
      appPrefs: storedApp,
    );

    // The custom folder stands, under the other root: no file there.
    expect(code, 1);
    expect(lines.join('\n'), contains('Else/notes/Dailies/20261214.md'));
  });

  test('--no-app-prefs leaves the stored settings unread', () async {
    storedDay('# 🗒️ Notes\n- Buy gifts\n');

    final (code, _) = await runCli(
      ['agenda', '--date', '2026-12-14', '--no-app-prefs'],
      appPrefs: storedApp,
    );

    expect(code, 2);
  });

  test('the config file keeps the last word over the app', () async {
    storedDay('# 🗒️ Notes\n- Buy gifts\n');
    final elsewhere = Directory('$root/dailies')
      ..createSync(recursive: true);
    File('${elsewhere.path}/20261214.md')
        .writeAsStringSync('# 🗒️ Notes\n- From the file\n');
    File(configPath).writeAsStringSync(
        jsonEncode({'root': root, 'dailiesFolder': 'dailies'}));

    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14', '--config', configPath],
      appPrefs: storedApp,
    );

    expect(code, 0);
    expect(sectionOf(lines, 'Notes'), contains('- From the file'));
  });

  test('a stored setting the cli cannot use is refused by name', () async {
    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14'],
      appPrefs: () => appPrefs({'dailies_path': '/etc'}),
    );

    expect(code, 2);
    expect(lines.join('\n'), contains('dailies_path'));
  });

  test('a machine where the app stored nothing simply goes on', () async {
    final (code, _) = await runCli(
      ['agenda', '--date', '2026-12-14'],
      appPrefs: () => appPrefs({}),
    );

    // No root anywhere: the same plain complaint as ever.
    expect(code, 2);
  });
}
