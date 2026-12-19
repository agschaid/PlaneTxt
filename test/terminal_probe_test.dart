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

/// A program started the way the app starts one: on a pseudo-terminal, with the
/// terminal core the app draws with wired to it, and the questions it asked
/// about that terminal counted on the way through.
class _Running {
  final PseudoTerminal pty;
  final Terminal terminal;
  final _Output output;

  _Running._(this.pty, this.terminal, this.output);

  /// What a person would be looking at.
  String get screen => _screen(terminal);

  Future<void> settle() => output.settled();

  /// The screen and the questions together, because a complaint about colours
  /// means nothing without knowing whether anything was asked.
  String get why => 'the program asked about: ${output.asked}\n$screen';
}

Future<_Running> _open(TerminalLaunch launch) async {
  final output = _Output();
  final terminal = Terminal(maxLines: 2000);
  terminal.resize(80, 24, 8, 16);
  // The answers to a colour query, in the shape the app's terminal view gives
  // them - headless there is no view to answer, and the screen below is the
  // screen the app would have drawn. This is not the fix for E1568: an answer
  // here arrives once the program has asked, later than the startup wait of an
  // editor that asked in its first milliseconds. The fix is in the environment
  // the launch carries, and [asked] is what says whether it worked.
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
      // Raw mode, as the app does: keys reach the program as they are typed.
      raw: true,
      environment: launch.environment);
  addTearDown(pty.kill);
  pty.out.listen((chunk) {
    output.add(chunk);
    terminal.write(chunk);
  });
  return _Running._(pty, terminal, output);
}

/// A folder of the days with one day in it and a swap folder beside it, which is
/// the shape the app's files have.
class _Day {
  final Directory folder;
  final File file;
  final String swap;

  _Day(String name)
      : folder = Directory('/tmp/opencode/terminal-probe')
          ..createSync(recursive: true),
        file = File('/tmp/opencode/terminal-probe/$name'),
        swap = '/tmp/opencode/terminal-probe/swap' {
    file.writeAsStringSync('# 📝 Logs\n- a line the app wrote\n- another one\n');
  }

  /// The names of the files of the folder, which is how "nothing else was left
  /// here" gets said: a folder of the days holds the days, and no one wants a
  /// `.swp` among them.
  List<String> get files => folder
      .listSync()
      .whereType<File>()
      .map((file) => file.uri.pathSegments.last)
      .toList()
    ..sort();
}

void main() {
  final editor = _editor;
  final whatIsMissing = [
    if (!_pseudoTerminalsWork) //
      'no pseudo-terminal here (/dev/ptmx refused)',
    if (editor == null) 'no vim or nvim to open',
  ];
  final where = whatIsMissing.isEmpty ? false : whatIsMissing.join(', ');

  // The app's arrangements, measured on their own: the same words the suggested
  // command says, with the configuration asked out of the way so that what is
  // being judged is the app's doing rather than what someone's init file chose.
  // This is a fixture and not the default - the default loads the
  // configuration, because the editor a person did not configure is not the
  // editor they came to this window for.
  const arrangements =
      r'vim -u NONE --cmd "set background=$PLANETXT_BACKGROUND directory^=$PLANETXT_SWAPDIR" "+$PLANETXT_LINE" "$PLANETXT_FILE"';

  test(
      'what the app arranges: the file, the line it names, and the day left '
          'alone', () async {
    const typed = 'typed from the terminal';
    final day = _Day('20261219.md');
    final running = await _open(TerminalLaunch(arrangements,
        file: day.file.path, line: 2, swapDir: day.swap));
    await running.settle();
    final opened = running.screen;

    // The file's own words on the grid: proof that the escape sequences were
    // understood, not merely stored. (What mode the editor is in is no use
    // here: vim says nothing while in normal mode, so the ruler is the tell.)
    expect(opened, contains('a line the app wrote'), reason: opened);
    expect(opened, contains('20261219.md'), reason: opened);
    // The complaint an editor makes when it asked what colour the page is and
    // nothing answered in time. An empty list of questions beside it is the app
    // having said everything first; questions with no complaint mean the
    // terminal answered in time, which is also a day.
    expect(opened, isNot(contains('E1568')), reason: running.why);
    // The line it was asked to open on, as the ruler spells it.
    expect(opened, matches(RegExp(r'\b2,')),
        reason: 'PLANETXT_LINE said 2: $opened');
    expect(day.files, ['20261219.md'],
        reason: 'the swap file belongs to the editor, not to the day');

    // And the way back: a keystroke becomes a screen, and a written file.
    running.pty.write('i$typed\r');
    await running.settle();
    expect(running.screen, contains(typed), reason: running.screen);

    running.pty.write('\x1b:wq\r');
    await running.pty.exitCode.timeout(const Duration(seconds: 25));

    expect(day.file.readAsStringSync(), contains(typed));
    expect(day.files, ['20261219.md']);
  },
      skip: where,
      timeout: const Timeout(Duration(seconds: 120)));

  test(
      'the command the app suggests, with the machine\'s own configuration, '
          'comes up and writes', () async {
    const typed = 'written by the person, on the machine\'s editor';
    final day = _Day('20261220.md');
    // The command as it ships, run by a shell, with the environment the app
    // builds: this is what a person gets when they open a day and have never
    // edited the setting. Which means it is their configuration running here -
    // their colourscheme, their plugins - so what is claimed below is only what
    // no configuration is allowed to break.
    final running = await _open(TerminalLaunch(
        AppConstants.defaultTerminalCommand,
        file: day.file.path,
        line: 2,
        swapDir: day.swap));
    await running.settle();

    // The day is there, and readable, whatever it is wearing.
    expect(running.screen, contains('a line the app wrote'),
        reason: '${running.why}\n\nThe suggested command did not bring the '
            'file up. Its own configuration is what runs here, so start by '
            'reading the screen above: a plugin that opens a window of its own '
            'on startup is a day\'s editor nobody asked for.');
    // No colour complaint, with the configuration loaded as well as without:
    // the environment says not to ask before any of it has run.
    expect(running.screen, isNot(contains('E1568')), reason: running.why);

    running.pty.write('i$typed\r');
    await running.settle();
    running.pty.write('\x1b:wq\r');
    await running.pty.exitCode.timeout(const Duration(seconds: 25));

    expect(day.file.readAsStringSync(), contains(typed),
        reason: 'the screen said: ${running.screen}');
  },
      skip: where,
      timeout: const Timeout(Duration(seconds: 180)));
}
