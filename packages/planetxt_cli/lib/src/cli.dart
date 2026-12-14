import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'agenda_command.dart';
import 'version_command.dart';

/// PlaneTxt at the command line: one binary, a command per deed.
class PlanetTxtCli extends CommandRunner<int> {
  PlanetTxtCli()
      : super('planetxt-cli',
            'Read and write the PlaneTxt days from the command line.') {
    argParser.addFlag('verbose',
        negatable: false,
        help: 'Write what the day logic logs to stderr.');
    addCommand(VersionCommand());
    addCommand(AgendaCommand());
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
