import 'dart:async';

import 'package:flutter/material.dart';
import 'package:planetxt/repositories/daily_repository.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/notification_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/services/widget_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// Cached parse result for one daily file. The [contentHash] is used to
/// detect when [content] has changed and invalidate.
class _ParsedDaily {
  final int contentHash;
  final List<TaskItem> tasks;
  final List<CalendarEvent> events; // in their day order

  /// Free text split with [rules], computed on first use.
  FreeTextRules? rules;
  FreeText? freeText;
  _ParsedDaily(this.contentHash, this.tasks, this.events);
}

class DailyFileProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  late DailyRepository _dailyRepository;

  List<DailyFile> _dailyFiles = [];
  // Index of the same files keyed by date for O(1) lookup.
  final Map<String, DailyFile> _byDate = {};
  // Memoised task/event parsing per date — invalidated by content hash.
  final Map<String, _ParsedDaily> _parseCache = {};
  String _selectedDate = '';
  String? _lastWidgetUpdateDate;
  Timer? _widgetUpdateTimer;
  static const Duration _widgetUpdateInterval = Duration(minutes: 30);

  // Debounce for post-save side work (notifications + home-screen widget):
  // autosave fires every 500ms while typing, but rescheduling notifications
  // and pushing the widget only needs to happen once the burst settles.
  final Map<String, Timer> _postSaveTimers = {};
  static const Duration _postSaveDebounce = Duration(seconds: 2);

  DailyFileProvider() {
    Log.i('🚀 DailyFileProvider: Constructor called');
    _dailyRepository = DailyRepository(_storageService);
    FileMonitorService().onDailyFileChanged = _onExternalFileChanged;
  }

  List<DailyFile> get dailyFiles => List.unmodifiable(_dailyFiles);

  /// Conflict copies of daily files found by the last scan.
  Set<String> get conflictFiles => _dailyRepository.conflictFiles;
  String get selectedDate => _selectedDate;

  // First full scan reads every daily file (slow on large folders and SAF
  // trees) - exposed so the UI can show a "building cache" indicator.
  bool _isBuildingCache = false;
  int _cacheProgressDone = 0;
  int _cacheProgressTotal = 0;
  bool get isBuildingCache => _isBuildingCache;
  int get cacheProgressDone => _cacheProgressDone;
  int get cacheProgressTotal => _cacheProgressTotal;

  // -- internal index/cache management ---------------------------------------

  void _replaceAllFiles(List<DailyFile> files) {
    _dailyFiles = files;
    _byDate
      ..clear()
      ..addEntries(files.map((f) => MapEntry(f.date, f)));
    // Drop cache entries for dates that no longer exist; keep the rest —
    // their hash check will detect any content changes.
    _parseCache.removeWhere((date, _) => !_byDate.containsKey(date));
  }

  void _upsertFile(DailyFile file) {
    final existing = _byDate[file.date];
    if (existing == null) {
      _dailyFiles = [..._dailyFiles, file]
        ..sort((a, b) => b.date.compareTo(a.date));
    } else {
      final idx = _dailyFiles.indexOf(existing);
      if (idx != -1) {
        _dailyFiles[idx] = file;
      } else {
        _dailyFiles = [..._dailyFiles, file]
          ..sort((a, b) => b.date.compareTo(a.date));
      }
    }
    _byDate[file.date] = file;
    _parseCache.remove(file.date);
  }

  _ParsedDaily? _getParsed(String date) {
    final file = _byDate[date];
    if (file == null || file.content.isEmpty) return null;
    final hash = file.content.hashCode;
    final cached = _parseCache[date];
    if (cached != null && cached.contentHash == hash) return cached;
    final tasks = MarkdownParser.parseTasks(file.content);
    final events = CalendarEvent.inDayOrder(
        MarkdownParser.parseEvents(date, file.content));
    final parsed = _ParsedDaily(hash, tasks, events);
    _parseCache[date] = parsed;
    return parsed;
  }

  /// Re-read one date from disk after an external change and update the UI.
  void _onExternalFileChanged(String date) {
    unawaited(() async {
      try {
        final fromDisk = await _dailyRepository.loadByDate(date);
        final existing = _byDate[date];
        if (fromDisk != null) {
          if (existing == null || existing.content != fromDisk.content) {
            Log.i(
                '📅 DailyFileProvider: External change detected for $date, refreshing');
            _upsertFile(fromDisk);
            notifyListeners();
          }
        } else if (existing != null) {
          Log.i(
              '📅 DailyFileProvider: Daily file for $date deleted externally');
          _byDate.remove(date);
          _parseCache.remove(date);
          _dailyFiles = _dailyFiles.where((f) => f.date != date).toList();
          notifyListeners();
        }
      } catch (e) {
        Log.e('❌ DailyFileProvider: Error refreshing $date after change',
            error: e);
      }
    }());
  }

  Future<void> loadDailyFiles({bool forceReload = false}) async {
    Log.i(
        '📅 DailyFileProvider: Loading daily files (forceReload: $forceReload)...');
    // No disk cache to restore from (first run, or storage location just
    // changed): every file gets read, which can take a while - surface it.
    final buildingCache = _dailyRepository.cacheSize == 0 || forceReload;
    if (buildingCache) {
      _isBuildingCache = true;
      _cacheProgressDone = 0;
      _cacheProgressTotal = 0;
      notifyListeners();
    }
    try {
      _replaceAllFiles(await _dailyRepository.loadAll(
        forceReload: forceReload,
        onProgress: buildingCache
            ? (done, total) {
                _cacheProgressDone = done;
                _cacheProgressTotal = total;
                notifyListeners();
              }
            : null,
      ));
      Log.i('📅 DailyFileProvider: Loaded ${_dailyFiles.length} daily files');

      // Notify the UI first; the home-screen widget can follow.
      notifyListeners();
      unawaited(_updateWidget());
    } catch (e) {
      Log.e('❌ DailyFileProvider: Error loading daily files', error: e);
      rethrow;
    } finally {
      if (buildingCache) {
        _isBuildingCache = false;
        notifyListeners();
      }
    }
  }

  /// Fast startup load: restore last-known content from disk cache and
  /// refresh today's file from disk, notifying listeners after each step.
  /// Does NOT do a full mtime sweep — call [loadDailyFiles] in the
  /// background afterwards to validate the rest of the history.
  Future<void> loadTodayPriority() async {
    Log.i('📅 DailyFileProvider: Priority-loading today...');
    try {
      // Stage A: in-memory list from disk cache (instant).
      final cached = await _dailyRepository.restoreFromDiskCache();
      if (cached.isNotEmpty) {
        _replaceAllFiles(cached);
        Log.i(
            '📅 DailyFileProvider: Restored ${cached.length} daily files from disk cache');
        notifyListeners();
      }

      // Stage B: refresh today from disk so it's never stale. An unreadable
      // file must not abort startup; opening it reports the error.
      final todayDate = getTodayDate();
      try {
        final todayFile = await _dailyRepository.loadByDate(todayDate);
        if (todayFile != null) {
          _upsertFile(todayFile);
        }
      } catch (e) {
        Log.e('❌ DailyFileProvider: Cannot read today\'s file', error: e);
      }

      // Notify the UI first; the home-screen widget update (disk read +
      // platform channel) must not delay first paint.
      notifyListeners();
      unawaited(_updateWidget());
      Log.i('📅 DailyFileProvider: Today-priority load complete');
    } catch (e) {
      Log.e('❌ DailyFileProvider: Error in today-priority load', error: e);
      rethrow;
    }
  }

  /// Incremental update - only load modified daily files
  Future<void> loadDailyFilesIncremental() async {
    Log.i('📅 DailyFileProvider: Loading incremental daily file changes...');
    try {
      _replaceAllFiles(await _dailyRepository.loadIncremental());
      Log.i(
          '📅 DailyFileProvider: Incremental load completed, ${_dailyFiles.length} total files');

      notifyListeners();
      unawaited(_updateWidget());
    } catch (e) {
      Log.e('❌ DailyFileProvider: Error in incremental daily file load',
          error: e);
      rethrow;
    }
  }

  /// With [expected], the save fails with [FileConflictException] when the
  /// file changed on disk since the caller read it.
  Future<void> saveDailyFile(BuildContext context, String date, String content,
          {ExpectedContent? expected}) =>
      _saveDaily(date, content, expected: expected);

  Future<void> _saveDaily(String date, String content,
      {ExpectedContent? expected}) async {
    try {
      Log.d('📅 DailyFileProvider: Saving daily file for $date');
      final dailyFile =
          await _dailyRepository.create(date, content, expected: expected);

      _upsertFile(dailyFile);

      // Tell FileMonitorService to skip this date (avoid cancel+reschedule race)
      FileMonitorService().markRecentlyScheduled(date);

      // Notifications + widget update are debounced: while the user types
      // (autosave every 500ms) only the last save of the burst triggers them.
      _postSaveTimers[date]?.cancel();
      _postSaveTimers[date] = Timer(_postSaveDebounce, () {
        _postSaveTimers.remove(date);
        unawaited(_scheduleEventNotifications(date, content));
        unawaited(_updateWidget());
        // Flush the disk cache: the startup fast path restores from it, and
        // on Android the process is often killed before the next full scan.
        unawaited(_dailyRepository.persistCache());
      });

      Log.d('📅 DailyFileProvider: Saved daily file for $date');
      notifyListeners();
    } catch (e) {
      Log.e('❌ DailyFileProvider: Error saving daily file', error: e);
      rethrow;
    }
  }

  /// Edits of one day run one after another: run together, each would
  /// take the other's write for an external change and start over.
  final Map<String, Future<Object?>> _updateQueues = {};

  /// Read the day's file from disk, apply [edit] and save the result,
  /// checked against what was read. If another app or a sync tool writes
  /// the file in between, [edit] is re-applied to that newer content
  /// instead of overwriting it. [template] seeds a day without a file;
  /// without one, a missing file is left alone. Edits of the same day wait
  /// for each other.
  ///
  /// [shape] grows the day the chapters it is missing before [edit] runs,
  /// for the changes asked for without opening the day's text: a quick-add,
  /// a carried todo, an imported event. Such a write puts a line where a
  /// chapter's header should stand, and a day without that header takes the
  /// line as prose or drops it at the end of the file. Grown and edited,
  /// the day is still written once. What the growing added comes back as a
  /// [DayRepair] - null when the day grew nothing, which is every day that
  /// already holds its chapters.
  Future<DayRepair?> updateDailyFile(
    String date,
    String Function(String content) edit, {
    String? template,
    DayShape? shape,
  }) {
    final next = (_updateQueues[date] ?? Future<void>.value())
        .catchError((Object _) {})
        .then((_) =>
            _updateDailyFile(date, edit, template: template, shape: shape));
    _updateQueues[date] = next;
    next.then((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_updateQueues[date], next)) _updateQueues.remove(date);
    });
    return next;
  }

  Future<DayRepair?> _updateDailyFile(
    String date,
    String Function(String content) edit, {
    String? template,
    DayShape? shape,
  }) async {
    const maxAttempts = 3;
    for (var attempt = 1;; attempt++) {
      final current = await getDailyFile(date);
      final base = current?.content ?? template;
      if (base == null) return null;
      // The chapters a blind write finds missing are grown first, so the
      // line it brings lands in a chapter the readers will find. A day that
      // holds them already is untouched here, which is what lets this stand
      // before every such write, however often it comes.
      final repair = shape?.repair(base);
      final updated = edit(repair?.content ?? base);
      if (current != null && updated == current.content) return null;
      try {
        await _saveDaily(date, updated,
            expected: ExpectedContent(current?.content));
        if (repair != null && repair.changed) {
          Log.i('📅 DailyFileProvider: Grew $date the chapters it was '
              'missing: ${repair.added.map((c) => c.name).join(', ')}');
          return repair;
        }
        return null; // the day held every chapter repair could bring
      } on FileConflictException {
        if (attempt >= maxAttempts) rethrow;
        Log.w('⚠️ DailyFileProvider: $date changed while editing, retrying');
      }
    }
  }

  /// Check ([done]) or uncheck [task] of [date], in the file as it is on
  /// disk.
  Future<void> setTodoDone(String date, TaskItem task, bool done) =>
      updateDailyFile(date,
          (content) => DailyContentHelper.setTodoDone(content, task, done));

  /// Writes the group of signs [task] carries in the day [date], and says
  /// whether the day still had it to write to: the same answer [hideTodo] gives,
  /// for the same reason - a folder can carry a todo away after its row was
  /// read, and a menu that promised to mark it would be lying.
  ///
  /// The whole group goes in rather than only the sign that was tapped, so the
  /// day keeps the single order the app writes in even for a line someone marked
  /// by hand in another one.
  Future<bool> setTodoMarks(String date, TaskItem task, Set<TodoMark> marks) =>
      _editDay(
          date, (content) => DailyContentHelper.setTodoMarks(content, task, marks));

  /// Puts one todo of [date] aside, and says whether the day had it to hide:
  /// a folder syncing underneath the screen can carry the todo away after the
  /// row was read, and a menu that promised to hide it would be lying.
  Future<bool> hideTodo(String date, TaskItem task) => _editDay(
      date, (content) => DailyContentHelper.hideTodo(content, task));

  /// Takes one todo of [date] back from behind the marks [hideTodo] wrote.
  Future<bool> showTodoAgain(String date, TaskItem task) => _editDay(
      date, (content) => DailyContentHelper.showTodoAgain(content, task));

  /// Sends one todo from [from] to [to], a later day, and says what the two
  /// days ended up holding.
  ///
  /// The day the todo is going to is written first, as a carried todo is: if
  /// that write fails the todo is still where it was, whereas a todo taken
  /// out first and not written second is a todo lost. The cost is the other
  /// interruption, which leaves the todo in both days - [TodoMove.leftInBoth]
  /// - rather than nowhere, and undoing the postponement puts it right.
  ///
  /// The day it came from is not grown any chapter - nothing is written where
  /// a chapter's header should stand, only a line taken away - while the day
  /// it went to is written without having been read, so [shape] grows its
  /// todos chapter first when that day lost it.
  Future<TodoMove> postponeTodo(
    String from,
    TaskItem task,
    String to, {
    required String template,
    required String todoHeaderRegex,
    DayShape? shape,
  }) async {
    // Asked of the day the todo belongs to before either day is written: a
    // row on the screen outlived its line when a folder carried the todo away,
    // and the answer to that is to say so, not to write a todo into a later
    // day that never had one.
    final day = await getDailyFile(from);
    if (day == null ||
        !DailyContentHelper.holdsUndoneTodo(day.content, task)) {
      return TodoMove.notThere;
    }
    await updateDailyFile(
      to,
      (content) => DailyContentHelper.insertAfterLastTodo(
          content, DailyContentHelper.todoBlock(task), todoHeaderRegex),
      template: template,
      shape: shape,
    );
    final marked = await _editDay(
        from, (content) => DailyContentHelper.markTodoMoved(content, task, to));
    return marked ? TodoMove.moved : TodoMove.leftInBoth;
  }

  /// Brings a todo [postponeTodo] sent away back to the day it came from: the
  /// note it left becomes the todo's line and body again, and the day it was
  /// sent to loses it.
  ///
  /// The day it came from speaks first: unless its note is still there to
  /// take back, nothing is taken out of the other day, so an undo that comes
  /// too late - the day merged, the todo moved on - changes no file at all
  /// rather than losing the todo on the way.
  Future<bool> undoPostpone(String from, TaskItem task, String to) async {
    final restored = await _editDay(
        from, (content) => DailyContentHelper.restoreMovedTodo(content, task));
    if (!restored) return false;
    // The copy this app wrote stands at the end of the day's todos, so the
    // undo asks for the last of them even when the day says the same twice.
    await _editDay(to, (content) => DailyContentHelper.removeUndoneTodos(
        content, [task.text], last: true));
    return true;
  }

  /// Writes one todo into [date]'s todos chapter, from wherever it was written
  /// before - today the backlog's pile, where a todo has waited long enough for
  /// someone to choose a day for it.
  ///
  /// The todo arrives with what was written under it, and [shape] grows the day
  /// the todos chapter when it lost it, so the line lands among its own kind
  /// rather than at the end of the file; [template] is what a day that does not
  /// exist yet is written from, which is the usual case for a day picked in a
  /// picker. A day that has no file and no template to be written from is left
  /// alone, as every blind write leaves it: what was asked is then simply not in
  /// any file, and the screen that asked says what it wrote.
  Future<void> addTodo(
    String date,
    TaskItem task, {
    required String template,
    required String todoHeaderRegex,
    DayShape? shape,
  }) =>
      updateDailyFile(
        date,
        (content) => DailyContentHelper.insertAfterLastTodo(
            content, DailyContentHelper.todoBlock(task), todoHeaderRegex),
        template: template,
        shape: shape,
      );

  /// Takes the todo [addTodo] wrote out of [date] again, which is the Undo of
  /// giving a todo a day: the copy this app wrote stands at the end of the
  /// day's todos, so the last todo saying that text is the one to take, even
  /// when the day says the same thing twice. What was indented under it goes
  /// with it, being its description.
  Future<bool> takeTodoOut(String date, String text) =>
      _editDay(date, (content) => DailyContentHelper.removeUndoneTodos(
          content, [text], last: true));

  /// [edit] applied to [date] through the day's own queue, and whether it
  /// had anything to write there. The writes of a todo's menu are blind ones
  /// like a quick-add is: the row was read a moment ago and the file may not
  /// be what it was, so each is told to change the todo it means or leave the
  /// day alone.
  Future<bool> _editDay(
      String date, String Function(String content) edit) async {
    var written = false;
    await updateDailyFile(date, (content) {
      final updated = edit(content);
      written |= updated != content;
      return updated;
    });
    return written;
  }

  /// The latest day before [date] that has undone todos, with them.
  ({String date, List<TaskItem> todos})? latestUndoneBefore(String date) {
    for (final file in _dailyFiles) {
      // Sorted newest first.
      if (file.date.compareTo(date) >= 0) continue;
      final undone = getTasks(file.date).where((t) => !t.isCompleted).toList();
      if (undone.isNotEmpty) return (date: file.date, todos: undone);
    }
    return null;
  }

  /// Move undone todos ([todosBySource]: source date to todos) from earlier
  /// days to [targetDate], following [carryOver]: [CarryOver.move] drops their
  /// lines where they were, [CarryOver.copy] leaves them standing, and
  /// [CarryOver.copyAndHide] puts them aside behind `>>` — the day shows them
  /// no more, the file keeps them to read. A todo arrives with what was
  /// indented under it, so its description is not left behind. The target is
  /// written first: if that fails, every todo is still in its source day. An
  /// interruption after it can leave a todo in both days, never in neither.
  Future<void> refillTodos(
    String targetDate,
    Map<String, List<TaskItem>> todosBySource, {
    required String template,
    required String todoHeaderRegex,
    DayShape? shape,
    CarryOver carryOver = CarryOver.move,
  }) async {
    final todos = todosBySource.values.expand((t) => t).toList();
    await updateDailyFile(
      targetDate,
      (content) {
        var updated = content;
        for (final todo in todos) {
          updated = DailyContentHelper.insertAfterLastTodo(
              updated, DailyContentHelper.todoBlock(todo), todoHeaderRegex);
        }
        return updated;
      },
      template: template,
      shape: shape,
    );

    // What the day each todo came from does with the line it handed over: a
    // copy is left standing, so there is nothing to write there at all. A
    // day losing a todo this way is not grown any chapter: nothing is added
    // where a chapter's header should stand, only lines taken away.
    if (carryOver == CarryOver.copy) return;
    for (final entry in todosBySource.entries) {
      final texts = [for (final todo in entry.value) todo.text];
      await updateDailyFile(entry.key, (content) {
        return carryOver == CarryOver.move
            ? DailyContentHelper.removeUndoneTodos(content, texts)
            : DailyContentHelper.hideUndoneTodos(content, texts);
      });
    }
    Log.i('📅 DailyFileProvider: Refilled ${todos.length} todo(s) '
        'to $targetDate');
  }

  Future<void> _scheduleEventNotifications(String date, String content) async {
    try {
      final notificationService = NotificationService();
      await notificationService.initialize();

      final events = MarkdownParser.parseEvents(date, content);

      await notificationService.cancelNotificationsForDate(date);

      var scheduled = 0;
      for (final event in events) {
        if (await notificationService.scheduleReminder(event)) scheduled++;
      }

      Log.i(
          '📅 DailyFileProvider: Scheduled $scheduled event notifications for $date');
    } catch (e) {
      Log.e('❌ DailyFileProvider: Error scheduling event notifications',
          error: e);
    }
  }

  void setSelectedDate(String date) {
    _selectedDate = date;
    Log.d('📅 DailyFileProvider: Selected date set to $date');
    notifyListeners();
  }

  /// Get daily file from memory cache only (fast, may be stale)
  DailyFile? getDailyFileFromCache(String date) => _byDate[date];

  /// Persist the repository disk cache now (e.g. when the app is paused).
  Future<void> persistCache() => _dailyRepository.persistCache();

  /// Get daily file, always checking disk for latest version
  /// Use this when you need to ensure you have the most recent data
  Future<DailyFile?> getDailyFile(String date) async {
    final fromDisk = await _dailyRepository.loadByDate(date);
    if (fromDisk != null) {
      final existing = _byDate[date];
      final changed = existing == null || existing.content != fromDisk.content;
      _upsertFile(fromDisk);
      if (changed) {
        Log.d('📅 DailyFileProvider: Loaded daily file for $date from disk');
        notifyListeners();
      }
      return fromDisk;
    }
    // Deleted on disk: drop the stale in-memory copy too, so nothing edits
    // or displays a file that no longer exists.
    if (_byDate.remove(date) != null) {
      _parseCache.remove(date);
      _dailyFiles = _dailyFiles.where((f) => f.date != date).toList();
      notifyListeners();
    }
    return null;
  }

  /// Alias for getDailyFile - loads from disk
  Future<DailyFile?> ensureDailyFileLoaded(String date) async {
    return getDailyFile(date);
  }

  String getTodayDate() {
    final now = DateTime.now();
    final date =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    Log.d('📅 DailyFileProvider: Today\'s date is $date');
    return date;
  }

  bool hasUndoneTodos(String date) =>
      _getParsed(date)?.tasks.any((t) => !t.isCompleted) ?? false;

  bool hasTodos(String date) => _getParsed(date)?.tasks.isNotEmpty ?? false;

  int getUndoneTodoCount(String date) =>
      _getParsed(date)?.tasks.where((t) => !t.isCompleted).length ?? 0;

  /// Memoised tasks for a date — cheap to call from build methods.
  List<TaskItem> getTasks(String date) => _getParsed(date)?.tasks ?? const [];

  /// Memoised free-text notes for a date, read with [rules] - cheap to call
  /// from build methods.
  List<DayLine> getNotes(String date, FreeTextRules rules) =>
      _getFreeText(date, rules)?.notes ?? const [];

  /// Memoised lines of the logs chapter for a date, read with [rules].
  List<DayLine> getLogs(String date, FreeTextRules rules) =>
      _getFreeText(date, rules)?.logs ?? const [];

  FreeText? _getFreeText(String date, FreeTextRules rules) {
    final parsed = _getParsed(date);
    if (parsed == null) return null;
    if (parsed.freeText == null || parsed.rules != rules) {
      parsed
        ..rules = rules
        ..freeText = MarkdownParser.parseFreeText(
          _byDate[date]!.content,
          logHeaderRegex: rules.logHeaderRegex,
          notesHeaderRegex: rules.notesHeaderRegex,
          notesOnlyInNotesChapter: rules.notesOnlyInNotesChapter,
        );
    }
    return parsed.freeText;
  }

  List<CalendarEvent> getCalendarEvents(String date) =>
      _getParsed(date)?.events ?? const [];

  bool hasCalendarEvents(String date) =>
      _getParsed(date)?.events.isNotEmpty ?? false;

  Future<void> checkDateChangeAndUpdateWidget() async {
    final todayDate = getTodayDate();
    if (_lastWidgetUpdateDate != todayDate) {
      Log.i(
          '📱 DailyFileProvider: Date changed detected (was: $_lastWidgetUpdateDate, now: $todayDate), updating widget');
      await _updateWidget();
    }
  }

  /// Update widget with today's daily file
  Future<void> _updateWidget() async {
    try {
      if (!_storageService.isInitialized) {
        Log.d(
            '📱 DailyFileProvider: Skipping widget update - storage not initialized');
        return;
      }

      final todayDate = getTodayDate();

      if (_lastWidgetUpdateDate != todayDate) {
        Log.i(
            '📱 DailyFileProvider: Date changed from $_lastWidgetUpdateDate to $todayDate, updating widget');
        _lastWidgetUpdateDate = todayDate;
      } else {
        Log.d(
            '📱 DailyFileProvider: Updating widget (date unchanged: $todayDate)');
      }

      final todayDailyFile = await getDailyFile(todayDate);

      if (todayDailyFile != null && todayDailyFile.content.isNotEmpty) {
        await WidgetService.updateWithDailyFile(todayDailyFile);
      } else {
        await WidgetService.updateWidgetEmptyDay(todayDate);
      }

      Log.i('📱 DailyFileProvider: Widget updated successfully');
    } catch (e) {
      Log.e('❌ DailyFileProvider: Error updating widget', error: e);
    }
  }

  void startWidgetUpdateTimer() {
    _widgetUpdateTimer?.cancel();
    _widgetUpdateTimer = Timer.periodic(_widgetUpdateInterval, (timer) async {
      Log.d('📱 DailyFileProvider: Periodic widget update triggered');
      try {
        // Incremental: only re-reads files whose mtime changed, and skips
        // the disk-cache rewrite when nothing did.
        await loadDailyFilesIncremental();
        Log.d('📱 DailyFileProvider: Periodic widget update completed');
      } catch (e) {
        Log.e('❌ DailyFileProvider: Error in periodic widget update', error: e);
      }
    });
    Log.i(
        '📱 DailyFileProvider: Started periodic widget update timer (every 30 minutes)');
  }

  @override
  void dispose() {
    _widgetUpdateTimer?.cancel();
    _widgetUpdateTimer = null;
    for (final timer in _postSaveTimers.values) {
      timer.cancel();
    }
    _postSaveTimers.clear();
    if (FileMonitorService().onDailyFileChanged == _onExternalFileChanged) {
      FileMonitorService().onDailyFileChanged = null;
    }
    Log.i('📅 DailyFileProvider: Disposed');
    super.dispose();
  }
}

/// What asking one day for a todo it showed on a row ended up writing.
///
/// A todo is moved between two files, and two writes are two chances to be
/// interrupted on the way - a folder syncing, a permission revoked, the app
/// killed. Saying which of the days changed is what lets the screen tell the
/// truth about it, and offer the way back where there is one to offer.
enum TodoMove {
  /// The todo is in the day it was sent to, and the day it came from keeps a
  /// note saying so.
  moved,

  /// The day no longer had that todo, so no file was written and there is
  /// nothing to take back.
  notThere,

  /// The todo reached the day it was sent to, but the day it came from was
  /// not written: the todo stands in both days until undone, which is too
  /// much rather than nothing, and says so.
  leftInBoth,
}
