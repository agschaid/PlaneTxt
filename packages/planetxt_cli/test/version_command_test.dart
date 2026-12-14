import 'dart:async';

import 'package:planetxt_cli/src/cli.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

/// Runs the cli, gathering everything it prints on stdout.
Future<(int?, List<String>)> _run(List<String> args) async {
  final lines = <String>[];
  int? code;
  await runZoned(() async {
    code = await PlanetTxtCli().run(args);
  }, zoneSpecification: ZoneSpecification(
    print: (self, parent, zone, line) => lines.add(line),
  ));
  return (code, lines);
}

void main() {
  test('version prints the version the core carries', () async {
    final (code, lines) = await _run(['version']);
    expect(code, 0);
    expect(lines, ['planetxt-cli $planetxtVersion']);
  });

  test('version is the version of the app, dotted triples only', () async {
    final (_, lines) = await _run(['version']);
    expect(lines.single, matches(RegExp(r'^planetxt-cli \d+\.\d+\.\d+$')));
  });

  test('help offers the version command', () async {
    final (_, lines) = await _run(['--help']);
    expect(lines.join('\n'), contains('version'));
  });

  test('an unknown command is usage, not a crash', () async {
    expect(PlanetTxtCli().run(['frobnicate']), throwsA(isA<Exception>()));
  });
}
