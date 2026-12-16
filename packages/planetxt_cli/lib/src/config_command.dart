import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'config.dart';
import 'day_command.dart';
import 'day_parts.dart';

/// What the folder says about its own files, and whether it says it in a
/// way a writer can act on.
class ConfigCommand extends Command<int> {
  ConfigCommand() {
    addSubcommand(ConfigCheckCommand());
  }

  @override
  final String name = 'config';

  @override
  final String description = 'Ask what the storage folder says about '
      'its own files.';
}

/// Reads the day these words add up to and says, chapter by chapter,
/// whether a program may write it.
///
/// The words are the ones every writer works from - the folder's conf and
/// template, over the root the flags name - so what is said here is what
/// the next append would act on. Nothing is written, and nothing here
/// stops a command from working: a warning is a thing the folder's owner
/// may want to put right, not a rule the folder breaks.
class ConfigCheckCommand extends Command<int> with FolderFlags {
  @override
  final String name = 'check';

  @override
  final String description = 'Say, chapter by chapter, whether the '
      'folder\'s own words add up to a day a program can write: 0 when '
      'every chapter of it can be, 3 when some cannot.';

  ConfigCheckCommand() {
    addFolderFlags();
  }

  @override
  Future<int> run() async {
    final words = loadConfig();
    final root = words.root;
    if (root == null) {
      throw CliFailure('no root folder: name one with --root, say it in '
          'PLANETXT_ROOT, or let the desktop app have stored one');
    }
    final said = words.dayShape.check();
    print('The day these words add up to, chapter by chapter:');
    for (final chapter in DayChapter.values) {
      print('  ${_say(chapter, said.findings[chapter]!, words)}');
    }
    final trusted =
        said.findings.values.where((finding) => finding.trusted).length;
    if (said.sound) {
      print('All four chapters stand where the patterns look for them: a '
          'day missing one is grown one.');
      return 0;
    }
    print('$trusted of the four can be trusted; a day is grown those, and '
        'only those, and the rest are left as they are.');
    return 3;
  }

  /// One chapter, in the words the shell reads: what was looked for, what
  /// the template answered, and what a writer will therefore do.
  String _say(DayChapter chapter, ChapterFinding finding, CliConfig words) {
    final pattern = chapter.pattern(words);
    // The header the template answered with, named wherever it named one.
    final found = finding.line == null
        ? 'nothing'
        : '"${finding.line}" at line ${finding.at}';
    return switch (finding.verdict) {
      ChapterVerdict.ok =>
        '${chapter.title}: trusted - the template answers $found, as the '
            'pattern $pattern expects',
      ChapterVerdict.wrongLevel =>
        '${chapter.title}: the template answers $found, deeper than the '
            'top level, where no chapter of a day is written',
      ChapterVerdict.absent =>
        '${chapter.title}: the template answers nothing at any depth, '
            'though the pattern $pattern looks for it',
      ChapterVerdict.ambiguous =>
        '${chapter.title}: two top-level chapters answer to $pattern, and '
            '$found is the one a day is grown; the other is worth a look',
      ChapterVerdict.shared => '${chapter.title}: $found answers first to the '
          '${finding.claimed?.title ?? 'other'} chapter\'s pattern, so '
          'this one is never written',
      ChapterVerdict.broken =>
        '${chapter.title}: the pattern is no expression, so no day can '
            'hold this chapter: $pattern',
    };
  }
}
