import 'package:flutter/foundation.dart';
import 'package:planetxt/repositories/backlog_repository.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// What asking the pile to change one of its lines answered.
enum BacklogEdit {
  /// The file holds the change.
  written,

  /// Nothing was written: the line the screen showed is not the line the file
  /// holds now. The pile has been read again, so the screen shows what is
  /// there, and says why its own edit did not happen.
  refused,

  /// Nothing was written because nothing would change - a line already marked
  /// the way was asked. A screen says nothing for this one rather than
  /// congratulating an edit that did not exist.
  unchanged,
}

/// The pile of what has no day yet, as one screen sees it and as the tab's
/// dot counts it.
///
/// The file is read again rather than cached: what the dot says is what the
/// file held the last time it was looked at, whether that was the monitor's
/// beat, a save from this app or the tab being opened. A count kept in a
/// cache is a count that can outlive the lines it counted, and the dot is the
/// one place in the app where being briefly wrong about a number is worse than
/// one small read.
///
/// The dot is state rather than news: it falls as the lines fall, and there is
/// nothing to dismiss. It cannot wait for its own tab to be opened either -
/// every tab is kept alive behind the one that shows - so the monitor's beat
/// refreshes it whatever is on screen.
class BacklogProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  late final BacklogRepository _repository =
      BacklogRepository(_storageService);

  String _content = '';

  /// What the last read found on disk: null when there was no file at all,
  /// which is a different thing from a file of nothing. A write is checked
  /// against it, and a first line written to a folder that never met a
  /// backlog expects the file to be missing rather than empty.
  String? _onDisk;
  DateTime? _modified;
  bool _read = false;
  bool _busy = false;
  String? _error;
  BacklogReading _reading = const BacklogReading(ideas: [], todos: []);

  BacklogProvider() {
    Log.i('🚀 BacklogProvider: Constructor called');
    // The file is written by other hands as much as this app's: another
    // program piping a line in, or the very same file opened as a note.
    FileMonitorService().onBacklogChanged = _onExternalChange;
  }

  /// The file's place, relative to the storage root, for a screen that wants
  /// to say where the pile is kept.
  String get path => _repository.path;

  /// Whether there is a storage folder for the file to live in at all. An
  /// unreadable pile and an empty one look alike, and a folder that has not
  /// been chosen yet is a third: the tab says which of the three it is facing
  /// rather than calling them all an empty backlog.
  bool get hasStorage => _storageService.store != null;

  /// The ideas: lines nobody has turned into anything yet, in the order the
  /// file holds them. These are what the tab is for and what its dot counts.
  List<BacklogLine> get ideas => _reading.ideas;

  /// The todos: actionable, and with no day because no day has been chosen.
  /// The dot says nothing about these, and the tab lists them because they are
  /// what an idea becomes, and a person watching an idea promoted wants to see
  /// it arrive rather than vanish.
  List<BacklogLine> get todos => _reading.todos;

  /// How many ideas there are: what the tab's dot reads, and the whole reason
  /// this file is read on a beat.
  int get ideaCount => _reading.ideaCount;

  /// Whether there is a dot to show at all.
  bool get hasIdeas => _reading.ideas.isNotEmpty;

  /// Whether the file holds either kind of line at all, which is what tells an
  /// empty backlog from one that has only structure in it.
  bool get isEmpty => _reading.ideas.isEmpty && _reading.todos.isEmpty;

  /// The whole file, as the last read had it. An edit writes this back, so a
  /// save carries the structure and the dealt-with lines along untouched.
  String get content => _content;

  /// When the file last changed, as the last read found it; null while there
  /// was no file to have a time.
  DateTime? get modified => _modified;

  /// Whether the file has been read once. Nothing read yet is not the same as
  /// an empty pile: the first is a screen that has not looked, the second a
  /// folder with nothing to deal with.
  bool get isRead => _read;

  bool get isBusy => _busy;

  /// What went wrong with the last read, if anything. An unreadable pile and
  /// an empty one look alike, and are not: saying so is the difference between
  /// a tab that lies and one that asks for help.
  String? get error => _error;

  /// The file as it stands. Quiet about a file that is not there - a folder
  /// with nothing to deal with has no reason to have met a backlog before -
  /// and patient about an unreadable one, which leaves [error] set rather than
  /// emptying what was there before.
  Future<void> refresh() async {
    _busy = true;
    notifyListeners();
    try {
      final read = await _repository.read();
      _content = read?.content ?? '';
      _onDisk = read?.content;
      _modified = read?.modified;
      _reading = read?.reading ??
          const BacklogReading(ideas: [], todos: []);
      _read = true;
      _error = null;
      Log.i('📥 BacklogProvider: $ideaCount idea(s), ${todos.length} todo(s) '
          'in $path');
    } catch (e) {
      _error = e is FileOperationException ? e.message : e.toString();
      Log.e('❌ BacklogProvider: the backlog could not be read', error: e);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Write [content] over the file, checked against what this provider last
  /// read. Throws [FileConflictException] when the file changed since, with
  /// what is on disk now: the editor's own conflict dialogue is built on that,
  /// and it is the honest answer here more than anywhere else in the app - a
  /// line another program piped in is worth more than the save that would
  /// erase it.
  ///
  /// The screen's line edits go through [editLine] instead, which takes the
  /// refusal and refreshes rather than asking a person to settle a race they
  /// did not know they were in.
  Future<void> save(String content, {ExpectedContent? expected}) async {
    try {
      await _repository.write(
        content,
        expected: expected ?? ExpectedContent(_onDisk),
      );
      _setContent(content);
      _error = null;
    } catch (e) {
      Log.e('❌ BacklogProvider: the backlog could not be written', error: e);
      rethrow;
    }
  }

  /// Keep [content] as a second file beside the pile, for the version that
  /// loses a conflict: the editor's "keep both" answer, and the one it takes
  /// by itself when its text is unsaved as the route closes.
  Future<String> saveConflictCopy(String content) =>
      _repository.writeConflictCopy(content);

  /// Put [text] at the end of the pile. Quick add sends a line with no day
  /// here, and the count the dot reads moves in the same breath as the save: a
  /// dot that lags the keyboard stops being trusted.
  ///
  /// Only the breaks the file needs are added; every line already there keeps
  /// its place, blanks included, since a blank line in someone's notes is theirs
  /// and not this append's to tidy away. The result ends with a break of its
  /// own, which is not tidiness: this is a file other programs append to with
  /// `>>` and `tee -a`, and those write after the last byte. A last line left
  /// without a break would take their line into itself, and one thought
  /// swallowed into another is the one thing a shape every program can read
  /// exists to avoid. The command line ends its writes the same way for the
  /// same reason.
  Future<void> append(String text) {
    final body = _content.isEmpty
        ? ''
        : _content.endsWith('\n')
            ? _content
            : '$_content\n';
    return save('$body$text\n');
  }

  /// Make [line] a todo, which is what the tab does with an idea its owner has
  /// turned into something actionable. An idea that carries another program's
  /// mark - a note, a log, an event - is left as it stands and answers
  /// [BacklogEdit.unchanged], because two marks on one line mean nothing.
  Future<BacklogEdit> markTodo(BacklogLine line) =>
      editLine(line, Backlog.markTodo(line.text));

  /// The lines [line] holds: itself and, for a todo, everything indented under
  /// it. An idea holds nothing - the line beneath an idea is an idea of its own
  /// - so its block is the single line.
  ///
  /// A screen asks this before it asks for a line to be taken away, and keeps
  /// the answer for the Undo: what a todo holds travels with it, out of the pile
  /// and back into it, rather than being left behind to nag as a thought nobody
  /// wrote down on its own.
  List<String> blockOf(BacklogLine line) => Backlog.blockOf(_content, line);

  /// [line] as a day reads it - its text and what it holds - or null when the
  /// line is no todo, which is what telling the pile's ideas from its todos
  /// means before one of them is given a day.
  TaskItem? todoOf(BacklogLine line) => Backlog.todoFor(_content, line);

  /// Take [line] and whatever it holds out of the file. A delete asks no
  /// question: triage happens forty times in a sitting and a question answered
  /// forty times is a wall. The screen that asked is the one offering Undo, with
  /// [restore].
  Future<BacklogEdit> remove(BacklogLine line) =>
      _removeBlock(blockOf(line), line.line, line.text);

  /// Put [block] back where it stood, which is the Undo of a delete and of
  /// giving a todo a day.
  ///
  /// The index is the one the line had when it was taken out. A line piped in
  /// since then has moved everything below it down by one, and the block lands a
  /// line away from where it stood rather than at the end of the file - close
  /// enough for a pile of thoughts, and better than refusing the Undo of a block
  /// this app still holds word for word. What is checked is the file, as ever: a
  /// write that would land on a file this provider has not read is refused.
  Future<BacklogEdit> restore(BacklogLine line, List<String> block) async {
    if (block.isEmpty) return BacklogEdit.unchanged;
    if (_content.isEmpty) {
      await save(_asFile(block));
      return BacklogEdit.written;
    }
    final lines = MarkdownParser.splitLines(_content);
    final at = line.line.clamp(0, lines.length);
    if (at < lines.length && lines[at] == block.first) {
      return BacklogEdit.unchanged; // it never left, or it was put back once
    }
    final updated = _asFile([
      ...lines.take(at),
      ...block,
      ...lines.skip(at),
    ]);
    try {
      await save(updated);
      return BacklogEdit.written;
    } on FileConflictException {
      Log.w('⚠️ BacklogProvider: the file changed on disk, so the line is '
          'not put back');
      await refresh();
      return BacklogEdit.refused;
    }
  }

  /// [block] taken out of the file at [at], and refused when the file does not
  /// hold that whole block at that place.
  ///
  /// The whole block is checked rather than its first line: a piped line written
  /// under the todo since the read would otherwise be dropped along with it,
  /// which is a thought lost on the way to deleting another.
  Future<BacklogEdit> _removeBlock(
      List<String> block, int at, String head) async {
    final lines = MarkdownParser.splitLines(_content);
    if (block.isEmpty ||
        at < 0 ||
        at >= lines.length ||
        lines[at] != head ||
        lines.length < at + block.length ||
        lines.skip(at).take(block.length).join('\n') != block.join('\n')) {
      Log.w('⚠️ BacklogProvider: the file moved under an edit of line $at, '
          'so it is refused');
      await refresh();
      return BacklogEdit.refused;
    }
    final updated = _asFile([
      ...lines.take(at),
      ...lines.skip(at + block.length),
    ]);
    try {
      await save(updated);
      return BacklogEdit.written;
    } on FileConflictException {
      Log.w('⚠️ BacklogProvider: the file changed on disk, so the edit is '
          'refused');
      await refresh(); // what is there now is what the screen should show
      return BacklogEdit.refused;
    }
  }

  /// Write [replacement] where [line] stood, and refuse the whole thing when the
  /// file no longer holds that line at that place.
  ///
  /// The line is checked rather than trusted: a screen shows an index it read
  /// a moment ago, and a piped line since then has moved every line below it.
  /// Writing on the strength of an index that is no longer true would mark
  /// somebody else's line, which is worse than not writing at all.
  Future<BacklogEdit> editLine(BacklogLine line, String replacement) async {
    final lines = MarkdownParser.splitLines(_content);
    if (line.line < 0 ||
        line.line >= lines.length ||
        lines[line.line] != line.text) {
      Log.w('⚠️ BacklogProvider: the file moved under an edit of line '
          '${line.line}, so it is refused');
      await refresh();
      return BacklogEdit.refused;
    }
    if (replacement == line.text) return BacklogEdit.unchanged;
    final updated = _asFile([
      ...lines.take(line.line),
      replacement,
      ...lines.skip(line.line + 1),
    ]);
    try {
      await save(updated);
      return BacklogEdit.written;
    } on FileConflictException {
      Log.w('⚠️ BacklogProvider: the file changed on disk, so the edit is '
          'refused');
      await refresh(); // what is there now is what the screen should show
      return BacklogEdit.refused;
    }
  }

  /// [lines] as the file holds them: one line each, and a break after the last
  /// one when there is a last one.
  ///
  /// The break is not tidiness. This is a file other programs append to - a
  /// shell's `>>`, `tee -a`, a script piping a line in - and those write after
  /// the last byte rather than after the last line. A last line left without a
  /// break of its own would take their line into itself, and one thought
  /// swallowed into another is the one thing a shape every program can read
  /// exists to avoid. Every write of the pile goes through here for that
  /// reason, except [append], which keeps the text it was given as it stands
  /// and adds the same break.
  ///
  /// [lines] usually comes from [MarkdownParser.splitLines] of the file, which
  /// counts the text after a final break as a line of its own - an empty one.
  /// Such a list has its break already in it, said as the empty last element,
  /// and adding another would give the pile a blank row to grow on every edit.
  String _asFile(List<String> lines) {
    if (lines.isEmpty) return '';
    final text = lines.join('\n');
    // A pile with no words in it is written as nothing at all: the empty last
    // element a split leaves behind is the file's break, not a row to keep.
    if (text.trim().isEmpty) return '';
    return text.endsWith('\n') ? text : '$text\n';
  }

  void _setContent(String content) {
    _content = content;
    _onDisk = content;
    _reading = Backlog.read(content);
    _read = true;
    notifyListeners();
  }

  /// The monitor's beat found the file moved: it says only that, so the file is
  /// read again rather than trusting what is in hand.
  Future<void> _onExternalChange() async {
    Log.i('📥 BacklogProvider: the file moved on disk, reading it again');
    await refresh();
  }

  @override
  void dispose() {
    if (FileMonitorService().onBacklogChanged == _onExternalChange) {
      FileMonitorService().onBacklogChanged = null;
    }
    super.dispose();
  }
}
