import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'runner_tools.dart';

const dayText = '''
# 📅 Events

- @09:30 Team standup
  Two paragraphs.

  Goes on.
- @ Birthday of Sam
- @14:00 Dentist

# ✅ Todos

- [ ] Buy milk
  Skimmed, salted
- [x] Pay rent
- [ ] Write the weekly report

# 📝 Logs

- ! Called the council
Some plain prose in the logs chapter

# 🗒️ Notes

- & Ring Alice tomorrow
- Buy gifts
''';

/// A line "outside every chapter of its own", for the scoped-notes
/// test. It stands at a level of its own: a `## Someday` written under
/// `# 🗒️ Notes` would be inside it, and its line a note rightly.
const strayText = '''
$dayText

# Someday

Just a stray line
''';

late Directory temp;
late String root;
late String configPath;

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_agenda');
    root = temp.path;
    configPath = '${temp.path}/planetxt-cli.json';
    File(configPath).writeAsStringSync(jsonEncode({'root': root}));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  /// Puts [text] at the daily file named [name] under the root.
  File writeDay(String text, {String name = '20261214.md'}) {
    final file = File('$root/dailies/$name');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
    return file;
  }

  /// Runs `agenda` for the fixed day of the fixture.
  Future<(int?, List<String>)> agenda(List<String> extra) => runCli([
        'agenda',
        '--config',
        configPath,
        '--date',
        '2026-12-14',
        ...extra,
      ]);

  test('a whole day stands under the headings of the day view', () async {
    writeDay(dayText);
    final (code, lines) = await agenda([]);
    expect(code, 0);
    expect(headingsOf(lines), ['Events', 'Tasks', 'Logs', 'Notes']);
  });

  test('events keep their hour, all-day events their gap', () async {
    writeDay(dayText);
    final (_, lines) = await agenda([]);
    expect(sectionOf(lines, 'Events'), [
      '       Birthday of Sam',
      '09:30 Team standup',
      '  Two paragraphs.',
      '',
      '  Goes on.',
      '14:00 Dentist',
    ]);
  });

  test('todos keep their boxes, the done ones stay hidden', () async {
    writeDay(dayText);
    final (_, lines) = await agenda([]);
    expect(sectionOf(lines, 'Tasks'), [
      '[ ] Buy milk',
      '  Skimmed, salted',
      '[ ] Write the weekly report',
    ]);
  });

  test('--show-done-todos lists the checked todos too', () async {
    writeDay(dayText);
    final (_, lines) = await agenda(['--show-done-todos']);
    expect(sectionOf(lines, 'Tasks'), contains('[x] Pay rent'));
  });

  test('a line the day put aside is printed nowhere', () async {
    writeDay('''$dayText

> - [ ] a todo behind a mark
>> - [ ] one behind two, with its body
    the body
> - @16:00 an event behind a mark
> - ! a log behind a mark
> - & a note behind a mark
> Churchill said it
''');
    final (_, lines) = await agenda(['--show-done-todos']);
    // Every part holds its own lines and none of the day's comments — which
    // is why `agenda` needs to know nothing about the mark at all.
    expect(lines.join('\n'), isNot(contains('behind a mark')));
    expect(lines.join('\n'), isNot(contains('the body')));
    // Prose behind a mark is a quotation, which the day shows as it always
    // did: a line of prose that carries its mark into the text.
    expect(sectionOf(lines, 'Notes'), contains('- > Churchill said it'));
  });

  test('a log and a note stand plainly, markers left out', () async {
    writeDay(dayText);
    final (_, lines) = await agenda([]);
    expect(sectionOf(lines, 'Logs'), [
      '- Called the council',
      '- Some plain prose in the logs chapter',
    ]);
    expect(sectionOf(lines, 'Notes'), [
      '- Ring Alice tomorrow',
      '- Buy gifts',
    ]);
  });

  test('a part flag picks its part alone', () async {
    writeDay(dayText);
    final (_, lines) = await agenda(['--todos']);
    expect(headingsOf(lines), ['Tasks']);
    expect(sectionOf(lines, 'Tasks'), isNotEmpty);
  });

  test('part flags keep the order they were given in', () async {
    writeDay(dayText);
    final (_, lines) = await agenda(['--notes', '--events']);
    expect(headingsOf(lines), ['Notes', 'Events']);
  });

  test('an empty chapter stands empty under its heading', () async {
    writeDay('# ✅ Todos\n\n- [ ] Only this\n');
    final (_, lines) = await agenda([]);
    expect(headingsOf(lines), ['Events', 'Tasks', 'Logs', 'Notes']);
    expect(sectionOf(lines, 'Events'), isEmpty);
    expect(sectionOf(lines, 'Notes'), isEmpty);
    expect(sectionOf(lines, 'Tasks'), ['[ ] Only this']);
  });

  test('--date counts days from today', () async {
    final now = DateTime.now();
    final key = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
    writeDay(dayText, name: '$key.md');
    final (code, lines) =
        await runCli(['agenda', '--config', configPath, '--date', '0']);
    expect(code, 0);
    expect(headingsOf(lines), ['Events', 'Tasks', 'Logs', 'Notes']);
  });

  test('a missing day fails with code 1 and says where it looked',
      () async {
    final (code, lines) = await agenda([]);
    expect(code, 1);
    final said = lines.join('\n');
    expect(said, contains('2026-12-14'));
    expect(said, contains('20261214.md'));
  });

  test('--force on a missing day is silence and success', () async {
    final (code, lines) = await agenda(['--force']);
    expect(code, 0);
    expect(lines, isEmpty);
  });

  test('a root nowhere named stops every part of the day', () async {
    File(configPath).writeAsStringSync('{}');
    final (code, lines) = await agenda([]);
    expect(code, 2);
    expect(lines.join('\n'), contains('no root folder'));
  });

  test('--root overrides the config file', () async {
    final other = Directory('${temp.path}/other')..createSync();
    File('${other.path}/dailies/20261214.md')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(dayText);
    final (code, lines) = await agenda(['--root', other.path]);
    expect(code, 0);
    expect(sectionOf(lines, 'Notes'), contains('- Buy gifts'));
  });

  test('the template of the config names the day\'s file', () async {
    File(configPath).writeAsStringSync(jsonEncode(
        {'root': root, 'dailyFileNameTemplate': 'YYYY/MM/DD'}));
    writeDay(dayText, name: '2026/12/14.md');
    final (code, lines) = await agenda([]);
    expect(code, 0);
    expect(sectionOf(lines, 'Notes'), contains('- Buy gifts'));
  });

  test('the dailies folder of the config is where the day lives', () async {
    File(configPath).writeAsStringSync(
        jsonEncode({'root': root, 'dailiesFolder': 'notes/Dailies'}));
    File('$root/notes/Dailies/20261214.md')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(dayText);
    final (code, lines) = await agenda([]);
    expect(code, 0);
    expect(sectionOf(lines, 'Notes'), contains('- Buy gifts'));
  });

  test('an unusable template is refused, not guessed around', () async {
    File(configPath).writeAsStringSync(
        jsonEncode({'root': root, 'dailyFileNameTemplate': 'YYYY'}));
    writeDay(dayText);
    final (code, lines) = await agenda([]);
    expect(code, 2);
    expect(lines.join('\n'), contains('names no'));
  });

  test('notes kept to their chapter hide the prose outside it', () async {
    writeDay(strayText);
    final (_, unscoped) = await agenda([]);
    expect(sectionOf(unscoped, 'Notes'), contains('- Just a stray line'));

    File(configPath).writeAsStringSync(jsonEncode(
        {'root': root, 'notesOnlyInNotesChapter': true}));
    final (_, scoped) = await agenda([]);
    expect(sectionOf(scoped, 'Notes'), isNot(contains('- Just a stray line')));
  });

  test('the log chapter of the config is the one that counts', () async {
    writeDay('# ✅ Journal\n\n- Wrote the report\n');
    final (code, lines) = await agenda([]);
    expect(code, 0);
    expect(sectionOf(lines, 'Logs'), contains('- Wrote the report'));
  });

  test('reading the day leaves the file as it was', () async {
    final file = writeDay(dayText);
    await agenda(['--show-done-todos', '--notes', '--logs']);
    expect(file.readAsStringSync(), dayText);
  });
}
