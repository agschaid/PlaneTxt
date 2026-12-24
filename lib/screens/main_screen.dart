import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';

import 'package:intl/intl.dart';

import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/directory_provider.dart';
import 'package:planetxt/providers/go_to_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/backlog_view.dart';
import 'package:planetxt/screens/calendar_view.dart';
import 'package:planetxt/screens/conflict_screen.dart';
import 'package:planetxt/screens/notes_shortcuts_view.dart';
import 'package:planetxt/screens/notes_view.dart';
import 'package:planetxt/screens/preferences/storage_section.dart';
import 'package:planetxt/screens/preferences_screen.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/intent_handler_service.dart';
import 'package:planetxt/services/notification_service.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt/widgets/quick_add_modal.dart';
import 'package:provider/provider.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _storageBannerDismissed = false;
  Set<String> _dismissedConflicts = {};

  /// The tabs, in the order the bar below names them.
  final List<Widget> _screens = [
    const CalendarView(),
    const NotesView(),
    const BacklogView(),
    const PreferencesScreen(),
  ];

  /// The asking of Android, spent as it arrives once the app can act on it.
  StartUpProvider? _startUp;

  /// The half of an asking this screen cannot spend itself: what a tab does when
  /// it is asked to put a cursor somewhere. Owned here rather than provided at
  /// the top of the app, because this is the screen that asks and the tabs below
  /// are the only screens that answer - a word between neighbours, not app
  /// state. See [GoToProvider].
  final GoToProvider _goTo = GoToProvider();

  /// Whether a screen may be opened on Android's asking yet: not until the files
  /// have been read, which is the first [_handleSharedIntents].
  bool _startUpSpendable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService().openDayRequest.addListener(_openRequestedDay);
    // The tap that finds the app already open spends its asking then, rather than
    // at the next start - which, for a person who does not force-stop the app, is
    // a start that never comes.
    _startUp = context.read<StartUpProvider>()..addListener(_spendStartUpAsks);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProviders();
    });
  }

  /// A reminder was tapped: show its day, above any screen left open (an
  /// editor saves its text as it closes).
  void _openRequestedDay() {
    final request = NotificationService().openDayRequest;
    final date = request.value;
    if (date == null || !mounted) return;
    request.value = null;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _navigateToDate(date);
  }

  @override
  void dispose() {
    _startUp?.removeListener(_spendStartUpAsks);
    NotificationService().openDayRequest.removeListener(_openRequestedDay);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      // The OS may kill the process while backgrounded; flush the disk
      // caches so the next cold start restores the latest saves.
      unawaited(context.read<DailyFileProvider>().persistCache());
      unawaited(context.read<NoteFileProvider>().persistCache());
    }
    if (state == AppLifecycleState.resumed) {
      // Check if date changed while app was in background
      context.read<DailyFileProvider>().checkDateChangeAndUpdateWidget();

      // Perform incremental refresh to catch any external file changes
      _performIncrementalRefresh().then((_) {
        // Handle any shared intents that came in while app was in background
        _handleSharedIntents();
      });
    }
  }

  /// Perform incremental refresh after a delay to avoid blocking UI
  Future<void> _performIncrementalRefresh() async {
    // Small delay to ensure app is fully resumed
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    try {
      Log.d('🚀 MainScreen: Performing incremental refresh on app resume');

      await Future.wait([
        context.read<DailyFileProvider>().loadDailyFilesIncremental(),
        context.read<NoteFileProvider>().loadNoteFilesIncremental(),
        // One small file, and the dot on its tab is meant to be true on
        // every tab, including after a while in the background - which is
        // exactly when another program may have piped a line into it.
        context.read<BacklogProvider>().refresh(),
      ]);

      Log.d('🚀 MainScreen: Incremental refresh completed');
    } catch (e) {
      Log.e('🚀 MainScreen: Error during incremental refresh', error: e);
    }
  }

  Future<void> _initializeProviders() async {
    Log.i('🚀 MainScreen: Starting provider initialization...');

    try {
      // 1. Directories first - everything else depends on this.
      Log.i('🚀 MainScreen: Initializing DirectoryProvider...');
      final directoryProvider = context.read<DirectoryProvider>();
      await directoryProvider.initializeDirectories(context);

      if (!mounted) return;

      // A lost storage folder is reported by a persistent banner (see
      // _buildStorageLostBanner), not a snackbar the user may miss.

      // 2. Today-priority load: disk-cache restore + today refresh. The
      //    calendar can paint with last-known content immediately after.
      Log.i('🚀 MainScreen: Today-priority load...');
      final dailyProvider = context.read<DailyFileProvider>();
      await dailyProvider.loadTodayPriority();

      if (!mounted) return;
      await _offerStorageChoiceOnFirstRun();
      if (!mounted) return;

      // The day is readable by now, which is the thing an asking waits for.
      // Said here rather than where the shares are handled, because that asking
      // is Android's own and this one is not: a verb read from a launcher
      // shortcut or an argument has no share to ride in on, and is owed the same
      // patience.
      _startUpSpendable = true;
      _spendStartUpAsks();

      // 3. Everything else - notifications, file monitor, full validation,
      //    notes - runs in the background; no await on the critical path.
      unawaited(_runBackgroundStartupTasks(directoryProvider));

      Log.i('🚀 MainScreen: Critical-path initialization complete');
    } catch (e) {
      Log.e('❌ MainScreen: Error initializing providers', error: e);
      rethrow;
    }
  }

  Future<void> _runBackgroundStartupTasks(
      DirectoryProvider directoryProvider) async {
    try {
      final dailyProvider = context.read<DailyFileProvider>();
      final noteProvider = context.read<NoteFileProvider>();

      // Notification plugin init + permission request - deliberately after
      // first paint (platform channels + possible system dialog).
      final notificationService = NotificationService();
      await notificationService.initialize();
      await notificationService.requestPermissionsOnce();

      if (!mounted) return;

      // Start file-change monitoring (native events or SAF polling).
      await FileMonitorService().initialize();

      if (!mounted) return;

      // The pile of what has no day yet, read once the monitor has started
      // watching its file: the dot is on the bar from the first frame after
      // this, and what it says is what the file held.
      await context.read<BacklogProvider>().refresh();

      if (!mounted) return;

      // Full mtime sweep + reload of stale daily files.
      Log.i('🚀 MainScreen: Background - full daily file validation...');
      await dailyProvider.loadDailyFiles();

      if (!mounted) return;

      // Schedule notifications for existing events using already-loaded
      // content - avoids a second filesystem-wide scan + read.
      await FileMonitorService()
          .scheduleExistingEvents(dailyFiles: dailyProvider.dailyFiles);

      if (!mounted) return;

      // Notes - user is on the Calendar tab; safe to defer.
      Log.i('🚀 MainScreen: Background - loading note files...');
      await noteProvider.loadNoteFiles();

      if (!mounted) return;

      dailyProvider.startWidgetUpdateTimer();
      noteProvider.startWidgetUpdateTimer();

      // Shared intents (ICS files, etc.)
      await _handleSharedIntents();

      Log.i('🚀 MainScreen: Background initialization complete');
    } catch (e) {
      Log.e('❌ MainScreen: Error in background initialization', error: e);
    }
  }

  /// Navigate to a specific date in the calendar view
  void _navigateToDate(String date) {
    // Switch to calendar view if not already there
    if (_currentIndex != 0) {
      setState(() {
        _currentIndex = 0;
      });
    }

    // Set the selected date in the daily file provider
    // This will trigger the calendar view to show the correct date
    context.read<DailyFileProvider>().setSelectedDate(date);
  }

  /// Do the one thing this start-up was asked to do.
  ///
  /// Reaching here is the half that matters: the asking was held until the
  /// folders were open, so a screen asked for by a tile is not opened over an app
  /// whose files have not been read yet.
  ///
  /// Three of the four verbs are a tab and a dialogue. The tab is moved here,
  /// because the tabs belong to this screen; the dialogue is opened by the
  /// function that already wires it - `showDayQuickAdd`, the pile's own capture -
  /// because the wiring belongs to the dialogue and not to whoever asks. `note`
  /// asks for the one thing no function of this screen can do, put the cursor in
  /// a field three levels down, so it is the asking handed on: to [GoToProvider],
  /// and from there to the notes' search field.
  void _spend(StartUpRequest request) {
    final tab = startUpTab(request);
    if (tab != null && tab != _currentIndex) {
      setState(() => _currentIndex = tab);
    }
    switch (request) {
      case StartUpRequest.notesShortcuts:
        Log.i('🚀 MainScreen: Opening the folders within reach');
        Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => const NotesShortcutsView(),
        ));
      case StartUpRequest.note:
        Log.i('🚀 MainScreen: To the notes, cursor in the field');
        _goTo.ask(request);
      case StartUpRequest.addLog:
        Log.i('🚀 MainScreen: A log for today');
        unawaited(_quickAddToday(QuickAddType.log));
      case StartUpRequest.addTodo:
        Log.i('🚀 MainScreen: A todo for today');
        unawaited(_quickAddToday(QuickAddType.todo));
      case StartUpRequest.addBacklog:
        Log.i('🚀 MainScreen: A line for the pile');
        unawaited(showBacklogCapture(context,
            provider: context.read<BacklogProvider>()));
    }
  }

  /// The quick add of the day being lived, whatever the calendar happens to be
  /// showing: a start-up asks for a log, not for a log on the day somebody left
  /// open three weeks ago.
  Future<void> _quickAddToday(QuickAddType type) {
    final now = DateTime.now();
    return showDayQuickAdd(
      context,
      dailyFileProvider: context.read<DailyFileProvider>(),
      dateString: DateFormat('yyyyMMdd').format(now),
      day: now,
      type: type,
    );
  }

  /// Spend what was asked of this start-up, where anything is still unspent.
  ///
  /// Before the files are open the asking is left where it is: a screen asked for
  /// by a tile, opened over an app still reading its folders, is a screen that
  /// shows nothing and says why.
  void _spendStartUpAsks() {
    if (!_startUpSpendable || !mounted) return;
    final requested = _startUp?.take();
    if (requested != null) _spend(requested);
  }

  /// Handle shared intents (ICS files, calendar events, etc.)
  Future<void> _handleSharedIntents() async {
    if (!Platform.isAndroid) {
      Log.d('📅 MainScreen: Skipping intent handling on non-Android platform');
      return;
    }

    try {
      Log.d('📅 MainScreen: Checking for shared intents...');

      // The asking of this start-up is spent as it arrives rather than at the
      // next start, which is the tap that finds the app already open; and it is
      // spent only once the files are open - see [_startUpSpendable].
      await _startUp?.refresh();
      if (!mounted) return;
      _spendStartUpAsks();

      // Use IntentHandlerService to process any shared content
      final selectedDate =
          await IntentHandlerService.handleSharedIntent(context);

      if (selectedDate != null) {
        Log.i(
            '📅 MainScreen: Shared intent processed successfully, selected date: $selectedDate');

        // Navigate to calendar view and select the date
        if (selectedDate.isNotEmpty) {
          _navigateToDate(selectedDate);
        }
      } else {
        Log.d('📅 MainScreen: No shared intent data to process');
      }
    } catch (e) {
      Log.e('❌ MainScreen: Error handling shared intents', error: e);
      // Don't rethrow - this shouldn't prevent app from working
    }
  }

  /// Fresh install on Android: files default to the app's private folder,
  /// which sync apps cannot see and an uninstall deletes. Offer a real
  /// folder once, before anything gets written there. Not shown when the
  /// private folder already holds files: switching would hide them.
  Future<void> _offerStorageChoiceOnFirstRun() async {
    if (!Platform.isAndroid) return;
    final prefs = SharedPrefsService.instance;
    if (prefs.getBool(AppConstants.storageChoiceOfferedKey) ?? false) return;
    final themeProvider = context.read<ThemeProvider>();
    if (themeProvider.storageTreeUri != null ||
        themeProvider.customStoragePath != null) {
      return;
    }
    final storage = StorageService();
    final store = storage.store;
    if (store == null) return;
    try {
      final hasFiles =
          (await store.list(storage.dailiesRelDir, recursive: true))
                  .isNotEmpty ||
              (await store.list(StorageService.notesDirName, recursive: true))
                  .isNotEmpty;
      await prefs.setBool(AppConstants.storageChoiceOfferedKey, true);
      if (hasFiles || !mounted) return;
    } catch (e) {
      Log.e('❌ MainScreen: Cannot check the private folder', error: e);
      return;
    }

    final l10n = context.l10n;
    final choose = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.mainStorageChoiceTitle),
        content: Text(l10n.mainStorageChoiceBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.mainKeepDefault),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.mainChooseFolder),
          ),
        ],
      ),
    );
    if (choose == true && mounted) {
      await StorageSection.pickCustomFolder(context);
    }
  }

  /// Shown while the configured folder is unreachable (deleted, moved,
  /// access revoked): the app writes to its private folder meanwhile, and
  /// those changes will not show up in the synced folder.
  Widget _buildStorageLostBanner(BuildContext context) {
    final directory = context.watch<DirectoryProvider>();
    if (!directory.storageAccessLost || _storageBannerDismissed) {
      return const SizedBox.shrink();
    }
    return MaterialBanner(
      leading:
          Icon(Icons.folder_off, color: Theme.of(context).colorScheme.error),
      content: Text(context.l10n.mainStorageLost),
      actions: [
        TextButton(
          onPressed: () => setState(() => _storageBannerDismissed = true),
          child: Text(context.l10n.mainLater),
        ),
        FilledButton(
          onPressed: () => StorageSection.pickCustomFolder(context),
          child: Text(context.l10n.mainSelectFolder),
        ),
      ],
    );
  }

  /// Sync tools keep a second copy when a file changed on two devices at
  /// once; nothing else in the app would surface it.
  Widget _buildConflictBanner(BuildContext context) {
    final daily = context.watch<DailyFileProvider>();
    final notes = context.watch<NoteFileProvider>();
    final conflicts = {...daily.conflictFiles, ...notes.conflictFiles};
    if (conflicts.isEmpty || conflicts.every(_dismissedConflicts.contains)) {
      return const SizedBox.shrink();
    }
    final count = conflicts.length;
    return MaterialBanner(
      leading:
          Icon(Icons.call_split, color: Theme.of(context).colorScheme.tertiary),
      content: Text(context.l10n.mainConflictCount(count)),
      actions: [
        TextButton(
          onPressed: () => setState(() => _dismissedConflicts = conflicts),
          child: Text(context.l10n.commonDismiss),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ConflictScreen()),
          ),
          child: Text(context.l10n.mainResolve),
        ),
      ],
    );
  }

  /// Thin banner shown while the app reads every file to build its cache
  /// (first launch, or right after the storage folder changed). The full
  /// scan runs in the background; without this the app just looks slow.
  Widget _buildCacheBanner(BuildContext context) {
    final daily = context.watch<DailyFileProvider>();
    final notes = context.watch<NoteFileProvider>();
    if (!daily.isBuildingCache && !notes.isBuildingCache) {
      return const SizedBox.shrink();
    }

    final done = daily.cacheProgressDone + notes.cacheProgressDone;
    final total = daily.cacheProgressTotal + notes.cacheProgressTotal;
    final label = total > 0
        ? context.l10n.mainBuildingCacheProgress(done, total)
        : context.l10n.mainBuildingCache;

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: total > 0 ? done / total : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(0.0),
        child: AppBar(),
      ),
      body: Column(
        children: [
          _buildStorageLostBanner(context),
          _buildConflictBanner(context),
          _buildCacheBanner(context),
          // Every tab stays alive: switching back keeps the selected day,
          // the notes search and the scroll positions. The asking this screen
          // cannot spend itself is said here, over the tabs that can: see
          // [GoToProvider].
          Expanded(
            child: ChangeNotifierProvider<GoToProvider>.value(
              value: _goTo,
              child: IndexedStack(index: _currentIndex, children: _screens),
            ),
          ),
        ],
      ),
      // Material 3's own bar, rather than the Material 2 one it replaced: the
      // older widget hides the labels of the tabs nobody is on as soon as there
      // are four, which is what a tab carried by a count has to be built on.
      // This one shows every label at any number of destinations, and takes a
      // `Badge` - a dot, at no label - over a destination's icon.
      bottomNavigationBar: _navBar(context),
    );
  }

  /// The tab bar.
  ///
  /// Its colours are named here rather than left to the widget's defaults,
  /// which are `secondaryContainer` and `onSecondaryContainer` - tones these
  /// hand-built schemes never set, so each falls back to a colour picked for
  /// something else: the icon's, `onSecondary`, is black on Gruvbox and would
  /// have vanished into the pill. A handful of lines here is cheaper and truer
  /// than ten guesses at tonal palettes. The chosen tab keeps the colour the
  /// Material 2 bar gave it, the theme's primary; the other tabs take the
  /// palette's own dimmed foreground.
  Widget _navBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    // Watched here rather than in the tab: the dot is on the bar, which is
    // above every tab, and it is the bar that has to be true.
    final backlog = context.watch<BacklogProvider>();
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        indicatorColor: scheme.primary.withValues(alpha: .18),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        // In the order of [_screens].
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.calendar_today),
            label: l10n.mainNavCalendar,
          ),
          NavigationDestination(
            icon: const Icon(Icons.note),
            label: l10n.mainNavNotes,
          ),
          NavigationDestination(
            icon: Tooltip(
              // The dot says only "there is something"; the number and the
              // reason are what a long press is for, and are the same words
              // the tab itself says when it opens.
              message: '${l10n.backlogIdeaCount(backlog.ideaCount)}\n'
                  '${l10n.backlogIdeaCountTooltip}',
              child: Badge(
                // `Badge` with no label is a dot: six pixels of the theme's
                // error colour over the icon's corner. It is state, not news,
                // so there is nothing to dismiss - it falls when the ideas do,
                // and a folder with none of them shows nothing.
                isLabelVisible: backlog.hasIdeas,
                backgroundColor: scheme.error,
                child: const Icon(Icons.inbox_outlined),
              ),
            ),
            label: l10n.mainNavBacklog,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings),
            label: l10n.mainNavSettings,
          ),
        ],
      ),
    );
  }
}

/// Which tab an asking belongs to, or null when it asks for a screen of its own
/// rather than one of the four the bar holds.
///
/// The numbers are the bar's and the list of tabs above it, which are one order
/// kept in two places; a verb added tomorrow has to be told which of them it
/// belongs to, and this is the one place that says so. It is asked of this screen
/// rather than kept on the enum because the enum knows what a verb means and this
/// screen knows how its tabs are laid out.
@visibleForTesting
int? startUpTab(StartUpRequest request) => switch (request) {
      StartUpRequest.notesShortcuts => null,
      StartUpRequest.note => 1,
      StartUpRequest.addLog || StartUpRequest.addTodo => 0,
      StartUpRequest.addBacklog => 2,
    };
