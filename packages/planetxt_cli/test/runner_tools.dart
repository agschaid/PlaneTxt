import 'dart:async';

import 'package:planetxt_cli/src/cli.dart';

/// Runs the cli, gathering everything it prints on stdout.
Future<(int?, List<String>)> runCli(List<String> args) async {
  final lines = <String>[];
  int? code;
  await runZoned(() async {
    code = await PlanetTxtCli().run(args);
  }, zoneSpecification: ZoneSpecification(
    print: (self, parent, zone, line) => lines.addAll(line.split('\n')),
  ));
  return (code, lines);
}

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
