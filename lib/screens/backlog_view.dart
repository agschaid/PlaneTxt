import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:planetxt/widgets/backlog_editor.dart';
import 'package:planetxt/widgets/body_markdown.dart';
import 'package:planetxt/widgets/terminal_editor/terminal_editor.dart';
import 'package:planetxt/widgets/undo_snack_bar.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

/// The pile of what has no day yet: the ideas nobody has turned into anything,
/// and the todos that are actionable and undated.
///
/// The tab is the prompt, so it is the prompt alone. The ideas are at the top,
/// with what can be made of them, and the count the bottom bar's dot carries is
/// the same number this screen says. Todos follow: written down, actionable,
/// and waiting for a day the way a letter waits for a stamp - the dot says
/// nothing about these, and the list shows them because they are what an idea
/// becomes and a person who promotes one wants to watch it arrive.
///
/// Nothing in this file is hidden, so nothing here is hidden either: a line the
/// app cannot make sense of is an idea and gets a row, which is the one
/// difference between an inbox and a hole.
class BacklogView extends StatefulWidget {
  const BacklogView({super.key});

  @override
  State<BacklogView> createState() => _BacklogViewState();
}

class _BacklogViewState extends State<BacklogView> {
  /// Which todo bodies are open, by what the row says rather than where it
  /// stands. A line piped in above moves every index below it down, and a row
  /// that stayed open while pointing at the thought beneath the one it was
  /// opened on would show a body that changed under the reader - which is the
  /// same reason a jump to a line looks for its words rather than its number.
  ///
  /// Held here rather than in the row, because a list lets the rows above and
  /// below it go: an answer that fell down the memory of a scrolled-away row
  /// would be a half promise.
  final Set<String> _openBodies = <String>{};

  /// Opened and shut on what is written under a todo. The answer is kept above
  /// the list, so this only asks.
  void _toggleBody(BacklogLine line) {
    setState(() {
      final key = _bodyKeyOf(line);
      if (!_openBodies.remove(key)) _openBodies.add(key);
    });
  }

  @override
  void initState() {
    super.initState();
    // Every tab stays alive behind the one that shows, so this is reached only
    // when nothing else has asked for the file: a first frame that has not
    // looked yet would otherwise say "nothing to process" about a pile it has
    // not read.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<BacklogProvider>();
      if (!provider.isRead && !provider.isBusy) provider.refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<BacklogProvider>(
      builder: (context, provider, child) => Stack(
        fit: StackFit.expand,
        children: [
          Column(
            children: [
              _Header(provider: provider),
              Expanded(
                child: _Body(
                  provider: provider,
                  openBodies: _openBodies,
                  onToggleBody: _toggleBody,
                ),
              ),
            ],
          ),
          // Quick capture: a thought with no day belongs in the pile, and the
          // dot counts it in the same second. Floating, as in the notes, so
          // the lines have the height and the last of them can be scrolled
          // out from under it.
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              // The name is not decoration: the framework gives every button
              // left without one the same private tag, and every tab of this
              // screen is mounted together with the others - which is what
              // keeps a note being typed from being thrown away when the
              // person looks at the calendar. So this button shares a screen
              // with the notes' equal one, and two buttons of one tag throw the
              // moment a page begins to move. Named here, on the button, where
              // a tab added tomorrow cannot make it untrue.
              heroTag: 'backlog-add',
              onPressed: () => _capture(provider),
              tooltip: l10n.backlogAddButton,
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }

  /// Ask for a line and put it at the end of the file.
  Future<void> _capture(BacklogProvider provider) =>
      showBacklogCapture(context, provider: provider);
}

/// The pile's own capture: ask for a line and put it at the end of the file.
///
/// A function rather than a private method of the tab, because the tab's `+` is
/// not the only thing that asks: a start-up can arrive meaning to write one, and
/// the screen that owns the tabs is the one that hears it. The asking, the
/// empty-word and the said-afterwards all stay here, so the two ways in are one
/// habit and one set of words.
Future<void> showBacklogCapture(BuildContext context,
    {required BacklogProvider provider}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final text = await showDialog<String>(
    context: context,
    builder: (context) => const _CaptureDialog(),
  );
  if (text == null) return;
  if (text.trim().isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.backlogAddEmpty)));
    return;
  }
  await provider.append(text);
  // Said rather than left to the dot, which is on a tab the person may already
  // have left: the line is in the file, and it waits to be thought about.
  messenger.showSnackBar(SnackBar(content: Text(l10n.backlogAddDone)));
}

