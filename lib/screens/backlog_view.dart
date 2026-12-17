import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/utils/text_direction.dart';
import 'package:planetxt/widgets/backlog_editor.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

/// The pile of what has no day yet: the lines no one has dealt with, their
/// ways out, and the file itself one tap away.
///
/// The tab is the prompt, so it is the prompt alone: what waits is at the top
/// with what can be done about it, and the count the bottom bar's dot carries
/// is the same number this screen says. Nothing here is dismissed - the dot
/// falls as the lines do, and a line stays on this screen until it is marked,
/// moved or written out.
///
/// Three lists, in the order the rule reads them: what waits, what was put
/// aside behind a `>`, and what the file already holds as a todo. The last is
/// quiet by the rule and shown all the same, because a line this tab has just
/// marked has to move somewhere the eye can follow rather than off the screen.
class BacklogView extends StatefulWidget {
  const BacklogView({super.key});

  @override
  State<BacklogView> createState() => _BacklogViewState();
}

class _BacklogViewState extends State<BacklogView> {
  @override
  void initState() {
    super.initState();
    // Every tab stays alive behind the one that shows, so this is reached only
    // when nothing else has asked for the file: a first frame that has not
    // looked yet would otherwise say "nothing waits" about a pile it has not
    // read.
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
              Expanded(child: _Body(provider: provider)),
            ],
          ),
          // Quick add: a thought with no day belongs in the pile, and the
          // dot counts it in the same second. Floating, as in the notes, so
          // the lines have the height and the last of them can be scrolled
          // out from under it.
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              onPressed: () => _addLine(provider),
              tooltip: l10n.backlogAddButton,
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }

  /// Ask for a line and put it at the end of the file.
  Future<void> _addLine(BacklogProvider provider) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => const _AddDialog(),
    );
    if (!mounted || text == null) return;
    if (text.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.backlogAddEmpty)));
      return;
    }
    await provider.append(text);
    if (!mounted) return;
    // Said rather than left to the dot, which is on a tab the person may
    // already have left: the line is in the file, and it is waiting.
    messenger.showSnackBar(SnackBar(content: Text(l10n.backlogAddDone)));
  }
}

/// The line asked for by the add button. It owns the field's controller: the
/// dialogue's route outlives the answer by the length of its closing
/// animation, and a controller handed in from outside is disposed while that
/// animation is still reading it.
class _AddDialog extends StatefulWidget {
  const _AddDialog();

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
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

/// The tab's own header: what the pile is, how much of it waits, and the two
/// doors - the file, and a fresh read of it.
class _Header extends StatelessWidget {
  final BacklogProvider provider;

  const _Header({required this.provider});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      // The same margins as the notes' search field, so the tabs' content
      // starts in one line. No title of its own height: the count says what
      // a title would, and says it anew on every read.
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
                    l10n.backlogWaiting(provider.waitingCount),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: provider.hasWaiting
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
            onPressed: () => _openFile(context, provider),
            tooltip: l10n.backlogEditFile,
            icon: const Icon(Icons.edit_note),
          ),
        ],
      ),
    );
  }

  /// The file in the editor. Read again first: the editor's saves are checked
  /// against what it was opened with, and a piped line since the last read
  /// should be in the text the person is about to edit rather than discovered
  /// by the save that would have erased it.
  Future<void> _openFile(BuildContext context, BacklogProvider provider) async {
    final navigator = Navigator.of(context);
    await provider.refresh();
    if (!context.mounted) return;
    navigator.push(MaterialPageRoute(
      // Rebuilt with the file's latest content, so the editor can reload
      // after a change this app did not make.
      builder: (context) => Selector<BacklogProvider, String>(
        selector: (_, p) => p.content,
        builder: (context, content, _) => BacklogEditor(
          content: content,
          onSave: (c, expected) => provider.save(c, expected: expected),
          onAutoSave: (c, expected) => provider.save(c, expected: expected),
          onSaveCopy: provider.saveConflictCopy,
        ),
      ),
    ));
  }
}

/// The three lists, the empty pile, and what a pile that cannot be read says.
class _Body extends StatelessWidget {
  final BacklogProvider provider;

