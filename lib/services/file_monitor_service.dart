import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:planetxt/services/notification_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

class FileMonitorService {
  static final FileMonitorService _instance = FileMonitorService._internal();
  factory FileMonitorService() => _instance;
  FileMonitorService._internal();

  final StorageService _storageService = StorageService();
  Timer? _pollingTimer;
  StreamSubscription<void>? _watchSubscription;
  Timer? _watchDebounceTimer;
  final Map<String, DateTime> _lastModified = {};
  final NotificationService _notificationService = NotificationService();
  // Polling interval when native file watching isn't available (SAF trees,
  // exotic filesystems).
  static const Duration _pollingInterval = Duration(seconds: 30);
  static const Duration _watchDebounce = Duration(seconds: 2);

  // Track dates recently scheduled by DailyFileProvider to avoid
  // the FileMonitorService cancelling those notifications immediately.
  final Map<String, DateTime> _recentlyScheduledDates = {};
  static const Duration _debounceWindow = Duration(seconds: 10);

  /// Called whenever a daily file changes (or is deleted) on disk, so the
  /// provider can refresh its in-memory copy - external edits must reach
  /// the UI, not only the notification scheduler.
  void Function(String date)? onDailyFileChanged;

  /// Called when the backlog's file changes on disk, which is how a line an
  /// outside program pipes in reddens the tab's dot without the app being
  /// told. The beat is the days' - native events where they are available,
  /// else a slow poll - and the file is asked for by name on it, cheap
  /// enough to ask every time and the only new read this costs.
  ///
  /// Awaited, unlike the days' callback: the beat's work is one small read,
  /// and a beat that finished before the read did would let two beats start
  /// the same refresh.
  Future<void> Function()? onBacklogChanged;

  Future<void> initialize() async {
    final store = _storageService.store;
    if (store == null) {
      Log.e('📁 FileMonitorService: Storage not initialized');
      return;
    }

    await _notificationService.initialize();

    Log.i(
        '📁 FileMonitorService: Starting file monitoring for ${store.rootDescription}');

    // Prefer native file-system events (inotify & co) over polling; fall
    // back to a slow poll where watching isn't supported (SAF trees).
    // A template with folders is watched too: events fire for the top
    // directory only, so the poller must cover the days in subfolders.
    // Notification scheduling for existing events is deferred - call
    // [scheduleExistingEvents] from the caller once daily files are loaded.
    if (!_startWatching() || DailyFileNaming.current.template.contains('/')) {
      _startPolling();
    }
  }

  /// Re-attach watching/polling after the storage root changed.
  Future<void> reinitialize() async {
    _pollingTimer?.cancel();
    _watchDebounceTimer?.cancel();
    await _watchSubscription?.cancel();
    _watchSubscription = null;
    _lastModified.clear();
    _backlogSeen = false;
    _backlogModified = null;
    await initialize();
  }

  /// Returns true if native watching could be set up.
  bool _startWatching() {
    final store = _storageService.store;
    if (store == null || !store.supportsNativeWatch) return false;
    try {
      final stream = store.watchDirectory(_storageService.dailiesRelDir);
      if (stream == null) return false;
      _watchSubscription?.cancel();
      _watchSubscription = stream.listen(
        (event) {
          // Coalesce bursts of events (editors write several times).
          _watchDebounceTimer?.cancel();
          _watchDebounceTimer = Timer(_watchDebounce, _checkForFileChanges);
        },
        onError: (Object e) {
          Log.w('📁 FileMonitorService: Watch failed, falling back to polling',
              error: e);
          _watchSubscription?.cancel();
          _watchSubscription = null;
          _startPolling();
        },
      );
      Log.i('📁 FileMonitorService: Using native file-system watching');
      return true;
    } catch (e) {
      Log.w(
          '📁 FileMonitorService: Could not start watching, using polling',
          error: e);
      return false;
    }
  }

