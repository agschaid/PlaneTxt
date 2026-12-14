import 'config.dart';
import 'day_command.dart';
import 'day_parts.dart';
import 'render.dart';

/// Says a day out loud, the way the app's day view shows it.
class AgendaCommand extends DayCommand {
  @override
  final String name = 'agenda';

  @override
  final String description = 'Print a day the way the app shows it.';

  AgendaCommand() {
    for (final part in DayPart.values) {
      argParser.addFlag(part.flag,
          negatable: false,
          help: 'Print the ${part.title.toLowerCase()} of the day.');
    }
    argParser.addFlag('show-done-todos',
        negatable: false,
        help: 'List the todos that are checked too.');
  }

  @override
  Future<int> run() async {
    final store = openStore();
    final date = day;
    if (!store.fileFor(date.key).existsSync()) {
      if (!forced) {
        throw CliFailure(
            'the day ${date.display} has no file at '
            '${store.fileFor(date.key).path} (--force prints nothing '
            'for a missing day)',
            exitCode: 1);
      }
      return 0; // a day that is not there has nothing to say
    }
    print(renderDay(
      store.read(date, force: true),
      date.key,
      config: loadConfig(),
      parts: chosenParts,
      showDoneTodos: argResults!['show-done-todos'] as bool,
    ));
    return 0;
  }

  /// The parts to print: the day's own order when no part was asked
  /// for, otherwise the parts named, in the order their flags came.
  List<DayPart> get chosenParts {
    final chosen = DayPart.values
        .where((part) => argResults![part.flag] as bool)
        .toList();
    if (chosen.isEmpty) return DayPart.inDayViewOrder;
    final given = argResults!.arguments;
    chosen.sort((a, b) => given
        .indexOf('--${a.flag}')
        .compareTo(given.indexOf('--${b.flag}')));
    return chosen;
  }
}