  const _Body({required this.provider});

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
          ? _Empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
              children: [
                for (final line in provider.waiting)
                  _LineTile(line: line, kind: _Kind.waiting),
                if (provider.aside.isNotEmpty) ...[
                  _Section(
                      title: l10n.backlogSectionAside,
                      count: provider.aside.length),
                  for (final line in provider.aside)
                    _LineTile(line: line, kind: _Kind.aside),
                ],
                if (provider.todos.isNotEmpty) ...[
                  _Section(
                      title: l10n.backlogSectionTodos,
                      count: provider.todos.length),
                  for (final line in provider.todos)
                    _LineTile(line: line, kind: _Kind.dealtWith),
                ],
              ],
            ),
    );
  }
}

/// What a listed line is, which is what decides the actions offered on it and
/// how loudly it is shown.
enum _Kind { waiting, aside, dealtWith }

/// One line of the file, with what can be done about it.
///
/// The line is shown as the file holds it, marks and indentation included: the
/// mark is the truth about the line, and the section it stands under is what
/// the rule makes of it. Tapping the row opens the same menu as its icon, so a
/// row is not a thing that has to be aimed at.
class _LineTile extends StatefulWidget {
  final BacklogLine line;
  final _Kind kind;

  const _LineTile({required this.line, required this.kind});

  @override
  State<_LineTile> createState() => _LineTileState();
}

class _LineTileState extends State<_LineTile> {
  final GlobalKey<PopupMenuButtonState<dynamic>> _menu = GlobalKey();

  Future<void> _apply(BacklogProvider provider, _Action action) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final BacklogEdit result;
    switch (action) {
      case _Action.markTodo:
        result = await provider.markTodo(widget.line);
      case _Action.putAside:
        result = await provider.putAside(widget.line);
      case _Action.letWait:
        result = await provider.letWait(widget.line);
      case _Action.remove:
        final sure = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.backlogDeleteTitle),
            content: Text(l10n.backlogDeleteBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.commonDelete),
              ),
            ],
          ),
        );
        if (sure != true) return;
        result = await provider.remove(widget.line);
    }
    if (!mounted || result != BacklogEdit.refused) return;
    // The line the screen held is not the line the file holds. Saying so is
    // the whole difference between a tab that was overruled and one that
    // quietly did nothing.
    messenger.showSnackBar(SnackBar(content: Text(l10n.backlogRefused)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final waiting = widget.kind == _Kind.waiting;
    final actions = <_Action>[
      if (waiting) _Action.markTodo,
      if (waiting || widget.kind == _Kind.dealtWith) _Action.putAside,
      if (widget.kind == _Kind.aside) _Action.letWait,
      _Action.remove,
    ];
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
                  child: Text(
                    widget.line.text,
                    // A line is one thought, but a thought piped in from
                    // elsewhere can be a long one: three lines of it, and the
                    // file holds the rest for whoever opens it.
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textDirection: paragraphDirectionOf(widget.line.text),
                    style: waiting
                        ? theme.textTheme.bodyLarge
                        : theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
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
                  for (final action in actions)
                    PopupMenuItem<_Action>(
                      value: action,
                      child: Text(action._label(l10n)),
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

/// What a row's menu offers. The mark each one writes is the file's own, so a
/// line dealt with here is dealt with the same way in the app that reads the
/// file next, and in the one that piped it in.
enum _Action { markTodo, putAside, letWait, remove }

extension on _Action {
  String _label(AppLocalizations l10n) => switch (this) {
        _Action.markTodo => l10n.backlogMarkTodo,
        _Action.putAside => l10n.backlogPutAside,
        _Action.letWait => l10n.backlogLetWait,
        _Action.remove => l10n.backlogDelete,
      };
}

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

/// The pile when the file holds nothing to deal with. Said plainly: an empty
/// inbox is a good state, and it is worth telling from one that has only
/// structure in it - which the lists above do show.
class _Empty extends StatelessWidget {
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
                Text(l10n.backlogEmpty,
                    style: theme.textTheme.titleMedium),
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
