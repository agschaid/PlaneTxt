import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'backlog_command.dart';
import 'day_command.dart';

/// Adds what the shell hands in to the end of the pile.
class BacklogAppendCommand extends Command<int> with FolderFlags {
  /// Where the lines come from; the shell's stdin, unless a caller hands in
  /// its own source.
  final Future<String> Function() readInput;

  @override
  final String name = 'append';

  @override
  final String description = 'Add the lines the shell hands in on stdin to '
      'the end of the backlog file, which is written when the folder has no '
      'pile yet.';

  BacklogAppendCommand({Future<String> Function()? readInput})
      : readInput = readInput ?? _readStdin {
    addFolderFlags();
  }

  static Future<String> _readStdin() async =>
      stdin.transform(utf8.decoder).join();

  @override
  Future<int> run() async {
    final lines = pileLines(await readInput());
    if (lines.isEmpty) {
      throw UsageException(
          'nothing was handed in to append: the lines come on stdin', usage);
    }
    final store = BacklogStore(loadConfig());
    store.write(appendToPile(store.read(), lines));
    return 0;
  }
}

/// The lines to hand to the pile, out of what the shell wrote.
///
/// The lines are kept as they came, indentation and marks included: a shell
/// that means a todo writes `- [ ]`, and the pile's rule - the same rule the
/// app reads with - takes that line and whatever is indented under it as one
/// todo. Nothing here interprets a line, which is the point of a pile that
/// other programs write to: what arrives is what waits.
///
/// Blank lines at either end go, and only those: a here-document ends with a
/// newline, and a pile that gained an empty row every time it was written to
/// would be an awful pile to read. One left between two thoughts stays, because
/// the file is allowed to breathe.
List<String> pileLines(String input) {
  final lines = MarkdownParser.splitLines(input);
  while (lines.isNotEmpty && lines.first.trim().isEmpty) {
    lines.removeAt(0);
  }
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }
  return lines;
}

/// [content] with [lines] added below it, the result ending in a line break.
///
/// The break at the end is the point rather than tidiness. This file is
/// appended to by hands outside the app - `some-command | tee -a backlog.md`,
/// a shell's `>>`, an editor that saves what it had open - and a last line
/// without a break of its own would see their line glued onto the end of it:
/// one thought swallowed into another, which is the one thing a shape every
/// program can read exists to avoid. The app ends its own writes the same way.
String appendToPile(String content, List<String> lines) {
  final added = lines.join('\n');
  if (content.isEmpty) return '$added\n';
  return '${content.endsWith('\n') ? content : '$content\n'}$added\n';
}
