import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

import 'runner_tools.dart';

void main() {
  test('version prints the version the core carries', () async {
    final (code, lines) = await runCli(['version']);
    expect(code, 0);
    expect(lines, ['planetxt-cli $planetxtVersion']);
    expect(lines.single, matches(RegExp(r'^planetxt-cli \d+\.\d+\.\d+$')));
  });

  test('help offers the commands', () async {
    final (_, lines) = await runCli(['--help']);
    final help = lines.join('\n');
    expect(help, contains('version'));
    expect(help, contains('agenda'));
  });

  test('an unknown command is usage, not a crash', () async {
    expect(runCli(['frobnicate']), throwsA(isA<Exception>()));
  });
}