/// The line asked for by the capture button. It owns the field's controller: the
/// dialogue's route outlives the answer by the length of its closing animation,
/// and a controller handed in from outside is disposed while that animation is
/// still reading it.
class _CaptureDialog extends StatefulWidget {
  const _CaptureDialog();

  @override
  State<_CaptureDialog> createState() => _CaptureDialogState();
}

class _CaptureDialogState extends State<_CaptureDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.backlogAddTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
        textInputAction: TextInputAction.newline,
        decoration: InputDecoration(hintText: l10n.backlogAddHint),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

/// The tab's own header: what the pile is, how much of it is still an idea, and
/// the two doors - the file, and a fresh read of it.
class _Header extends StatelessWidget {
  final BacklogProvider provider;

  const _Header({required this.provider});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      // The same margins as the notes' search field, so the tabs' content
      // starts in one line. No title of its own height: the count says what a
      // title would, and says it anew on every read.
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Tooltip(
              // The file is the pile: its place is said here rather than
              // taking a line of its own, and it is the answer to the first
              // question a pile raises - where is it, and who else writes to
              // it.
              message: '${provider.path}\n${l10n.backlogFileHint}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.mainNavBacklog,
                      style: theme.textTheme.titleMedium),
                  Text(
                    l10n.backlogIdeaCount(provider.ideaCount),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: provider.hasIdeas
                          ? theme.colorScheme.error
                          : theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: provider.refresh,
            tooltip: l10n.commonRetry,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: () => openBacklogFile(context, provider),
            tooltip: l10n.backlogEditFile,
            icon: const Icon(Icons.edit_note),
          ),
        ],
      ),
    );
  }

}

/// The file in the editor, optionally opening on [line]: the header's button
/// asks for the file, a row's menu asks for the line it is standing on, and a
/// hit of the search asks for the line its word was found on. The three are one
/// door because the pile is one file, and a person sent to it by a search or by
/// their own row means that line and not the top of the file.
///
/// Read again first: the editor's saves are checked against what it was opened
/// with, and a piped line since the last read should be in the text the person
/// is about to edit rather than discovered by the save that would have erased
/// it.
Future<void> openBacklogFile(
  BuildContext context,
  BacklogProvider provider, {
  BacklogLine? line,
}) async {
  final navigator = Navigator.of(context);
  await provider.refresh();
  if (!context.mounted) return;
  // Asked of the file as it is now, after that read, and not of the index the
  // row was built from.
  final reveal = line == null ? null : _whereLineNowStands(provider, line);

  // The pile open in the machine's own program, where the preference asks for
  // one and this file has a path to hand over with. The line a row was opened
  // on goes with it: a program is told which line to start on, and counts from
  // one where this app's readers count from nought.
  final path = terminalPathOf(provider.path);
  final programLine = reveal == null ? null : reveal + 1;
  if (path != null && context.read<ThemeProvider>().editInTerminal) {
    await navigator.push(MaterialPageRoute(
        builder: (_) => terminalEditorPage(path: path, line: programLine)));
    await provider.refresh();
    return;
  }

  navigator.push(MaterialPageRoute(
    // Rebuilt with the file's latest content, so the editor can reload
    // after a change this app did not make.
    builder: (context) => Selector<BacklogProvider, String>(
      selector: (_, p) => p.content,
      builder: (context, content, _) => BacklogEditor(
        content: content,
        revealLine: reveal,
        onSave: (c, expected) => provider.save(c, expected: expected),
        onAutoSave: (c, expected) => provider.save(c, expected: expected),
        onSaveCopy: provider.saveConflictCopy,
        onOpenInTerminal: path == null
            ? null
            : () async {
                // The text field flushes what it holds before the program is
                // started, and this editor goes with it: see the seam in
                // [MarkdownEditor].
                await navigator.pushReplacement(MaterialPageRoute(
                    builder: (_) => terminalEditorPage(
                        path: path, line: programLine)));
                await provider.refresh();
              },
      ),
    ),
  ));
}

