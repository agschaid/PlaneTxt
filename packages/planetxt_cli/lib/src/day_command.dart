import 'package:args/command_runner.dart';

import 'app_prefs.dart';
import 'config.dart';
import 'day_date.dart';
import 'day_parts.dart';
import 'days.dart';

/// A command that acts on a single day: the options every such command
/// shares, read once the parser has the words.
abstract class DayCommand extends Command<int> {
  DayCommand() {
    argParser
      ..addOption('config',
          help: 'JSON config file; defaults to '
              '~/.config/fr.rvier.planetxt/planetxt-cli.json')
      ..addOption('root',
          help: 'The Org folder holding the days, overriding the '
              'config file')
      ..addOption('date',
          help: 'The day to work on: YYYY-MM-DD, or a number of days '
              'from today (0 today, -1 yesterday); defaults to today')
      ..addFlag('force',
          negatable: false,
          help: 'Work on a day that has no file: agenda then prints '
              'nothing, append and replace write a fresh day from '
              'the template')
      ..addFlag('no-app-prefs',
          negatable: false,
          help: 'Leave the root folder the desktop app stored unread: '
              'trust only the config file, the flags and the defaults');
  }

  /// The config file, with --root having the last word, and the storage
  /// folder itself having the last word about its files. Under the file
  /// stand the settings the desktop app stored - only its root - unless
  /// --no-app-prefs says to leave them be.
  CliConfig loadConfig() {
    final prefs =
        argResults!['no-app-prefs'] as bool ? null : AppPrefs.reader();
    final config = CliConfig.load(argResults!['config'] as String?,
        appValues: prefs?.asCliSettings() ?? const {});
    final root = argResults!['root'] as String?;
    final told = root == null ? config : config.copyWith(root: root);
    return told.withFolderWords();
  }

  DayStore openStore() => DayStore(loadConfig());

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
