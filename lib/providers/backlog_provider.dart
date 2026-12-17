import 'package:flutter/foundation.dart';
import 'package:planetxt/repositories/backlog_repository.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// The pile of what has no day yet, as one screen sees it and as the tab's
/// dot counts it.
///
/// The file is read again rather than cached: what the dot says is what the
/// file held the last time it was looked at, whether that was the monitor's
/// beat, a save from this app or the tab being opened. A count kept in a
/// cache is a count that can outlive the lines it counted, and the dot is
/// the one place in the app where being briefly wrong about a number is
/// worse than reading one small file.
///
/// The dot is state rather than news: it falls as the lines fall, and there
/// is nothing to dismiss. It cannot wait for its own tab to be opened
/// either - every tab is kept alive behind the one that shows - so the
/// monitor's beat refreshes it whatever is on screen.
class BacklogProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  late final BacklogRepository _repository = BacklogRepository(_storageService);

  String _content = '';
  DateTime? _modified;
  bool _read = false;
  bool _busy = false;
  String? _error;
  BacklogReading _reading = const BacklogReading(waiting: [], aside: []);

  BacklogProvider() {
    Log.i('🚀 BacklogProvider: Constructor called');
    // The file is written by other hands as much as this app's: another
    // program piping a line in, or the very same file opened as a note.
    FileMonitorService().onBacklogChanged = _onExternalChange;
  }

  /// The file's place, relative to the storage root, for a screen that wants
  /// to say where the pile is kept.
  String get path => _repository.path;

  /// The lines that wait, in the order the file holds them.
  List<BacklogLine> get waiting => _reading.waiting;

  /// The lines their owner put aside behind `>`, so that they are seen
  /// without waiting.
  List<BacklogLine> get aside => _reading.aside;

  /// How many lines wait: what the tab's dot reads, and the whole reason
  /// this file is read on a beat.
  int get waitingCount => _reading.waitingCount;

  /// Whether there is a dot to show at all.
  bool get hasWaiting => _reading.waiting.isNotEmpty;

  /// The whole file, as the last read had it. An edit writes this back, so
  /// a save carries the structure and the dealt-with lines along untouched.
  String get content => _content;

  /// Whether the file has been read once. Nothing read yet is not the same
  /// as an empty pile: the first is a screen that has not looked, the
  /// second a folder with nothing to deal with.
  /// When the file last changed, as the last read found it: null while
  /// there was no file to have a time.
  DateTime? get modified => _modified;

  bool get isRead => _read;

  bool get isBusy => _busy;

  /// What went wrong with the last read, if anything. An unreadable pile and
  /// an empty one look alike, and are not: saying so is the difference
  /// between a tab that lies and one that asks for help.
  String? get error => _error;

  /// The file as it stands. Quiet about a file that is not there - a folder
  /// with nothing to deal with has no reason to have met a backlog before -
  /// and patient about an unreadable one, which leaves [error] set rather
  /// than emptying what was there before.
  Future<void> refresh() async {
    _busy = true;
    notifyListeners();
    try {
      final read = await _repository.read();
      _content = read?.content ?? '';
      _modified = read?.modified;
      _reading = read?.reading ?? const BacklogReading(waiting: [], aside: []);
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

  /// Write [content] back, refusing to overwrite a file that changed since
  /// it was read: a line an outside program piped in is worth more than the
  /// edit that would have erased it.
  ///
  /// Answers the new content on a success, null when the file moved under
  /// the write - in which case what is in hand is what is now on disk, and
  /// the caller shows that rather than what it meant to write.
  Future<String?> save(String content) async {
    try {
      await _repository.write(content,
          expected: ExpectedContent(_read ? _content : null));
      _setContent(content);
      _error = null;
      return content;
    } on FileConflictException {
      Log.w('⚠️ BacklogProvider: the file changed on disk, so the write is '
          'refused');
      await refresh(); // what is there now is what the screen should show
      return null;
    } catch (e) {
      Log.e('❌ BacklogProvider: the backlog could not be written', error: e);
      rethrow;
    }
  }

  /// Take a waiting line out of the file, the one write the tab can promise
  /// before the ways out are written: [replacement] lines stand where it
  /// stood, none for a line that is simply gone. The lines after it move up
  /// or down, so a second edit asks for the file as it now stands rather
  /// than the index remembered before the first.
  Future<String?> replaceLine(int line, {List<String> replacement = const []}) {
    final lines = MarkdownParser.splitLines(_content);
    if (line < 0 || line >= lines.length) return Future.value(null);
    return save([
      ...lines.take(line),
      ...replacement,
      ...lines.skip(line + 1),
    ].join('\n'));
  }

  void _setContent(String content) {
    _content = content;
    _reading = Backlog.read(content);
    _read = true;
    notifyListeners();
  }

  /// The monitor's beat found the file moved: it says only that, so the file
  /// is read again rather than trusting what is in hand.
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