/// Where [line] stands in the file as it now is, by its words rather than by the
/// index the row remembered: an index is only ever true of the read it came
/// from, and a line piped in above has moved every line below it down.
///
/// Nothing is answered for a line the file no longer holds, which is a line
/// another program took away - and the file opening at its top is a truer answer
/// than a guess at where it used to stand.
int? _whereLineNowStands(BacklogProvider provider, BacklogLine line) {
  final lines = MarkdownParser.splitLines(provider.content);
  for (var i = line.line.clamp(0, lines.length); i < lines.length; i++) {
    if (lines[i] == line.text) return i;
  }
  for (var i = 0; i < line.line && i < lines.length; i++) {
    if (lines[i] == line.text) return i;
  }
  return null;
}

/// What makes a row the same thought from one reading of the file to the next:
/// the line and what stands under it, which is everything a row knows about
/// itself. Two lines that agree about both are the same thought as far as this
/// screen can tell, and opening one opening the other is the honest answer about
/// a pile that happens to hold the same line twice.
///
/// Never the line's number, which is the one thing a pile cannot promise to
/// keep: a line piped in at the top moves every other one down. And the body as
/// the file holds it rather than the text a reader is handed, because the file is
/// the thing that changes under a screen.
String _bodyKeyOf(BacklogLine line) => '${line.text}\n${line.body.join('\n')}';

/// The two lists, the empty pile, and what a pile that cannot be read says.
class _Body extends StatelessWidget {
  final BacklogProvider provider;

  /// Which todo bodies stand open, and the way to open or shut one. See
  /// [_BacklogViewState._openBodies].
  final Set<String> openBodies;
  final void Function(BacklogLine line) onToggleBody;

  const _Body({
    required this.provider,
    required this.openBodies,
    required this.onToggleBody,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (provider.error != null) return _Unreadable(provider: provider);
    if (!provider.hasStorage) return const _NeedsStorage();
    if (!provider.isRead) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: provider.refresh,
      child: provider.isEmpty
          ? const _Empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
              children: [
                for (final line in provider.ideas)
                  _LineTile(line: line, kind: _Kind.idea),
                if (provider.todos.isNotEmpty) ...[
                  _Section(
                      title: l10n.backlogSectionTodos,
                      count: provider.todos.length),
                  for (final line in provider.todos)
                    _LineTile(
                      line: line,
                      kind: _Kind.todo,
                      isOpen: openBodies.contains(_bodyKeyOf(line)),
                      onToggle: () => onToggleBody(line),
                    ),
                ],
              ],
            ),
    );
  }
}

/// What a listed line is, which decides the actions offered on it and how
/// loudly it is shown.
enum _Kind { idea, todo }

/// One line of the file, with what can be made of it.
///
/// The line is shown as the file holds it, marks and indentation included: the
/// mark is the truth about the line, and the list it stands under is what the
/// rule makes of it. Tapping the row opens the same menu as its icon, so a row
/// is not a thing that has to be aimed at.
///
/// What is written under a todo stands under it here too, rendered as the day
/// renders it and folded to one line of itself: the body of a thought is the
/// part worth reading twice, and a list that showed all of it would be a list
/// nobody scrolls. [BodyMarkdown] is the doing of it, and the row above staying
/// the file's own text is the other half of the bargain - a screen renders a
/// line for a person to read, the editor holds it as written, and *find it in
/// the file* is how you get from one to the other.
class _LineTile extends StatefulWidget {
  final BacklogLine line;
  final _Kind kind;

  /// Whether this todo's body is open, and the way to ask for the other way.
  /// Only a todo can have a body, and only a body with something after its
  /// first line has anything to fold, so an idea passes neither.
  final bool isOpen;
  final VoidCallback? onToggle;

  const _LineTile({
    required this.line,
    required this.kind,
    this.isOpen = false,
    this.onToggle,
  });

  @override
  State<_LineTile> createState() => _LineTileState();
}

class _LineTileState extends State<_LineTile> {
  final GlobalKey<PopupMenuButtonState<dynamic>> _menu = GlobalKey();

  /// An idea another program marked - a note, a log, an event - is left with
  /// the mark it has. Two marks on one line mean nothing, and the one it
  /// carries belongs to whoever wrote it, to be taken to a day that reads it.
  bool get _markedByAnother {
    final text = widget.line.text;
    return MarkdownParser.isNoteLine(text) ||
        MarkdownParser.isLogLine(text) ||
        MarkdownParser.isEventLine(text);
  }

  /// A todo the pile's owner has ticked off. There is nothing left to give a
  /// day about it, which is why the menu says so rather than moving a finished
  /// todo about the calendar.
  bool get _done {
    final parsed = MarkdownParser.parseTasks(widget.line.text);
    return parsed.length == 1 && parsed.single.isCompleted;
  }

