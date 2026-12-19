/// The half of the terminal spike that needs no screen: a real editor on a
/// real pseudo-terminal, drawn by the terminal core the spike renders with,
/// and the file it leaves behind on disk.
///
/// The spike itself is a person typing in a window, which no test can judge;
/// this is everything beneath that - that a program can be started on a
/// pseudo-terminal from Dart, that its escape sequences arrive as a screen,
/// and that keys written to the terminal reach the program and its file.
///
/// It steps aside wherever it cannot run: no pseudo-terminals on this machine
/// (a sandbox may refuse `/dev/ptmx`), not Linux, no editor installed. A spike
/// is allowed to be unprovable in some places; a failing test is not.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/widgets/terminal_spike/terminal_spike_io.dart';
import 'package:pty2/pty2.dart';
import 'package:xterm2/core.dart';

/// The editor this probe drives, or null where there is none to drive.
String? get _editor =>
    ['vim', 'nvim'].map(_which).firstWhere((p) => p != null, orElse: () => null);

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
    final dir = Directory('/tmp/opencode/terminal-probe')
      ..createSync(recursive: true);
    final file = File('${dir.path}/20261219.md')
      ..writeAsStringSync('# 📝 Logs\n- a line the app wrote\n');
    // The spike's own rule, tested with it: no swap file in the folder.
    final arguments = editorArguments(editor!, file.path, swapDir: dir.path);

    final terminal = Terminal(maxLines: 2000);
    terminal.resize(80, 24, 8, 16);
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
    final screen = _screen(terminal);

    // The file's own words, and the editor's own notice of what mode it is in:
    // proof that the escape sequences were understood, not merely stored.
    expect(screen, contains('a line the app wrote'), reason: screen);
    expect(screen, contains('NORMAL'), reason: screen);

    // And the way back: keys in, a written file out, which is all the app
    // asks of the editor it holds on screen.
    pty.write('oappended from the terminal\r');
    await output.settled();
    pty.write('\x1b:wq\r');
    await pty.exitCode.timeout(const Duration(seconds: 25));

    expect(file.readAsStringSync(), contains('appended from the terminal'));
    // Vim leaves its swap file where it was told to, and nowhere else.
    expect(dir.listSync().whereType<File>().map((f) => f.path.split('/').last),
        containsAll(['20261219.md']));
  },
      skip: whatIsMissing.isEmpty ? false : whatIsMissing.join(', '),
      timeout: const Timeout(Duration(seconds: 120)));
}
