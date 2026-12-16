import 'dart:async';

import 'package:args/command_runner.dart';
import 'package:planetxt_cli/src/app_prefs.dart';
import 'package:planetxt_cli/src/cli.dart';
import 'package:planetxt_cli/src/config.dart';

/// Runs the cli, gathering everything it prints on stdout.
///
/// The machine's own app settings stay unread unless [appPrefs] hands
/// some over: a test says what the desktop app stored, or nothing. The
/// environment's root is [rootFromEnvironment], typically null: no test
/// should answer from the machine it runs on. The warnings a command has
/// for the shell go to [warnTo] - the shell's stderr in a real run, a
/// test's own list when it wants to read them - and nowhere else, so a
/// test that does not ask for them stays silent.
Future<(int?, List<String>)> runCli(List<String> args,
    {Future<String> Function()? readInput,
    AppPrefs Function()? appPrefs,
    String? rootFromEnvironment,
    void Function(String)? warnTo}) async {
  final lines = <String>[];
  int? code;
  final previous = AppPrefs.reader;
  final previousRoot = CliConfig.environmentRoot;
  AppPrefs.reader = appPrefs ?? () => null;
  CliConfig.environmentRoot = () => rootFromEnvironment;
  try {
    await runZoned(() async {
      code = await PlanetTxtCli(
        readInput: readInput,
        warn: warnTo ?? (_) {},
      ).run(args);
    }, zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => lines.addAll(line.split('\n')),
    ));
  } on UsageException catch (usage) {
    // What bin/ turns into exit 64 and stderr, the test can read.
    lines.add(usage.toString());
    code = 64;
  } on CliFailure catch (failure) {
    // What bin/ turns into stderr and this very exit code.
    lines.add(failure.message);
    code = failure.exitCode;
  } finally {
    AppPrefs.reader = previous;
    CliConfig.environmentRoot = previousRoot;
  }
  return (code, lines);
}

/// A stored app setting of the given shape, for tests naming one.
AppPrefs appPrefs(Map<String, Object?> values) =>
    AppPrefs(values, 'test settings');

/// A source of stdin for the commands that read one.
Future<String> Function() input(String text) => () async => text;

/// The exit code bin/ gives a worded-wrong invocation, the one a test
/// sees when [runCli] answers a UsageException as bin/ would.
const isUsage = 64;

/// The body of [text] between the heading [title] and the next one.
List<String> sectionOf(List<String> printed, String title) {
  final start = printed.indexOf(title);
  if (start < 0) return const [];
  var end = start + 1;
  while (end < printed.length &&
      !const {'Events', 'Tasks', 'Logs', 'Notes'}.contains(printed[end])) {
    end++;
  }
  final body = printed.sublist(start + 1, end);
  while (body.isNotEmpty && body.last.isEmpty) {
    body.removeLast(); // the blank line that parts the sections
  }
  return body;
}

/// The order the section headings appear in.
List<String> headingsOf(List<String> printed) => printed
    .where((line) =>
        const {'Events', 'Tasks', 'Logs', 'Notes'}.contains(line))
    .toList();
