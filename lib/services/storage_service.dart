import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:planetxt/services/file_store/file_store.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/file_store/saf_file_store.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

export 'package:planetxt/services/file_store/file_store.dart'
    show FileStore, StoreEntry;

/// Owns the active [FileStore] (the user's storage root) and the app-private
/// location used for disk caches.
///
/// Storage roots, by priority:
///  1. SAF document tree (Android custom folder - Syncthing, Dropbox, …),
///     addressed through a persisted URI grant, no storage permission;
///  2. raw custom path (desktop);
///  3. default: `<app documents>/Org` (private, no permission).
///
/// All user files are addressed by store-relative paths such as
/// `dailies/20260713.md` or `notes/projects/planetxt.md`.
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  static const String dailiesDirName = 'dailies';
  static const String archivesDirName = 'archives';
  static const String notesDirName = 'notes';

  FileStore? _store;
  Directory? _privateRoot;

  /// Folder holding the days' files, relative to the root. The configured
  /// custom folder while one is set, else [dailiesDirName]. It may sit
  /// inside the notes folder - the days then read as notes too.
  String _dailiesRel = dailiesDirName;

  /// The file of what has no day yet, relative to the root. The configured
  /// path while one is usable, else the default beside the days' files.
  String _backlogRel = '$dailiesDirName/${Backlog.defaultFileName}';

  /// Set when a configured SAF tree is no longer accessible (grant revoked,
  /// folder deleted). The UI should prompt the user to pick the folder again.
  bool storageAccessLost = false;

  FileStore? get store => _store;
  bool get isInitialized => _store != null;

  /// The folder the days' files live in, relative to the storage root.
  String get dailiesRelDir => _dailiesRel;

  /// The file of what has no day yet, relative to the storage root. It is
  /// the folder's own `backlog.file` while the folder names one; the days'
  /// folder otherwise, which is the folder the file monitor watches and so
  /// the only place a line an outside program pipes in is noticed on the
  /// monitor's beat rather than whenever some other read happens to pass.
  String get backlogRelPath => _backlogRel;

  /// Human-readable description of the active storage root.
  String get storageDescription =>
      _store?.rootDescription ?? 'Not initialized';

  /// [raw] typed as a custom dailies folder, turned into a root-relative
  /// posix path: null when [raw] is empty (the default folder), a
  /// [FormatException] when it is absolute or leaves the storage root. The
  /// rule is [StoragePath.normalize], which every path the folder keeps
  /// its words as follows - the backlog's file among them - so that one
  /// setting cannot reach further than another.
  static String? normalizeDailiesSubPath(String raw) =>
      StoragePath.normalize(raw);

  /// [raw] typed as the backlog's file, turned into a root-relative posix
  /// path: null when [raw] is empty - the default, beside the days - and a
  /// [FormatException] when it is absolute or leaves the storage root. The
  /// same rule as the days' folder, so a pile that other programs write to
  /// cannot be pointed further out of the folder than the days themselves.
  static String? normalizeBacklogFile(String raw) =>
      StoragePath.normalize(raw);

  /// Whether the monitor's beat is expected to notice [relPath] on its own.
  /// The days' folder is what gets watched, and a native watch answers for
  /// the directory it was opened on - so a file lying directly in it is
  /// asked about when it moves, and one anywhere else is asked about only
  /// when a beat runs for some other reason: a start, a resume, or a turn of
  /// the slow poll on the platforms that fall back to polling.
  ///
  /// This is an expectation rather than a promise, and it is said where the
  /// pile's place is being chosen for that reason: a count that seems to
  /// lag the file it counts is reported as a bug within a day, and the
  /// setting that moved the file out of earshot is the answer.
  static bool isUnderWatch(String relPath, {required String dailiesRel}) {
    if (!relPath.startsWith('$dailiesRel/')) return false;
    return !relPath.substring(dailiesRel.length + 1).contains('/');
  }

  /// Whether the pile as it stands is where the monitor looks. The Settings
  /// tile marks a file that is not, and says what that costs.
  bool get backlogIsUnderWatch =>
      isUnderWatch(_backlogRel, dailiesRel: _dailiesRel);

  /// The dailies folder for a configured [subPath], falling back to the
  /// default when it is empty or unusable (a setting written by an older
  /// or broken version must not stop the app from starting).
  static String _dailiesOrDefault(String? subPath) {
    if (subPath == null) return dailiesDirName;
    try {
      return normalizeDailiesSubPath(subPath) ?? dailiesDirName;
    } catch (e) {
      Log.e('❌ StorageService: Ignoring invalid dailies folder "$subPath"',
          error: e);
      return dailiesDirName;
    }
  }

  /// The backlog's file for a configured [subPath], within [dailiesRel] -
  /// the default for an empty one, and the default again for an unusable
  /// one, which like the dailies' folder must not stop the app from
  /// starting. The pile of lines waits in a file either way; only its
  /// place was argued about.
  static String _backlogOrDefault(String? subPath, String dailiesRel) {
    try {
      return Backlog.pathFor(dailiesFolder: dailiesRel, said: subPath);
    } catch (e) {
      Log.e('❌ StorageService: Ignoring invalid backlog file "$subPath"',
          error: e);
      return Backlog.pathFor(dailiesFolder: dailiesRel);
    }
  }

  /// Relative path the configured naming gives the day [date] (`yyyyMMdd`).
  /// A day whose file is already on disk under another name keeps it: ask
  /// `DailyRepository.pathFor` rather than this when writing.
  String dailyPath(String date) =>
      '$_dailiesRel/${DailyFileNaming.current.fileName(date)}';

  /// Relative note path for a path relative to the notes directory.
  static String notePath(String relativeToNotes) =>
      '$notesDirName/${normalizeRelPath(relativeToNotes)}';

  Future<void> initializeDirectories({
    String? customPath,
    String? safTreeUri,
    String? safDisplayName,
    String? Function()? dailiesSubPath,

    /// The file of what has no day yet, as the storage folder names it in
    /// `backlog.file`; null or empty takes the default beside the days.
    String? Function()? backlogFile,

    /// Called with the store as soon as it exists, before the folder for
    /// the days is settled - long enough for the folder to read what it
    /// says about itself and the app to hear it.
    Future<void> Function(FileStore store)? onStoreReady,
  }) async {
    Log.i('📁 StorageService: Initializing storage root...');
    // Looked up again at every initialisation: a machine that named no
    // such folder at the first start may name one later.
    final privateRoot = await _findPrivateRoot();
    if (privateRoot != null) _privateRoot = privateRoot;
    storageAccessLost = false;

    if (safTreeUri != null) {
      if (await _safAccessible(safTreeUri)) {
        _store = SafFileStore(safTreeUri, displayName: safDisplayName);
      } else {
        Log.e('❌ StorageService: Lost access to SAF tree $safTreeUri');
        storageAccessLost = true;
        _store = _defaultStore();
      }
    } else if (customPath != null) {
      final dir = Directory(customPath);
      if (await dir.exists() && await _isWritable(dir)) {
        _store = IoFileStore(dir);
      } else {
        Log.e('❌ StorageService: Custom path not writable: $customPath');
        storageAccessLost = true;
        _store = _defaultStore();
      }
    } else {
      _store = _defaultStore();
    }

    // The folder may speak of itself; the day files then land where the
    // folder says, not where one device remembered. A folder that fails
    // to speak for itself is no reason to lose the storage that was just
    // found: the words are asked for patiently, and silence continues.
    if (onStoreReady != null) {
      try {
        await onStoreReady(_store!);
      } catch (e) {
        Log.e('❌ StorageService: The store-ready work failed', error: e);
      }
    }
    _dailiesRel = _dailiesOrDefault(dailiesSubPath?.call());
    _backlogRel = _backlogOrDefault(backlogFile?.call(), _dailiesRel);

    try {
      await _store!.ensureDirectory(_dailiesRel);
      await _store!.ensureDirectory(archivesDirName);
      await _store!.ensureDirectory(notesDirName);
    } catch (e) {
      Log.e('❌ StorageService: Cannot create base directories, '
          'falling back to default root', error: e);
      storageAccessLost = true;
      _store = _defaultStore();
      await _store!.ensureDirectory(_dailiesRel);
      await _store!.ensureDirectory(archivesDirName);
      await _store!.ensureDirectory(notesDirName);
    }

    await _cleanupLegacyCaches();
    Log.i('📁 StorageService: Storage root ready '
        '(${_store!.rootDescription})');
  }

  /// Point the service at [store] directly, with [privateRoot] holding the
  /// disk caches. Lets tests run repositories over a temp directory without
  /// the path_provider plugin.
  @visibleForTesting
  void useStoreForTesting(FileStore store, Directory privateRoot,
      {String? dailiesSubPath, String? backlogFile}) {
    _store = store;
    _privateRoot = privateRoot;
    _dailiesRel = _dailiesOrDefault(dailiesSubPath);
    _backlogRel = _backlogOrDefault(backlogFile, _dailiesRel);
    storageAccessLost = false;
  }

  /// The app-private folder: home of the disk caches and of the default
  /// `Org` the app falls back to. Neither directory is a given - Linux
  /// asks `xdg-user-dir` for the documents one, which is simply absent
  /// where xdg-user-dirs is not installed - and a chosen storage folder
  /// needs neither, so a missing one is logged rather than fatal.
  Future<Directory?> _findPrivateRoot() async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (e) {
      Log.w('📁 StorageService: No app documents directory, trying the '
          'support directory', error: e);
    }
    try {
      return await getApplicationSupportDirectory();
    } catch (e) {
      Log.w('📁 StorageService: No app support directory either',
          error: e);
      return null;
    }
  }

  /// The private `Org`, the last resort when no storage folder can be
  /// used. Without any private folder there is none to fall back to, and
  /// that is said plainly rather than as a null-pointer failure.
  IoFileStore _defaultStore() {
    final privateRoot = _privateRoot;
    if (privateRoot == null) {
      throw const InitializationException(
        'No storage folder, and no app-private folder to fall back to',
        details: 'Pick a storage folder in the Settings.',
      );
    }
    return IoFileStore(Directory('${privateRoot.path}/Org'));
  }

  Future<bool> _safAccessible(String treeUri) async {
    try {
      return await SafFileStore.hasAccess(treeUri);
    } catch (e) {
      Log.e('❌ StorageService: SAF access check failed', error: e);
      return false;
    }
  }

  Future<bool> _isWritable(Directory dir) async {
    try {
      final testFile = File('${dir.path}/.test_write');
      await testFile.writeAsString('test');
      await testFile.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Repository disk caches live in the app-private directory: always
  /// directly writable, never synced to the user's folder by tools like
  /// Syncthing, and safe to read/write from isolates with plain dart:io.
  /// A machine naming no such directory keeps them in the storage folder
  /// instead; SAF trees never host them.
  String cacheFilePath(String cacheFileName) {
    final privateRoot = _privateRoot;
    if (privateRoot != null) return '${privateRoot.path}/$cacheFileName';
    final store = _store;
    if (store is IoFileStore) return '${store.root.path}/$cacheFileName';
    throw const InitializationException('No place for the disk caches',
        details: 'Pick a storage folder in the Settings.');
  }

  /// Older versions wrote repository caches inside the user's Org folder.
  /// Remove them so they stop being synced around (best effort, io roots
  /// only - SAF trees never received them).
  Future<void> _cleanupLegacyCaches() async {
    final store = _store;
    if (store is! IoFileStore) return;
    for (final name in ['._daily_cache.json', '._note_cache.json']) {
      try {
        final legacy = File('${store.root.path}/$name');
        if (await legacy.exists()) await legacy.delete();
      } catch (_) {}
    }
  }
}
