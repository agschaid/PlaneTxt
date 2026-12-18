import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'agenda_command.dart';
import 'append_command.dart';
import 'backlog_command.dart';
import 'config_command.dart';
import 'replace_command.dart';
import 'version_command.dart';

/// PlaneTxt at the command line: one binary, a command per deed.
class PlanetTxtCli extends CommandRunner<int> {
  /// [readInput], when given, is where the commands that read a day's
  /// new lines take them: the shell's stdin by default, the test's own
  /// text by choice. [warn], likewise, is where a word about what a
  /// command had to do beyond what it was told goes.
  PlanetTxtCli({
    Future<String> Function()? readInput,
    void Function(String)? warn,
  }) : super('planetxt-cli',
            'Read and write the PlaneTxt days from the command line.') {
    argParser.addFlag('verbose',
        negatable: false,
        help: 'Write what the day logic logs to stderr.');
    addCommand(VersionCommand());
    addCommand(AgendaCommand());
    addCommand(AppendCommand(readInput: readInput, warn: warn));
    addCommand(ReplaceCommand(readInput: readInput, warn: warn));
    addCommand(BacklogCommand(readInput: readInput));
    addCommand(ConfigCommand());
  }

  @override
  Future<int?> run(Iterable<String> args) async {
    if (args.contains('--verbose')) _wireLogging();
    return super.run(args);
  }

  /// Lets the day logic speak, while it works, to stderr.
  static void _wireLogging() {
    CoreLog.handler = (level, message, error) {
      stderr.writeln('${level.name.toUpperCase()}: $message'
          '${error == null ? '' : ' ($error)'}');
    };
  }
}