  /// Today as a yyyyMMdd string - daily dates compare correctly as strings.
  static String _todayString() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
  }

  /// Schedule notifications for events that already exist on disk.
  /// Pass [dailyFiles] to reuse already-loaded content and avoid a second
  /// filesystem-wide scan + read; otherwise the directory is scanned.
  /// Only today and future dates are considered - past events can never
  /// produce a notification.
  Future<void> scheduleExistingEvents({
    Iterable<DailyFile>? dailyFiles,
  }) async {
    if (dailyFiles != null) {
      await _scheduleExistingEventsFromFiles(dailyFiles);
    } else {
      await _scheduleExistingEvents();
    }
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(_pollingInterval, (timer) {
      _checkForFileChanges();
    });
  }

  Future<void> _checkForFileChanges() async {
    final store = _storageService.store;
    if (store == null) return;

    await checkBacklogFile();

    try {
      final entries = await store.list(_storageService.dailiesRelDir,
          recursive: true);

      // Track which dates still have files
      final existingDates = <String>{};
      final today = _todayString();

      for (final entry in entries) {
        final date = DailyFileNaming.current.dateOf(entry.relPath);
        if (date == null) continue;

        existingDates.add(date);
        final lastModified = entry.modified;
        if (lastModified == null) continue;

        final previous = _lastModified[date];
        if (previous == null || previous.isBefore(lastModified)) {
          _lastModified[date] = lastModified;
          if (date.compareTo(today) < 0) {
            // Past dates can't produce notifications, but a mtime bump on
            // an already-tracked file is an external edit the UI must see.
            // (First sighting is just bookkeeping.)
            if (previous != null) onDailyFileChanged?.call(date);
            continue;
          }
          await _handleFileChange(date, entry.relPath);
        }
      }

      // Remove lastModified entries for dates that no longer have files
      final datesToRemove = _lastModified.keys
          .where((date) => !existingDates.contains(date))
          .toList();
      for (final date in datesToRemove) {
        _lastModified.remove(date);
        onDailyFileChanged?.call(date);
        // Cancel notifications for deleted files
        await _notificationService.cancelNotificationsForDate(date);
        Log.i(
            '🗑️  FileMonitorService: Cancelled notifications for deleted date file: $date');
      }
    } catch (e) {
      Log.e('❌ FileMonitorService: Error checking for file changes', error: e);
    }
  }

  /// Mark a date as recently scheduled by DailyFileProvider so that
  /// the FileMonitorService won't immediately cancel and re-schedule.
  void markRecentlyScheduled(String date) {
    _recentlyScheduledDates[date] = DateTime.now();
  }

  DateTime? _backlogModified;
  bool _backlogSeen = false;

  /// Forget what was last seen of the backlog's file, so the next look is a
  /// first look. The storage root is what changed in the app's own use (see
  /// [reinitialize]); a test of one beat needs the same clean slate without
  /// the watching and the notifications that come with a new root.
  @visibleForTesting
  void forgetBacklogSighting() {
    _backlogSeen = false;
    _backlogModified = null;
  }

  /// Whether the backlog's file has changed, asked by name rather than
  /// picked out of the days' listing: the folder may put the file anywhere,
  /// and one `stat` says what a scan would have to guess. The first look
  /// only records what it found, so a start is not mistaken for a write.
  ///
  /// Public because it is a beat of its own: every watch event and every
  /// poll runs it, and a test of the dot's refresh should not have to wait
  /// for either.
  Future<void> checkBacklogFile() async {
    final store = _storageService.store;
    if (store == null) return;
    try {
      final modified = await store.modified(_storageService.backlogRelPath);
      // A missing file is a state of its own, not a moment: the pile being
      // gone, and never having been there, are two different answers.
      final wasThere = _backlogModified != null;
      final isThere = modified != null;
      final changed = _backlogSeen &&
          (isThere != wasThere ||
              (isThere && !_backlogModified!.isAtSameMomentAs(modified)));
      _backlogSeen = true;
      _backlogModified = modified;
      if (changed) {
        Log.i('📁 FileMonitorService: The backlog changed on disk');
        final noticed = onBacklogChanged;
        if (noticed != null) await noticed();
      }
    } catch (e) {
      // A file that cannot be asked about is said so by the read that
      // follows, not by a warning on every beat of the monitor.
      Log.d('📁 FileMonitorService: The backlog could not be asked about',
          error: e);
    }
  }

  Future<void> _handleFileChange(String date, String relPath) async {
    try {
      // Let the provider refresh its in-memory copy regardless of the
      // notification debounce - for its own writes this is a cheap no-op.
      onDailyFileChanged?.call(date);

      // Skip if DailyFileProvider just scheduled notifications for this date
      final recentTime = _recentlyScheduledDates[date];
      if (recentTime != null &&
          DateTime.now().difference(recentTime) < _debounceWindow) {
        Log.d(
            '📁 FileMonitorService: Skipping $date - recently scheduled by DailyFileProvider');
        return;
      }
      _recentlyScheduledDates.remove(date);

      Log.i('📁 FileMonitorService: File changed - $date');

      final content = await _storageService.store?.read(relPath);
      if (content == null) {
        Log.w('📁 FileMonitorService: File no longer exists - $date');
        return;
      }

      await _scheduleNotificationsForDate(date, content);
    } catch (e) {
      Log.e('❌ FileMonitorService: Error handling file change', error: e);
    }
  }

  Future<void> _scheduleExistingEvents() async {
    final store = _storageService.store;
    if (store == null) return;

    try {
      Log.i(
          '📁 FileMonitorService: Scheduling notifications for existing events...');

      // Review existing notifications first to remove invalid ones
      await _notificationService.reviewNotifications();

      final entries = await store.list(_storageService.dailiesRelDir,
          recursive: true);

      final today = _todayString();
      int scheduledCount = 0;
      for (final entry in entries) {
        final date = DailyFileNaming.current.dateOf(entry.relPath);
        if (date == null) continue;

        if (date.compareTo(today) < 0) continue;
        final String content;
        try {
          content = await store.read(entry.relPath) ?? '';
        } catch (e) {
          // One unreadable file must not stop the other days' reminders.
          Log.e('❌ FileMonitorService: Cannot read ${entry.relPath}',
              error: e);
          continue;
        }

        if (content.isNotEmpty) {
          await _scheduleNotificationsForDate(date, content);
          scheduledCount++;
        }
      }

      Log.i(
          '📁 FileMonitorService: Scheduled notifications for $scheduledCount files');
    } catch (e) {
      Log.e('❌ FileMonitorService: Error scheduling existing events', error: e);
    }
  }

  Future<void> _scheduleExistingEventsFromFiles(
      Iterable<DailyFile> dailyFiles) async {
    final store = _storageService.store;
    if (store == null) return;

    try {
      Log.i(
          '📁 FileMonitorService: Scheduling notifications from ${dailyFiles.length} cached daily files...');

      // Review existing notifications against the already-loaded content -
      // no filesystem reads needed.
      await _notificationService.reviewNotifications(
          contentByDate: {for (final f in dailyFiles) f.date: f.content});

      // Seed known mtimes with a single directory listing (a per-file stat
      // is a full directory scan on SAF), so the change monitor won't treat
      // every existing file as "new" on its first poll.
      try {
        final entries = await store.list(_storageService.dailiesRelDir,
            recursive: true);
        for (final entry in entries) {
          final date = DailyFileNaming.current.dateOf(entry.relPath);
          if (date == null || entry.modified == null) continue;
          _lastModified[date] = entry.modified!;
        }
      } catch (_) {}

      final today = _todayString();
      int scheduledCount = 0;
      for (final dailyFile in dailyFiles) {
        if (dailyFile.date.compareTo(today) < 0) continue;
        if (dailyFile.content.isEmpty) continue;

        await _scheduleNotificationsForDate(dailyFile.date, dailyFile.content);
        scheduledCount++;
      }

      Log.i(
          '📁 FileMonitorService: Scheduled notifications for $scheduledCount files (from cache)');
    } catch (e) {
      Log.e('❌ FileMonitorService: Error scheduling existing events from cache',
          error: e);
    }
  }

  Future<void> _scheduleNotificationsForDate(
      String date, String content) async {
    try {
      // Parse events from the content
      final events = MarkdownParser.parseEvents(date, content);

      // Cancel all existing notifications for this date first
      await _notificationService.cancelNotificationsForDate(date);

      // Schedule new notifications
      var scheduled = 0;
      for (final event in events) {
        if (await _notificationService.scheduleReminder(event)) scheduled++;
      }

      if (scheduled > 0) {
        Log.i(
            '📅 FileMonitorService: Scheduled $scheduled notifications for $date');
      }
    } catch (e) {
      Log.e('❌ FileMonitorService: Error scheduling notifications', error: e);
    }
  }

  void dispose() {
    _pollingTimer?.cancel();
    _watchDebounceTimer?.cancel();
    _watchSubscription?.cancel();
    _watchSubscription = null;
    Log.i('📁 FileMonitorService: Disposed');
  }
}