  Future<void> _apply(BacklogProvider provider, _Action action) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final line = widget.line;
    switch (action) {
      case _Action.markTodo:
        // The row itself answers this one: the line stays in the file and
        // moves down to the todos, where the eye is already looking.
        await provider.markTodo(line);
      case _Action.schedule:
        await _schedule(provider, line);
      case _Action.find:
        // The door to the file itself, opened on the line: for the thought
        // whose fix is a paragraph rather than a mark, and for the line whose
        // meaning is somewhere in what the pile holds around it.
        await openBacklogFile(context, provider, line: line);
      case _Action.remove:
        final block = provider.blockOf(line);
        final result = await provider.remove(line);
        if (!mounted || result != BacklogEdit.written) {
          if (mounted && result == BacklogEdit.refused) {
            messenger.showSnackBar(
                SnackBar(content: Text(l10n.backlogRefused)));
          }
          return;
        }
        // Asked with no question first, so the undo is the whole safety net:
        // the block goes back word for word, where it stood.
        messenger.showSnackBar(undoSnackBar(
          message: l10n.backlogDeleted(line.text),
          undoLabel: l10n.commonUndo,
          onPressed: () => provider.restore(line, block),
        ));
    }
  }

  /// Gives a todo a day: the day's own picker, and the day's own way of taking
  /// a line - the todo arrives in that day's todos chapter with whatever the
  /// pile holds written under it.
  ///
  /// The day is written first and the pile second, because the two ways this
  /// can be interrupted are not alike: a todo taken out of the pile and never
  /// written to a day is a todo lost, while one left in the pile as well is a
  /// todo in two places, findable in either and settled by the Undo below.
  ///
  /// Nothing stays in the pile to say where the todo went. A line left behind
  /// here reads as unprocessed - it is no todo and no header - so a trace would
  /// nag for the very todo it reports.
  Future<void> _schedule(BacklogProvider provider, BacklogLine line) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    // Taken before anything is waited for: the words and the colour belong to
    // this frame, and a day's write outlasts it.
    final errorColour = Theme.of(context).colorScheme.error;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // From today, where the day's postpone picker starts from tomorrow: a todo
    // chosen out of the pile can be done this same day.
    final to = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(now.year + 100, 12, 31),
      helpText: l10n.todoPostponeHelp,
    );
    if (to == null || !mounted) return;

    final dailyFileProvider = context.read<DailyFileProvider>();
    final settings = context.read<ThemeProvider>();
    // Asked for before the day is written: the pile may move under the person
    // while the day is being written, and the words of the block are what both
    // the day and the Undo need.
    final block = provider.blockOf(line);
    final task = provider.todoOf(line);
    if (task == null) {
      // A line the rule calls a todo and a day reads nothing of: `- [ ]` with
      // no words on it has no day to be given.
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.backlogScheduleNothing)));
      return;
    }
    final date = '${to.year}${to.month.toString().padLeft(2, '0')}'
        '${to.day.toString().padLeft(2, '0')}';
    final shown = DateFormat('EEE d MMM', l10n.dateLocale).format(to);
    try {
      await dailyFileProvider.addTodo(
        date,
        task,
        template: settings.dailyTemplate,
        todoHeaderRegex: settings.todoHeaderRegex,
        shape: settings.dayShape,
      );
    } catch (e) {
      Log.e('❌ BacklogView: the day could not be written', error: e);
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.backlogWriteFailed('$e')),
        backgroundColor: errorColour,
      ));
      return;
    }
    final left = await provider.remove(line);
    if (!mounted) return;
    Future<void> undo() async {
      // The pile first here too: put back where it came from, and only then
      // taken out of the day, so an interruption leaves the todo on a screen
      // rather than in no file at all.
      await provider.restore(line, block);
      await dailyFileProvider.takeTodoOut(date, task.text);
    }

    if (left == BacklogEdit.refused) {
      // The day has it, and so does the pile: the pile was read again and shows
      // it, which is the one thing a person can do anything about.
      messenger.showSnackBar(undoSnackBar(
        message: l10n.backlogScheduledInBoth(shown),
        undoLabel: l10n.commonUndo,
        onPressed: undo,
      ));
      return;
    }
    messenger.showSnackBar(undoSnackBar(
      message: l10n.backlogScheduled(shown),
      undoLabel: l10n.commonUndo,
      onPressed: undo,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isIdea = widget.kind == _Kind.idea;
    // A ticked todo in the pile is dealt with and still in the file, and it reads
    // struck through here exactly as it does in the day it was ticked in.
    final done = MarkdownParser.isDoneTodoLine(widget.line.text);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _menu.currentState?.showButtonMenu(),
        child: Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: 10, horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.line.text,
                        // A line is one thought, but a thought piped in from
                        // elsewhere can be a long one: three lines of it, and
                        // the file holds the rest for whoever opens it.
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: paragraphDirectionOf(widget.line.text),
                        style: (isIdea
                                ? theme.textTheme.bodyLarge
                                : theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant))
                            ?.copyWith(
                                decoration:
                                    done ? TextDecoration.lineThrough : null),
                      ),
                      // What is written under the todo, rendered as the day
                      // renders it - one line of it shown, the rest behind a tap
                      // of the whole of it. The row above stays the file's own
                      // text, because the mark on a line is the truth about that
                      // line and `- [ ]` rendered is a bullet with nothing said
                      // of what it holds; the file is a tap away for whoever
                      // wants the text itself.
                      if (widget.line.hasBody)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: BodyMarkdown(
                            data: widget.line.bodyText,
                            done: done,
                            indent: 22,
                            isExpanded: widget.isOpen,
                            onToggle: widget.onToggle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<_Action>(
                key: _menu,
                icon: const Icon(Icons.more_vert),
                tooltip: l10n.backlogLineMenu,
                onSelected: (action) =>
                    _apply(context.read<BacklogProvider>(), action),
                itemBuilder: (context) => [
                  if (isIdea)
                    PopupMenuItem<_Action>(
                      // Greyed with its reason rather than left out: a person
                      // who asks for a todo on a line that carries somebody
                      // else's mark is owed the answer, not silence.
                      value: _Action.markTodo,
                      enabled: !_markedByAnother,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.backlogMarkTodo),
                          if (_markedByAnother)
                            Text(
                              l10n.backlogMarkedByAnother,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline),
                            ),
                        ],
                      ),
                    ),
                  if (!isIdea)
                    PopupMenuItem<_Action>(
                      // The todo's way out of the pile: the day's picker and the
                      // day's own chapter. A ticked todo has nothing left to
                      // give a day, so the entry says so rather than moving a
                      // finished thing about the calendar.
                      value: _Action.schedule,
                      enabled: !_done,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.backlogSchedule),
                          if (_done)
                            Text(
                              l10n.backlogScheduleDone,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline),
                            ),
                        ],
                      ),
                    ),
                  PopupMenuItem<_Action>(
                    value: _Action.find,
                    child: Text(l10n.backlogFindLine),
                  ),
                  PopupMenuItem<_Action>(
                    value: _Action.remove,
                    child: Text(l10n.backlogDelete),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What a row's menu offers. The marks one of them writes are the day's own, so
/// a line dealt with here is dealt with the same way in the app that reads the
/// file next, and in the one that piped it in.
enum _Action { markTodo, schedule, find, remove }

/// A section's name and how many lines it holds, over the lines it names.
class _Section extends StatelessWidget {
  final String title;
  final int count;

  const _Section({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
      child: Text(
        '$title · $count',
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.outline,
        ),
      ),
    );
  }
}

/// The pile when the file holds neither an idea nor a todo. Said plainly: an
/// empty inbox is a good state, and it is worth telling from one that has only
/// structure in it.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        // The empty words in the middle of the space the list would have had,
        // and still pullable: an empty pile is exactly when a person pulls to
        // ask whether the world has written anything since.
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox_outlined,
                    size: 56, color: theme.colorScheme.outline),
                const SizedBox(height: 12),
                Text(l10n.backlogEmpty, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    l10n.backlogEmptyHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// No storage folder, so no file: the pile cannot be looked at, and the words
/// about an empty one would be a promise this screen cannot keep. The app's
/// banner says the same thing from above; this is the tab answering when it is
/// the one asked.
class _NeedsStorage extends StatelessWidget {
  const _NeedsStorage();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(l10n.backlogNoStorage,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

/// A pile that could not be read, said as such: an empty backlog and an
/// unreadable one look alike, and are nothing alike.
class _Unreadable extends StatelessWidget {
  final BacklogProvider provider;

  const _Unreadable({required this.provider});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(l10n.backlogUnreadable,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              provider.error ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: provider.refresh,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
