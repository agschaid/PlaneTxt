import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'compose.dart';
import 'config.dart';
import 'day_command.dart';
import 'day_parts.dart';
import 'days.dart';

/// Adds what the shell hands in to one part of a day.
class AppendCommand extends DayCommand {
  /// Where the items come from; the shell's stdin, unless a caller
  /// hands in its own source.
  final Future<String> Function() readInput;

  @override
  final String name = 'append';

  @override
  final String description = 'Add to one part of a day what the shell '
      'hands in on stdin: a line per item, indented lines describing '
      'the one above.';

  AppendCommand({Future<String> Function()? readInput, super.warn})
      : readInput = readInput ?? _readStdin {
    addPartFlags();
  }

  static Future<String> _readStdin() async =>
      stdin.transform(utf8.decoder).join();

  @override
  Future<int> run() async {
    final part = singleChosenPart();
    final config = loadConfig();
    final store = DayStore(config);
    final date = day;
    final items = composeItems(part, await readInput());
    if (items.isEmpty) {
      throw UsageException(
          'nothing was handed in to append: the items come on stdin',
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
    // A missing day starts from the app's own template, so the item
    // lands among its chapters rather than in a bare file.
    var content =
        exists ? store.read(date, force: true) : config.dailyTemplate;
    content = growChaptersFor(config, content, part: part);
    final block = items.join('\n');
    content = switch (part) {
      DayPart.todos => DailyContentHelper.insertAfterLastTodo(
          content, block, headerRegexFor(config, part)),
      DayPart.events => DailyContentHelper.insertAfterLastEvent(
          content, block, headerRegexFor(config, part)),
      DayPart.logs ||
      DayPart.notes =>
        DailyContentHelper.insertAtEndOfSection(
            content, block, headerRegexFor(config, part)),
    };
    store.write(date, content, create: forced);
    return 0;
  }
}
