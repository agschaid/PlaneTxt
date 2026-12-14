import 'dart:io';

import 'package:planetxt_core/planetxt_core.dart';

import 'config.dart';
import 'day_date.dart';

/// The days on disk: where the config's root and naming keep them, read
/// and written whole. What the text holds, the core knows.
class DayStore {
  final CliConfig config;

  DayStore(this.config);

  /// Where the file of the day `yyyyMMdd` lies: the config's root, its
  /// dailies folder, the template's name.
  File fileFor(String dateKey) {
    final root = config.root;
    if (root == null || root.isEmpty) {
      throw CliFailure('the cli holds no root folder: say which Org '
          'folder to read in the config file or with --root');
    }
    final name = DailyFileNaming.nameFrom(
        config.dailyFileNameTemplate, dateKey);
    if (name == null) {
      throw CliFailure('the template '
          '"${config.dailyFileNameTemplate}" of the config names no '
          'day');
    }
    return File('$root/${config.dailiesFolder}/$name');
  }

  /// The text of the day. Absent, with [force], answers with an empty
  /// day; absent without it fails with exit code 1.
  String read(DayDate date, {required bool force}) {
    final file = fileFor(date.key);
    if (!file.existsSync()) {
      if (force) return '';
      throw CliFailure(
          'the day ${date.display} has no file at ${file.path} '
          '(--force works on a missing day too)',
          exitCode: 1);
    }
    try {
      return file.readAsStringSync();
    } on FileSystemException catch (e) {
      throw CliFailure('cannot read ${file.path}: ${e.message}');
    }
  }

  /// Writes the day's whole text back, keeping the folders the naming
  /// needs when [create] says a new day may be born.
  void write(DayDate date, String content, {required bool create}) {
    final file = fileFor(date.key);
    if (!file.existsSync() && !create) {
      throw CliFailure(
          'the day ${date.display} has no file at ${file.path} '
          '(--force writes a missing day from the template)',
          exitCode: 1);
    }
    try {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
    } on FileSystemException catch (e) {
      throw CliFailure('cannot write ${file.path}: ${e.message}');
    }
  }
}
