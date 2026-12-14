import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'agenda_command.dart';
import 'append_command.dart';
import 'replace_command.dart';
import 'version_command.dart';

/// PlaneTxt at the command line: one binary, a command per deed.
class PlanetTxtCli extends CommandRunner<int> {
  /// [readInput], when given, is where the commands that read a day's
  /// new lines take them: the shell's stdin by default, the test's own
  /// text by choice.
  PlanetTxtCli({Future<String> Function()? readInput})
      : super('planetxt-cli',
            'Read and write the PlaneTxt days from the command line.') {
    argParser.addFlag('verbose',
        negatable: false,
        help: 'Write what the day logic logs to stderr.');
    addCommand(VersionCommand());
    addCommand(AgendaCommand());
    addCommand(AppendCommand(readInput: readInput));
    addCommand(ReplaceCommand(readInput: readInput));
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
