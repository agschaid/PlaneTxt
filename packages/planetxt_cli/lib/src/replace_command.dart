import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'compose.dart';
import 'config.dart';
import 'day_command.dart';
import 'days.dart';

/// Makes one part of a day hold exactly what the shell hands in.
class ReplaceCommand extends DayCommand {
  /// Where the new content comes from; the shell's stdin, unless a
  /// caller hands in its own source.
  final Future<String> Function() readInput;

  @override
  final String name = 'replace';

  @override
  final String description = 'Make one part of a day hold exactly what '
      'the shell hands in on stdin; --clear leaves it empty.';

  ReplaceCommand({Future<String> Function()? readInput})
      : readInput = readInput ?? _readStdin {
    addPartFlags();
    argParser.addFlag('clear',
        negatable: false,
        help: 'Empty the part and read nothing: stdin is ignored.');
  }

  static Future<String> _readStdin() async =>
      stdin.transform(utf8.decoder).join();

  @override
  Future<int> run() async {
    final part = singleChosenPart();
    final config = loadConfig();
    final store = DayStore(config);
    final date = day;
    final clearing = argResults!['clear'] as bool;
    final block = clearing
        ? ''
        : (composeItems(part, await readInput())).join('\n');
    if (!clearing && block.isEmpty) {
      throw UsageException(
          'nothing was handed in to replace: the new content comes on '
          'stdin, or empty the part with --clear',
          usage);
    }
    final exists = store.fileFor(date.key).existsSync();
    if (!exists && !forced) {
      throw CliFailure(
          'the day ${date.display} has no file at '
          '${store.fileFor(date.key).path} (--force writes a missing '
          'day from the template)',
          exitCode: 1);
    }
    // A missing day starts from the template of a fresh install, so the
    // part keeps the shape of a day even when it is emptied.
    final content = exists
        ? store.read(date, force: true)
        : planetxtDailyTemplate;
    final updated = DailyContentHelper.replaceSection(
        content, block, headerRegexFor(config, part));
    store.write(date, updated, create: forced);
    return 0;
  }
}
