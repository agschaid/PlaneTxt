import 'dart:io';

import 'package:test/test.dart';

import 'runner_tools.dart';

late Directory temp;
late String root;

void main() {
  setUp(() {
    temp = Directory.systemTemp.createTempSync('planetxt_cli_backlog');
    root = temp.path;
  });
  tearDown(() => temp.deleteSync(recursive: true));

  /// The pile where the default puts it: the dailies folder's own file.
  File writePile([String text = '# Inbox\n\nAn idea\n']) {
    final file = File('$root/dailies/backlog.md');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
    return file;
  }

  /// What the folder says about itself, which is where `backlog.file` lives.
  void writeConf(String json) {
    final dir = Directory('$root/.planetxt')..createSync(recursive: true);
    File('${dir.path}/conf.json').writeAsStringSync(json);
  }

  Future<(int?, List<String>)> append(String text) => runCli(
      ['backlog', 'append', '--root', root],
      readInput: input(text));

  Future<(int?, List<String>)> list([List<String> extra = const []]) =>
      runCli(['backlog', 'list', '--root', root, ...extra]);

  group('backlog append', () {
    test('a line joins a pile that is not there yet', () async {
      final (code, _) = await append('Buy milk');
      expect(code, 0);
      // The dailies folder is born on the way: a folder comes by a backlog
      // by the first line being written down, not by a setup step.
      expect(File('$root/dailies/backlog.md').readAsStringSync(),
          'Buy milk\n');
    });

    test('a line joins what the file already held, blanks and all', () async {
      final file = writePile('# Inbox\n\nFirst\n\nSecond\n');
      final (code, _) = await append('Third');
      expect(code, 0);
      expect(file.readAsStringSync(),
          '# Inbox\n\nFirst\n\nSecond\nThird\n');
    });

    test('the file ends where a shell can add to it', () async {
      // The point of the break: `some-command >> backlog.md` and `tee -a`
      // write after the last byte, and a last line without a break of its
      // own would take their line into itself. One thought swallowed into
      // another is what this format exists to avoid.
      final file = writePile('An idea');
      final (code, _) = await append('Another');
      expect(code, 0);
      expect(file.readAsStringSync(), 'An idea\nAnother\n');
      expect(file.readAsStringSync().endsWith('\n'), isTrue);
    });

    test('the blank ends a here-document leaves are not lines', () async {
      final file = writePile('');
      final (code, _) = await append('\n\nKept\n\n');
      expect(code, 0);
      expect(file.readAsStringSync(), 'Kept\n');
    });

    test('a blank left between two thoughts is a line that stays', () async {
      // Only the ends are trimmed: the pile is allowed to breathe, and the
      // rule reads a blank as spacing either way.
      final file = writePile('');
      await append('One\n\nTwo\n');
      expect(file.readAsStringSync(), 'One\n\nTwo\n');
    });

    test('a todo and the lines under it are kept as they were written',
        () async {
      // Nothing here interprets a line: a shell that means a todo writes
      // `- [ ]`, and the pile's rule takes that and what is indented under
      // it as one todo.
      final file = writePile('');
      await append('- [ ] Fix the gate\n  the west one, before Friday');
      expect(file.readAsStringSync(),
          '- [ ] Fix the gate\n  the west one, before Friday\n');
    });

    test('nothing handed in is the shell\'s own mistake', () async {
      writePile();
      final (code, printed) = await append('   \n\n');
      expect(code, isUsage);
      expect(printed.join(' '), contains('stdin'));
    });

    test('a folder with no root says which is missing', () async {
      final (code, printed) = await runCli(['backlog', 'append'],
          readInput: input('Buy milk'));
      expect(code, 2);
      expect(printed.join(' '), contains('root'));
    });

    test('the folder\'s own word says which file the pile is', () async {
      writeConf('{"backlog": {"file": "Inbox.md"}}');
      final (code, _) = await append('Buy milk');
      expect(code, 0);
      expect(File('$root/Inbox.md').readAsStringSync(), 'Buy milk\n');
      expect(File('$root/dailies/backlog.md').existsSync(), isFalse);
    });

    test('a word that leaves the root stops the command', () async {
      // The app falls back to the default and logs such a word. Here the
      // same kindness would be worse: the line would land in a file the
      // folder does not mean, splitting the pile where nobody can see it.
      writeConf('{"backlog": {"file": "../Outside.md"}}');
      final (code, printed) = await append('Buy milk');
      expect(code, 2);
      expect(printed.join(' '), contains('backlog'));
      expect(File('$root/Outside.md').existsSync(), isFalse);
      expect(File('$root/dailies/backlog.md').existsSync(), isFalse);
    });

    test('config check hears a backlog word that is no text', () async {
      writeConf('{"backlog": {"file": 7}}');
      final (code, printed) =
          await runCli(['config', 'check', '--root', root]);
      expect(code, 2);
      expect(printed.join(' '), contains('file'));
    });
  });

  group('backlog list', () {
    test('the pile is said as the ideas and the todos', () async {
      writePile('# Inbox\n\nAn idea\n\n- [ ] A todo\n'
          '  and what stands under it\n\n- [x] A finished one\n');
      final (code, printed) = await list();
      expect(code, 0);
      expect(printed, [
        'Ideas',
        'An idea',
        '',
        'Todos without a day',
        '- [ ] A todo',
      ]);
      // A body is part of its todo rather than a line of the pile, and a
      // ticked todo is dealt with: neither is what is left to do.
      expect(printed, isNot(contains('  and what stands under it')));
      expect(printed, isNot(contains('- [x] A finished one')));
    });

    test('another program\'s marks are said as the file holds them', () async {
      writePile('# Inbox\n\n- & Ring Alice\n\n- ! Called the council\n');
      final (code, printed) = await list();
      expect(code, 0);
      expect(printed, ['Ideas', '- & Ring Alice', '- ! Called the council']);
    });

    test('--ideas says the ideas alone', () async {
      writePile('# Inbox\n\nAn idea\n\n- [ ] A todo\n');
      final (code, printed) = await list(['--ideas']);
      expect(code, 0);
      expect(printed, ['Ideas', 'An idea']);
    });

    test('--todos says the todos alone', () async {
      writePile('# Inbox\n\nAn idea\n\n- [ ] A todo\n');
      final (code, printed) = await list(['--todos']);
      expect(code, 0);
      expect(printed, ['Todos without a day', '- [ ] A todo']);
    });

    test('--show-done-todos brings the ticked ones back', () async {
      writePile('# Inbox\n\n- [x] A finished one\n');
      final (code, printed) = await list(['--show-done-todos']);
      expect(code, 0);
      expect(printed, ['Todos without a day', '- [x] A finished one']);
    });

    test('a count is one number and nothing beside it', () async {
      writePile('# Inbox\n\nAn idea\nAnother\n\n- [ ] A todo\n'
          '\n- [x] Done\n');
      final (code, printed) = await list(['--count']);
      expect(code, 0);
      // Ideas and the todos that are not ticked: the lines the listing
      // would print, so a count cannot disagree with the words.
      expect(printed, ['3']);
    });

    test('--ideas --count is the number the app shows as a dot', () async {
      writePile('# Inbox\n\nAn idea\nAnother\n\n- [ ] A todo\n');
      final (code, printed) = await list(['--ideas', '--count']);
      expect(code, 0);
      expect(printed, ['2']);
    });

    test('a pile that is not there says nothing and succeeds', () async {
      final (code, printed) = await list();
      expect(code, 0);
      expect(printed.where((line) => line.isNotEmpty), isEmpty);
    });

    test('a pile with nothing to deal with says nothing either', () async {
      writePile('# Inbox\n\n\n');
      final (code, printed) = await list();
      expect(code, 0);
      expect(printed.where((line) => line.isNotEmpty), isEmpty);
      final (countCode, count) = await list(['--count']);
      expect(countCode, 0);
      expect(count, ['0']);
    });

    test('naming both lists is the shell\'s own mistake', () async {
      writePile();
      final (code, _) = await list(['--ideas', '--todos']);
      expect(code, isUsage);
    });

    test('a folder with no root says which is missing', () async {
      final (code, printed) =
          await runCli(['backlog', 'list'], rootFromEnvironment: null);
      expect(code, 2);
      expect(printed.join(' '), contains('root'));
    });
  });
}
