/// The half of the terminal editor that needs no window: a real program on a
/// real pseudo-terminal, drawn by the terminal core the app renders with, and
/// the file it leaves behind on disk.
///
/// What is driven here is the app's own way of starting a program - the command
/// line the preferences suggest, run by a shell, with the file and the line in
/// the environment `TerminalLaunch` builds - because a probe that ran a
/// stripped editor with hand-written arguments would prove less than nothing
/// about what the app does.
///
/// It steps aside where it cannot run: no pseudo-terminal on this machine (a
/// sandbox may refuse `/dev/ptmx`), not Linux, no editor installed. A feature is
/// allowed to be unprovable in some places; a failing test is not.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/widgets/terminal_editor/terminal_editor_io.dart';
import 'package:pty2/pty2.dart';
import 'package:xterm2/core.dart';

/// The editor this probe drives, or null where there is none to drive.
String? get _editor =>
    ['vim', 'nvim'].map(_which).firstWhere((path) => path != null, orElse: () => null);

String? _which(String program) {
  for (final dir in (Platform.environment['PATH'] ?? '').split(':')) {
    if (dir.isEmpty) continue;
    final candidate = File('$dir/$program');
    if (candidate.existsSync()) return candidate.path;
  }
  return null;
}

/// Whether a pseudo-terminal can be allocated here at all.
bool get _pseudoTerminalsWork {
  if (!Platform.isLinux) return false;
  try {
    File('/dev/ptmx').openSync(mode: FileMode.write).closeSync();
    return true;
  } catch (_) {
    return false;
  }
}

/// The terminal core's visible grid, as text: what a person would be looking
/// at, in place of the colours and the cursor.
String _screen(Terminal terminal) {
  final lines = <String>[];
  final shown = terminal.viewHeight < terminal.buffer.lines.length
      ? terminal.viewHeight
      : terminal.buffer.lines.length;
  for (var y = 0; y < shown; y++) {
    lines.add(terminal.buffer.lines[y].getText());
  }
  return lines.join('\n');
}

/// The names of the files of [dir], which is how "nothing else was left here"
/// gets said: a folder of the days holds the days, and no one wants a `.swp`
/// among them.
List<String> _files(Directory dir) => dir
    .listSync()
    .whereType<File>()
    .map((file) => file.uri.pathSegments.last)
    .toList()
  ..sort();

/// Counts what the program has drawn, so waiting for it to settle is a matter
/// of no more rather than of a guess at how long a screen takes. And it counts
/// the questions the program asked about the terminal, because the screen
/// cannot tell "never asked" from "asked and answered too late" - which is the
/// whole of what `NVIM_NOTTYFAST` is for.
class _Output {
  int chunks = 0;
  final asked = <String>[];

  void add(String _) => chunks++;

  Future<void> settled({int silence = 600, int upTo = 25}) async {
    final deadline = DateTime.now().add(Duration(seconds: upTo));
    var seen = chunks;
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(Duration(milliseconds: silence));
      if (chunks == seen) return;
      seen = chunks;
    }
  }
}

void main() {
  final editor = _editor;
  final whatIsMissing = [
    if (!_pseudoTerminalsWork) //
      'no pseudo-terminal here (/dev/ptmx refused)',
    if (editor == null) 'no vim or nvim to open',
  ];

  test(
      'the command the app suggests opens a file on a pseudo-terminal, and '
          'keys reach it', () async {
    const typed = 'typed from the terminal';
    final folder = Directory('/tmp/opencode/terminal-probe')
      ..createSync(recursive: true);
    final file = File('${folder.path}/20261219.md')
      ..writeAsStringSync('# 📝 Logs\n- a line the app wrote\n- another one\n');
    // Somewhere else for the swap file, named the way the app names it: in the
    // environment, for the command to pick up. The folder of the day is checked
    // below while the editor still holds the file open, because a clean exit
    // tidies up either way.
    final launch = TerminalLaunch(AppConstants.defaultTerminalCommand,
        file: file.path, line: 2, swapDir: '${folder.path}/swap');

    final output = _Output();
    final terminal = Terminal(maxLines: 2000);
    terminal.resize(80, 24, 8, 16);
    // The answers to a colour query, in the shape the app's terminal view
    // gives them - headless there is no view to answer, and the screen below is
    // the screen the app would have drawn. What this is *not* is the fix for
    // E1568: an answer here arrives once the program has asked, which is later
    // than the startup wait of an editor that asked in its first milliseconds.
    // The fix is in the environment the launch carries, and the count below is
    // what says whether it worked.
    terminal.onColorQuery = (code, _) {
      output.asked.add('$code');
      return switch (code) {
          10 || 13 || 15 || 19 => 0xc0c0c0,
          11 || 14 || 16 => 0x1e1e1e,
          12 || 18 => 0xaeafad,
          17 => 0x4b4b4b,
          _ => null,
        };
    };

    final pty = PseudoTerminal.start(launch.program, launch.arguments,
        raw: true, environment: launch.environment);
    addTearDown(pty.kill);
    pty.out.listen((chunk) {
      output.add(chunk);
      terminal.write(chunk);
    });

    await output.settled();
    final opened = _screen(terminal);

    // The file's own words on the grid: proof that the escape sequences were
    // understood, not merely stored. (What mode the editor is in is no use
    // here: vim says nothing while in normal mode, so the ruler is the tell.)
    expect(opened, contains('a line the app wrote'), reason: opened);
    expect(opened, contains('20261219.md'), reason: opened);
    // The complaint an editor makes when it asked what colour the page is and
    // nothing answered in time. The questions asked are named beside it: an
    // empty list is the app having said everything first, which is the fix; a
    // list of them with no complaint means the terminal answered in time,
    // which is also a day, and says where the machine stands.
    final why = 'the program asked about: ${output.asked}\n$opened';
    expect(opened, isNot(contains('E1568')), reason: why);
    // The line it was asked to open on, as the ruler spells it.
    expect(opened, matches(RegExp(r'\b2,')),
        reason: 'PLANETXT_LINE said 2: $opened');
    expect(_files(folder), ['20261219.md'],
        reason: 'the swap file belongs to the editor, not to the day');

    // And the way back: a keystroke becomes a screen, and a written file.
    pty.write('i$typed\r');
    await output.settled();
    final whileTyping = _screen(terminal);
    expect(whileTyping, contains(typed), reason: whileTyping);

    pty.write('\x1b:wq\r');
    await pty.exitCode.timeout(const Duration(seconds: 25));

    expect(file.readAsStringSync(), contains(typed));
    expect(_files(folder), ['20261219.md']);
  },
      skip: whatIsMissing.isEmpty ? false : whatIsMissing.join(', '),
      timeout: const Timeout(Duration(seconds: 120)));
}
