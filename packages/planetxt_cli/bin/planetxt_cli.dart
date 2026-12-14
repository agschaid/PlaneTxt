import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:planetxt_cli/src/cli.dart';
import 'package:planetxt_cli/src/config.dart';

Future<void> main(List<String> args) async {
  try {
    exitCode = (await PlanetTxtCli().run(args)) ?? 0;
  } on UsageException catch (usage) {
    stderr.writeln(usage);
    exitCode = 64;
  } on CliFailure catch (failure) {
    stderr.writeln(failure.message);
    exitCode = failure.exitCode;
  }
}
