/// The half of the terminal spike that needs no screen: a real editor on a
/// real pseudo-terminal, drawn by the terminal core the spike renders with,
/// and the file it leaves behind on disk.
///
/// The spike itself is a person typing in a window, which no test can judge;
/// this is everything beneath that - that a program starts on a pseudo-terminal
/// from Dart, that its escape sequences arrive as a screen, that keys written
/// to that screen reach the program and its file, and that it puts its droppings
/// where the spike tells it to.
///
/// It drives the editor as the app will, with this machine's configuration,
/// because a probe that ran a stripped editor would prove less than nothing.
///
/// It steps aside where it cannot run: no pseudo-terminal on this machine (a
/// sandbox may refuse `/dev/ptmx`), not Linux, no editor installed. A spike is
/// allowed to be unprovable in some places; a failing test is not.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/terminal_spike/terminal_spike_io.dart';
import 'package:pty2/pty2.dart';
import 'package:xterm2/core.dart';

/// The editor this probe drives, or null where there is none to drive.
String? get _editor => ['vim', 'nvim']
    .map(_which)
    .firstWhere((path) => path != null, orElse: () => null);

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

/// Counts what the editor has drawn, so waiting for it to settle is a matter
/// of no more rather than of a guess at how long a screen takes.
class _Output {
  int chunks = 0;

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
      'an editor on a pseudo-terminal draws a screen, and keys reach the '
          'file', () async {
    const typed = 'typed from the terminal';
    final folder = Directory('/tmp/opencode/terminal-probe')
      ..createSync(recursive: true);
    final file = File('${folder.path}/20261219.md')
      ..writeAsStringSync('# 📝 Logs\n- a line the app wrote\n');
    // Somewhere else for the swap file, which is the spike's own rule and so
    // tested with it: the folder of the day is checked below while the editor
    // still has the file open, because a clean exit tidies up either way.
    final arguments =
        editorArguments(editor!, file.path, swapDir: '${folder.path}/swap');

    final terminal = Terminal(maxLines: 2000);
    terminal.resize(80, 24, 8, 16);
    // A modern vim asks the terminal what colour its background is, and says
    // so loudly when nothing answers. In the app the terminal view answers
    // this itself; headless there is no view, so the probe does the same and
    // the screen below is the screen the app would have drawn.
    terminal.onColorQuery = (code, _) => switch (code) {
          10 || 13 || 15 || 19 => 0xc0c0c0,
          11 || 14 || 16 => 0x1e1e1e,
          12 || 18 => 0xaeafad,
          17 => 0x4b4b4b,
          _ => null,
        };
    final output = _Output();

    final pty = PseudoTerminal.start(
      editor,
      arguments,
      raw: true,
      environment: const {
        'TERM': 'xterm-256color',
        'LANG': 'C.UTF-8',
        'HOME': '/tmp/opencode/home',
        'PATH': '/usr/bin:/bin',
      },
    );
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
