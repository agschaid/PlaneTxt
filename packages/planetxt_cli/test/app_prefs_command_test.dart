import 'dart:convert';
import 'dart:io';

import 'package:planetxt_cli/src/app_prefs.dart';
import 'package:test/test.dart';

import 'runner_tools.dart';

late Directory temp;
late String root;

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_prefs_cmd');
    root = '${temp.path}/Org';
    Directory(root).createSync();
  });
  tearDown(() => temp.deleteSync(recursive: true));

  /// What the desktop app stored: only the root it was told to work in.
  AppPrefs storedApp() => appPrefs({'storage_path': root});

  /// The folder's own words, said in its plain-named config folder.
  void folderSpeaks(Map<String, Object?> json) =>
      File('$root/planetxt/conf.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(json));

  File storedDay(String text) {
    final file = File('$root/notes/Dailies/20261214.md')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    return file;
  }

  test('agenda reads the day where the folder says it lives', () async {
    storedDay('# 🗒️ Notes\n- Buy gifts\n');
    folderSpeaks({
      'dailies': {'folder': 'notes/Dailies'},
    });

    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14'],
      appPrefs: storedApp,
    );

    expect(code, 0);
    expect(sectionOf(lines, 'Notes'), contains('- Buy gifts'));
  });

  test('append writes a missing day from the template the folder keeps',
      () async {
    Directory('$root/notes/Dailies').createSync(recursive: true);
    folderSpeaks({
      'dailies': {
        'folder': 'notes/Dailies',
        // The pattern says what the template's own header says, emoji and
        // all: a folder whose words contradict each other would be written
        // around, not into, and the write would end on 3.
        'headers': {'todos': r'^#\s+.*Things'},
      },
    });
    File('$root/planetxt/templates/daily.md')
      ..createSync(recursive: true)
      ..writeAsStringSync('# 📅 Agenda\n\n# ✅ Things\n\n# 📔 Lines\n');

    final (code, _) = await runCli(
      ['append', '--todos', '--force', '--date', '2026-12-14'],
      readInput: input('- [ ] From the shell\n'),
      appPrefs: storedApp,
    );

    expect(code, 0);
    final written =
        File('$root/notes/Dailies/20261214.md').readAsStringSync();
    expect(written, startsWith('# 📅 Agenda'));
    expect(written, contains('- [ ] From the shell'));
    // The line landed among the folder's own chapters, not at the top.
    expect(written.indexOf('- [ ] From the shell'),
        greaterThan(written.indexOf('# ✅ Things')));
  });

  test('--root overrides the app, and the folder\'s words travel with '
      'the folder', () async {
    storedDay('# 🗒️ Notes\n- Buy gifts\n');
    folderSpeaks({
      'dailies': {'folder': 'notes/Dailies'},
    });

    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14', '--root', '${temp.path}/Else'],
      appPrefs: storedApp,
    );

    // The other root holds no config folder, so its days sit where the
    // silence means them: the default folder.
    expect(code, 1);
    expect(lines.join('\n'), contains('Else/dailies/20261214.md'));
  });

  test('the environment names the root where no flag nor app speaks',
      () async {
    storedDay('# 🗒️ Notes\n- From the cron root\n');
    folderSpeaks({
      'dailies': {'folder': 'notes/Dailies'},
    });

    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14'],
      rootFromEnvironment: root,
    );

    expect(code, 0);
    expect(sectionOf(lines, 'Notes'), contains('- From the cron root'));
  });

  test('--no-app-prefs leaves the stored root unread', () async {
    storedDay('# 🗒️ Notes\n- Buy gifts\n');

    final (code, _) = await runCli(
      ['agenda', '--date', '2026-12-14', '--no-app-prefs'],
      appPrefs: storedApp,
    );

    expect(code, 2);
  });

  test('a stored root the cli cannot use is refused by name', () async {
    final (code, lines) = await runCli(
      ['agenda', '--date', '2026-12-14'],
      appPrefs: () => appPrefs({'storage_path': 7}),
    );

    expect(code, 2);
    expect(lines.join('\n'), contains('storage_path'));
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
