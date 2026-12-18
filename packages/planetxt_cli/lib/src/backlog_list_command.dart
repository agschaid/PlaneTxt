import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

import 'backlog_command.dart';
import 'day_command.dart';

/// Says what waits in the pile.
class BacklogListCommand extends Command<int> with FolderFlags {
  @override
  final String name = 'list';

  @override
  final String description = 'Print what waits in the backlog file: the ideas '
      'nobody has turned into anything yet, and the todos with no day.';

  BacklogListCommand() {
    addFolderFlags();
    argParser
      ..addFlag('ideas',
          negatable: false, help: 'List the ideas, and nothing else.')
      ..addFlag('todos',
          negatable: false, help: 'List the todos, and nothing else.')
      ..addFlag('show-done-todos',
          negatable: false,
          help: 'List the todos that are ticked too: they are done, but '
              'they are still in the pile.')
      ..addFlag('count',
          negatable: false,
          help: 'Print how many lines would be listed, and nothing else. '
              'Ask with --ideas for the number the app shows as a red dot.');
  }

  @override
  Future<int> run() async {
    final wantsIdeas = argResults!['ideas'] as bool;
    final wantsTodos = argResults!['todos'] as bool;
    if (wantsIdeas && wantsTodos) {
      throw UsageException(
          'name one of --ideas and --todos, or neither to list both', usage);
    }
    final store = BacklogStore(loadConfig());
    final reading = Backlog.read(store.read());

    final ideas = wantsTodos ? const <BacklogLine>[] : reading.ideas;
    var todos = wantsIdeas ? const <BacklogLine>[] : reading.todos;
    if (!(argResults!['show-done-todos'] as bool)) {
      todos = todos
          .where((line) => !MarkdownParser.isDoneTodoLine(line.text))
          .toList();
    }

    if (argResults!['count'] as bool) {
      // The lines the listing would print, so a count never disagrees with the
      // words beside it: what is hidden by a flag is not counted either.
      print(ideas.length + todos.length);
      return 0;
    }

    // The line as the file holds it, marks and indentation included: a person
    // reading this has the file open beside them, and a shell may be looking
    // for the very words. Nothing is added to a line, and the app's own marks
    // are left where they are.
    final sections = <String>[
      if (ideas.isNotEmpty) _section('Ideas', ideas),
      if (todos.isNotEmpty) _section('Todos without a day', todos),
    ];
    // A pile with nothing in it - and a folder that has never had one, which is
    // the same pile - says nothing and succeeds, as the tab shows an empty
    // screen rather than a complaint.
    if (sections.isNotEmpty) print(sections.join('\n\n'));
    return 0;
  }

  /// [title] with the [lines] under it, one each. A body written under a todo
  /// is not listed: it belongs to its todo rather than waiting on its own,
  /// which is what the tab's row says too.
  static String _section(String title, Iterable<BacklogLine> lines) =>
      [title, ...lines.map((line) => line.text)].join('\n');
}
