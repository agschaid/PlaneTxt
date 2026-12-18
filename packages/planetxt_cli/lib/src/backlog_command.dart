import 'dart:io';

import 'package:args/command_runner.dart';

import 'backlog_append_command.dart';
import 'backlog_list_command.dart';
import 'config.dart';

/// The pile of lines with no day yet: the backlog file, and what waits in it.
class BacklogCommand extends Command<int> {
  @override
  final String name = 'backlog';

  @override
  final String description = 'The pile of lines with no day yet: add to it, '
      'or say what waits in it.';

  BacklogCommand({Future<String> Function()? readInput}) {
    addSubcommand(BacklogAppendCommand(readInput: readInput));
    addSubcommand(BacklogListCommand());
  }
}

/// The pile on disk: where the folder's words keep it, read and written whole.
class BacklogStore {
  final CliConfig config;

  BacklogStore(this.config);

  /// The file, wherever the folder puts it: its `backlog.file` when it names
  /// one, the dailies folder's own `backlog.md` otherwise. Those are the same
  /// two words the app reads, so a line a shell pipes in and a line someone
  /// types into the tab's `+` join one pile rather than two.
  File get file {
    final base = config.root;
    if (base == null || base.isEmpty) {
      throw CliFailure('the cli holds no root folder: say which Org folder to '
          'read in the config file or with --root');
    }
    return File('$base/${config.backlogPath}');
  }

  /// What the file holds - or nothing at all for a folder that has never
  /// gathered a pile, which is the pile being empty rather than an error, as
  /// the app's tab reads it too.
  String read() {
    final file = this.file;
    if (!file.existsSync()) return '';
    try {
      return file.readAsStringSync();
    } on FileSystemException catch (e) {
      throw CliFailure('cannot read ${file.path}: ${e.message}');
    }
  }

  /// Writes the whole text, born folders and all: a line written down is how a
  /// folder comes by a backlog, which is why no `--force` is asked of a shell
  /// that only wants to leave a note.
  void write(String content) {
    final file = this.file;
    try {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
    } on FileSystemException catch (e) {
      throw CliFailure('cannot write ${file.path}: ${e.message}');
    }
  }
}
