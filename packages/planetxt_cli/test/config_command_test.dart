import 'dart:convert';
import 'dart:io';

import 'package:planetxt_cli/src/config.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

import 'runner_tools.dart';

late Directory temp;
late String root;

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_check');
    root = '${temp.path}/Org';
    Directory(root).createSync();
  });
  tearDown(() => temp.deleteSync(recursive: true));

  void folderKeeps(String template) => File('$root/planetxt/templates/daily.md')
    ..createSync(recursive: true)
    ..writeAsStringSync(template);

  void folderSpeaks(Map<String, Object?> json) =>
      File('$root/planetxt/conf.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(json));

  Future<(int?, List<String>)> check() =>
      runCli(['config', 'check', '--root', root]);

  /// The one line [said] that speaks of the chapter titled [title], or
  /// null. Those lines stand indented under the header the command opens
  /// with; what a test cares about is which chapter one speaks of.
  String? about(List<String> said, String title) {
    for (final line in said) {
      final words = line.trimLeft();
      if (words.startsWith('$title:')) return words;
    }
    return null;
  }

  File dayHolding(String text) {
    final file = File('$root/dailies/20261214.md')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    return file;
  }

  Future<(int?, List<String>)> append(String part, {List<String>? warnTo}) =>
      runCli(
        ['append', '--root', root, '--date', '2026-12-14', '--$part'],
        readInput: input('Written from the shell'),
        warnTo: warnTo?.add,
      );

  group('a folder whose words add up', () {
    test('is trusted outright, chapter by chapter', () async {
      final (code, said) = await check();
      expect(code, 0);
      expect(said.last, startsWith('All four chapters'));
      for (final title in ['Events', 'Tasks', 'Logs', 'Notes']) {
        expect(about(said, title), startsWith('$title: trusted'),
            reason: 'no word about $title: $said');
      }
    });

    test('including a template that names its chapters its own way', () async {
      folderKeeps('# 📅 Agenda\n\n# ✅ Done today\n\n# 📝 Journal\n\n'
          '# 🗒️ Margins\n');
      folderSpeaks({
        'dailies': {
          'headers': {
            'events': r'^#\s+.*Agenda',
            'todos': r'^#\s+.*Done today',
            'logs': r'^#\s+.*Journal',
            'notes': r'^#\s+.*Margins',
          },
        },
      });
      final (code, said) = await check();
      expect(code, 0);
      expect(about(said, 'Tasks'), contains('"# ✅ Done today" at line 3'));
    });
  });

  group('a folder whose words do not', () {
    test('is answered for every chapter at once, and 3', () async {
      // The template that started all this: chapters buried a level deep.
      folderKeeps('# My day\n\n## Events\n\n## Todos\n');
      final (code, said) = await check();
      expect(code, 3);
      // The buried chapters are named where they stand, so the owner knows
      // which line to lift to the top level.
      expect(about(said, 'Events'),
          allOf(contains('## Events'), contains('line 3')));
      expect(about(said, 'Tasks'),
          allOf(contains('## Todos'), contains('line 5')));
      // And so are the two the template says nothing of at all.
      expect(about(said, 'Logs'), contains('nothing at any depth'));
      expect(about(said, 'Notes'), contains('nothing at any depth'));
      expect(said.last, startsWith('0 of the four'));
    });

    test('a pattern that is no expression is said plainly', () async {
      folderSpeaks({
        'dailies': {
          'headers': {'events': r'^#\s+(Todo'},
        },
      });
      final (code, said) = await check();
      expect(code, 3);
      expect(about(said, 'Events'), contains('no expression'));
      // The other chapters stand on their own, and are still called trusted.
      expect(about(said, 'Tasks'), startsWith('Tasks: trusted'));
    });

    test('a chapter answering to two patterns is said, naming the winner',
        () async {
      folderKeeps('# 🗒️ Notes\n');
      folderSpeaks({
        'dailies': {
          'headers': {
            // One pattern asked twice: the first chapter to ask claims the
            // header, and the other is never written into a day.
            'logs': r'^#\s+.*Notes?',
            'notes': r'^#\s+.*Notes?',
          },
        },
      });
      final (code, said) = await check();
      expect(code, 3);
      expect(about(said, 'Notes'), contains('Logs'));
    });
  });

  group('what a check says is what a write does', () {
    test('a day is grown the chapter the lines asked for, and only it',
        () async {
      folderKeeps('# My day\n\n# ✅ Todos\n');
      final file = dayHolding('- [ ] a loose todo\n');
      final warnings = <String>[];
      final (code, _) = await append('todos', warnTo: warnings);
      // The todos chapter could be trusted, so it was grown and the todo
      // joined it: nothing was written around, so nothing was said about it
      // and the write ends on 0. The blank line and the ending are the
      // insertion's own doing.
      expect(code, 0);
      expect(file.readAsStringSync(), '''- [ ] a loose todo

# ✅ Todos

- [ ] Written from the shell''');
      expect(file.readAsStringSync(), isNot(contains('📅')));
      // A collected word is the plain message; the `warning:` a shell reads
      // is the shell's own sink adding its two cents.
      expect(warnings,
          contains(startsWith('the Tasks chapter was added to the day')));
      // The three chapters this template cannot be trusted about are the
      // folder's business, which `config check` tells in full; this command
      // had no need of them and says nothing of them.
      expect(warnings, hasLength(1));
    });

    test('a chapter it cannot be trusted about stops the write, and says so',
        () async {
      folderKeeps('# My day\n\n# ✅ Todos\n');
      final file = dayHolding('- [ ] a loose todo\n');
      // The very same folder, and a line that wants the Logs chapter the
      // template holds nowhere. The app writes such a line and shows a
      // warning: a person sees the day and the warning together. The shell
      // reads only the code, so nothing was written and 3 says why.
      final (code, said) = await append('logs');
      expect(code, exitCodeUntrustedShape);
      expect(file.readAsStringSync(), '- [ ] a loose todo\n');
      expect(
          said.single,
          allOf(startsWith('the day holds no Logs chapter'),
              contains('config check')));
    });

    test('a day that ends inside a code block is grown nothing, and said so',
        () async {
      final file = dayHolding('```\n- [ ] not a todo\n');
      // A header written past an unclosed fence reads as text, unnoticed by
      // the very reader that means to find a chapter there - and a line
      // written there is text too. The day is left as it was, unclosed
      // fence and all, for its owner to close.
      final (code, said) = await append('todos');
      expect(code, exitCodeUntrustedShape);
      expect(file.readAsStringSync(), '```\n- [ ] not a todo\n');
      expect(
          said.single,
          allOf(startsWith('the day holds no Tasks chapter'),
              contains('code block')));
    });
  });

  group('naming the folder', () {
    test('without a root there is nothing to check', () async {
      final (code, said) = await runCli(['config', 'check']);
      expect(code, 2);
      expect(said.single, contains('no root folder'));
    });

    test('the folder is the one the environment names', () async {
      folderKeeps('# My day\n\n## Todos\n');
      final (code, said) =
          await runCli(['config', 'check'], rootFromEnvironment: root);
      expect(code, 3);
      expect(said.any((line) => line.contains('## Todos')), isTrue);
    });
  });

  group('the day a fresh install means', () {
    test('the shipped template and the shipped patterns agree', () {
      expect(
          DayShape(template: planetxtDailyTemplate, patterns: const {
            DayChapter.events: FolderDefaults.eventHeaderRegex,
            DayChapter.todos: FolderDefaults.todoHeaderRegex,
            DayChapter.logs: FolderDefaults.logHeaderRegex,
            DayChapter.notes: FolderDefaults.notesHeaderRegex,
          }).check().sound,
          isTrue);
    });
  });
}
