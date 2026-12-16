import 'dart:io';

import 'package:args/command_runner.dart';

import 'app_prefs.dart';
import 'config.dart';
import 'day_date.dart';
import 'day_parts.dart';
import 'days.dart';

/// The flags that name which folder to work in, and the config they add
/// up to. Every command that reads a folder asks with these words, so a
/// day written and a folder checked on the same machine can never end up
/// speaking of two different folders.
mixin FolderFlags on Command<int> {
  /// `--root` and `--no-app-prefs`, the channels that name the folder.
  void addFolderFlags() {
    argParser
      ..addOption('root',
          help: 'The Org folder holding the days. Otherwise the '
              'PLANETXT_ROOT environment, or the root the desktop app '
              'stored.')
      ..addFlag('no-app-prefs',
          negatable: false,
          help: 'Leave the root folder the desktop app stored unread: '
              'trust only the flag, the environment and the folder');
  }

  /// The root, from --root, the environment or the desktop app - the
  /// first that says a folder, with --no-app-prefs leaving the app's
  /// word unread - and the storage folder itself having the last word
  /// about its files.
  CliConfig loadConfig() {
    final prefs =
        argResults!['no-app-prefs'] as bool ? null : AppPrefs.reader();
    final root = CliConfig.resolveRoot(
      flag: argResults!['root'] as String?,
      appValues: prefs?.asCliSettings() ?? const {},
    );
    return CliConfig(root: root).withFolderWords();
  }
}

/// A command that acts on a single day: the options every such command
/// shares, read once the parser has the words.
abstract class DayCommand extends Command<int> with FolderFlags {
  /// Where a word the shell should hear goes: stderr, unless a caller
  /// collects the words instead.
  final void Function(String word) warn;

  DayCommand({void Function(String)? warn}) : warn = warn ?? _toStderr {
    addFolderFlags();
    argParser
      ..addOption('date',
          help: 'The day to work on: YYYY-MM-DD, or a number of days '
              'from today (0 today, -1 yesterday); defaults to today')
      ..addFlag('force',
          negatable: false,
          help: 'Work on a day that has no file: agenda then prints '
              'nothing, append and replace write a fresh day from '
              'the template');
  }

  DayStore openStore() => DayStore(loadConfig());

  /// Grows [content] the chapters it holds neither in shape nor in name,
  /// before the command writes [part]'s lines where one of them should
  /// stand: a todo appended to a day with no todos chapter would land at
  /// the end of the file, where the readers count it as prose - or, worse,
  /// under whichever chapter happens to be last.
  ///
  /// Only chapters the folder can be trusted about are grown, and what was
  /// added goes to [warn]: a script's file changed under it, and a change
  /// it cannot hear about is a change it never agreed to. When [part]'s own
  /// chapter is the one that cannot be grown - the template says nothing
  /// trustworthy about it, or the day ends inside a code block and no
  /// header may be written - the day is worth nothing to the shell that
  /// asked for it, so a [CliFailure] with [exitCodeUntrustedShape] stops
  /// the write whole rather than write a line where no reader looks. That
  /// is where the cli part ways with the app, which warns and writes: a
  /// person sees the day and the warning, a script reads only the code.
  String growChaptersFor(CliConfig config, String content,
      {required DayPart part}) {
    final grew = config.grow(content);
    final wanted = part.chapter;
    if (grew.skipped.contains(wanted)) {
      throw CliFailure(
          'the day holds no ${part.title} chapter and the template says '
          'nothing it can be trusted about, so the lines have nowhere they '
          'belong to go (planetxt-cli config check says what is wrong)',
          exitCode: exitCodeUntrustedShape);
    }
    final refused = grew.refusal;
    if (refused != null && config.dayShape.lineOf(wanted, content) == null) {
      throw CliFailure(
          'the day holds no ${part.title} chapter and none may be grown: '
          '$refused',
          exitCode: exitCodeUntrustedShape);
    }
    // Only now, with the write sure to happen: chapters named here are
    // chapters the shell's file gained, and it would hear of ones that
    // never were.
    for (final chapter in grew.added) {
      warn('the ${chapter.title} chapter was added to the day: it had '
          'none, and the lines asked for a place among them');
    }
    return grew.content;
  }

  static void _toStderr(String word) => stderr.writeln('warning: $word');

  /// The day the command works on.
  DayDate get day => DayDate.resolve(argResults!['date'] as String?);

  /// Whether the command was told to work on a missing day.
  bool get forced => argResults!['force'] as bool;

  /// Asks the caller for the parts of the day, as the commands that
  /// work on one part of it want them.
  void addPartFlags() {
    for (final part in DayPart.values) {
      argParser.addFlag(part.flag,
          negatable: false, help: 'Work on the ${part.title} part.');
    }
  }

  /// The one part the command was named with; using none or several is
  /// the shell's own mistake.
  DayPart singleChosenPart() {
    final chosen = DayPart.values
        .where((part) => argResults![part.flag] as bool)
        .toList();
    if (chosen.length != 1) {
      throw UsageException(
          'name exactly one part of the day: '
          '${DayPart.values.map((p) => '--${p.flag}').join(', ')}',
          usage);
    }
    return chosen.single;
  }
}
