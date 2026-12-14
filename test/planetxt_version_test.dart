import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  test('the core speaks the version of the app', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match =
        RegExp('^version: (\\d+\\.\\d+\\.\\d+)', multiLine: true)
            .firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml holds no version');
    expect(planetxtVersion, match!.group(1),
        reason: 'bump planetxtVersion in the core together with the '
            'app release');
  });
}
