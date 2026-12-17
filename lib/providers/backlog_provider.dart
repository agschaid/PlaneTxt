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
  BacklogReading _reading =
      const BacklogReading(waiting: [], aside: [], todos: []);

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

  /// The lines that wait, in the order the file holds them.
  List<BacklogLine> get waiting => _reading.waiting;

  /// The lines their owner put aside behind `>`, so that they are seen without
  /// waiting.
  List<BacklogLine> get aside => _reading.aside;

  /// The file's own todos: written down and dealt with, so the dot is quiet
  /// about them, and listed by the tab all the same.
  List<BacklogLine> get todos => _reading.todos;

  /// How many lines wait: what the tab's dot reads, and the whole reason this
  /// file is read on a beat.
  int get waitingCount => _reading.waitingCount;

  /// Whether there is a dot to show at all.
  bool get hasWaiting => _reading.waiting.isNotEmpty;

  /// Whether the file holds anything at all, which is what tells an empty
  /// backlog from one that has only structure and todos in it.
  bool get isEmpty => _reading.waiting.isEmpty && _reading.aside.isEmpty &&
      _reading.todos.isEmpty;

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
          const BacklogReading(waiting: [], aside: [], todos: []);
      _read = true;
      _error = null;
      Log.i('📥 BacklogProvider: $waitingCount line(s) waiting in $path');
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
  /// Only the newline the file may not end with is added; every line already
  /// there keeps its place, blanks included, since a blank line in someone's
  /// notes is theirs and not this append's to tidy away.
  Future<void> append(String text) {
    if (_content.isEmpty) return save(text);
    return save(_content.endsWith('\n') ? '$_content$text' : '$_content\n$text');
  }

  /// Mark [line] a todo, which is how a line a tool piped in stops waiting:
  /// the checkbox is what says someone has decided what the line is.
  Future<BacklogEdit> markTodo(BacklogLine line) =>
      editLine(line, Backlog.markTodo(line.text));

  /// Put [line] aside behind a `>`, the file's own mark for a line that is
  /// seen without waiting.
  Future<BacklogEdit> putAside(BacklogLine line) =>
      editLine(line, Backlog.putAside(line.text));

  /// Let [line] wait again: the marks it was hidden behind come off, and it
  /// returns to the top of the pile, where it naggingly belongs.
  Future<BacklogEdit> letWait(BacklogLine line) =>
      editLine(line, Backlog.letWait(line.text));

  /// Take [line] out of the file. The way out that a person means when they
  /// say they are done with a line: the other marks keep it, this one does
  /// not, so it is the one a screen asks about first.
  Future<BacklogEdit> remove(BacklogLine line) => editLine(line, null);

  /// Write [replacement] where [line] stood, null for taking the line away,
  /// and refuse the whole thing when the file no longer holds that line at
  /// that place.
  ///
  /// The line is checked rather than trusted: a screen shows an index it read
  /// a moment ago, and a piped line since then has moved every line below it.
  /// Writing on the strength of an index that is no longer true would mark
  /// somebody else's line, which is worse than not writing at all.
  Future<BacklogEdit> editLine(BacklogLine line, String? replacement) async {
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
    final updated = [
      ...lines.take(line.line),
      if (replacement != null) replacement,
      ...lines.skip(line.line + 1),
    ].join('\n');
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
