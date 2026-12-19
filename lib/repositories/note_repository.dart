import 'package:path/path.dart' as path;
import 'package:planetxt/repositories/base_repository.dart';
import 'package:planetxt/services/folder_config_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/conflict_files.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

class NoteRepository extends BaseRepository<NoteFile> {
  NoteRepository(super.storageService);

  static final _notesPrefix = '${StorageService.notesDirName}/';

  /// A text file bigger than this is no note: the cap keeps a stray log, a
  /// minified dump, or a binary the folder's patterns swept up out of the
  /// cache and the search.
  static const int maxPlainBytes = 1024 * 1024;

  @override
  String get scanDir => StorageService.notesDirName;

  @override
  String get cacheFileName => '._note_cache.json';

  @override
  String get tag => '📝 NoteRepository';

  @override
  bool get recursive => true;

  // The notes folder keeps Markdown as ever, and - listed by the
  // folder config's `notes.includeReadOnly` - whatever loose text the
  // user wants searchable. So the scan lists every file and
  // [matchEntry] decides what is a note.
  @override
  String get listExtension => '';

  /// The folder's ask for plain text, as read at the last scan.
  TextInclude _include = TextInclude.none;

  /// How the folder asks a note's name and its file's stem to cross over, as
  /// read at the last scan. [refreshNaming] is what a writer asks before it
  /// names a file, so that the name a person typed is written the way this
  /// folder spells it rather than the way the last scan happened to find.
  NoteNaming _naming = const NoteNaming();

  /// What the folder currently says about spaces in a name.
  NoteNaming get naming => _naming;

  /// Store path (`notes/a/b.md`) → path relative to the notes dir (`a/b.md`).
  String _relativeToNotes(String relPath) =>
      relPath.startsWith(_notesPrefix)
          ? relPath.substring(_notesPrefix.length)
          : relPath;

  @override
  String? matchEntry(StoreEntry entry) {
    final rel = _relativeToNotes(entry.relPath);
    // A hidden file or folder - `.git/`, an editor's `.file.md.swp` -
    // is the folder's own business: never listed, never edited,
    // Markdown or not.
    if (rel.split('/').any((segment) => segment.startsWith('.'))) return null;
    if (rel.endsWith('.md')) return rel;
    return _plainKey(entry, rel);
  }

  /// The key for a non-Markdown file, or `null` when it is none of ours: it
  /// must be asked for by the folder's patterns, be no sync tool's second
  /// version, and be small enough to be a note rather than a log.
  String? _plainKey(StoreEntry entry, String rel) {
    if (!_include.includes(rel)) return null;
    if (isConflictCopy(rel)) return null;
    final size = entry.size;
    if (size != null && size > maxPlainBytes) {
      Log.w('⚠️ $tag: $rel is $size bytes, over the text limit - not read');
      return null;
    }
    return rel;
  }

  @override
  NoteFile? itemFromContent(StoreEntry entry, String content) {
    final rel = _relativeToNotes(entry.relPath);
    final plain = !rel.endsWith('.md');
    if (plain && !_isReadableText(rel, content)) return null;
    return NoteFile(
      path: entry.relPath,
      relativePath: rel,
      content: content,
      lastModified: entry.modified ?? DateTime.now(),
      plain: plain,
      naming: _naming,
    );
  }

  /// Plain text as the search can use it: no NUL byte - that is a binary the
  /// patterns swept up, not a text file - and within the size a note is. The
  /// length check catches a store that lists no size, where [matchEntry]
  /// could not turn the file away before reading it.
  bool _isReadableText(String rel, String content) {
    if (content.contains('\u0000')) {
      Log.w('⚠️ $tag: $rel is not text - skipped');
      return false;
    }
    if (content.length > maxPlainBytes) {
      Log.w('⚠️ $tag: $rel is over ${maxPlainBytes}b once read - skipped');
      return false;
    }
    return true;
  }

  @override
  Future<List<NoteFile>> loadAll({
    bool forceReload = false,
    void Function(int done, int total)? onProgress,
  }) async {
    await _readFolderWords();
    return super.loadAll(forceReload: forceReload, onProgress: onProgress);
  }

  @override
  Future<List<NoteFile>> loadIncremental() async {
    await _readFolderWords();
    return super.loadIncremental();
  }

  /// What the folder asks of its notes' names, read fresh. A file being named
  /// is the one moment the answer cannot wait for the next scan: the name a
  /// person typed is written once, and a name written the way some older scan
  /// found is a file the folder does not mean.
  Future<NoteNaming> refreshNaming() async {
    final store = storageService.store;
    if (store != null) await _readFolderWords(store);
    return _naming;
  }

  /// Reads the folder's words - what loose text to read, and how a name spells
  /// a space - fresh: they travel with the folder, so a device must not answer
  /// from patterns or crossings some other device took back. A folder that asks
  /// for no text reads Markdown alone, and a folder that says nothing of spaces
  /// writes and reads them as ever.
  Future<void> _readFolderWords([FileStore? given]) async {
    final store = given ?? storageService.store;
    if (store == null) return;
    try {
      final dir = await FolderConfigService.findDir(store);
      final config =
          dir == null ? null : await FolderConfigService.read(store, dir);
      final patterns = config?.includeReadOnly;
      _include = patterns == null
          ? TextInclude.none
          : TextInclude.patterns(patterns);
      _naming = config?.spaceInNameSubstitution ?? const NoteNaming();
    } catch (e) {
      Log.e('❌ $tag: Cannot read the folder config', error: e);
      _include = TextInclude.none;
      _naming = const NoteNaming();
    }
  }

  @override
  Future<Map<String, String?>> readBatch(FileStore store,
      List<String> relPaths) async {
    final markdown = <String>[];
    final plain = <String>[];
    for (final relPath in relPaths) {
      (relPath.endsWith('.md') ? markdown : plain).add(relPath);
    }
    if (plain.isEmpty) return store.readAll(markdown);
    final contents = <String, String?>{};
    if (markdown.isNotEmpty) contents.addAll(await store.readAll(markdown));
    // Plain files are read one by one, patiently: the bulk read is strict
    // UTF-8 and would drop an old Latin-1 file the whole batch over.
    for (final relPath in plain) {
      contents[relPath] = await _readPlain(store, relPath);
    }
    return contents;
  }

  @override
  Future<NoteFile?> loadSingleEntry(StoreEntry entry) async {
    final store = storageService.store;
    if (store == null) return null;
    final content = entry.relPath.endsWith('.md')
        ? await store.read(entry.relPath)
        : await _readPlain(store, entry.relPath);
    if (content == null) return null;
    return itemFromContent(entry, content);
  }

  /// A plain file's content, or `null` to skip it: a read that fails is not
  /// worth stopping a scan for when the file is only ever read.
  Future<String?> _readPlain(FileStore store, String relPath) async {
    try {
      return await store.readLoose(relPath);
    } catch (e) {
      Log.w('⚠️ $tag: Cannot read $relPath - skipped', error: e);
      return null;
    }
  }

  @override
  String fileKey(NoteFile item) => item.relativePath;

  @override
  int compare(NoteFile a, NoteFile b) =>
      b.lastModified.compareTo(a.lastModified);

  @override
  Map<String, dynamic> serializeItem(NoteFile item, DateTime? mtime) => {
        'content': item.content,
        'path': item.path,
        'lastModified': item.lastModified.millisecondsSinceEpoch,
        'mtime': mtime?.millisecondsSinceEpoch,
        if (item.plain) 'plain': true,
      };

  @override
  (NoteFile, DateTime?) deserializeItem(
      String key, Map<String, dynamic> data) {
    final item = NoteFile(
      path: data['path'] as String,
      relativePath: key,
      content: data['content'] as String,
      lastModified: DateTime.fromMillisecondsSinceEpoch(
        data['lastModified'] as int,
      ),
      plain: data['plain'] == true,
      // The cache holds a folder's files, and the folder's words come with
      // them: a name crossed one way when the cache was written and another
      // way when it is read would be a note renamed by its own cache file.
      naming: _naming,
    );
    final mtime = data['mtime'] != null
        ? DateTime.fromMillisecondsSinceEpoch(data['mtime'] as int)
        : null;
    return (item, mtime);
  }

  // --- domain-specific methods ----------------------------------------------

  /// A plain text file's content is the folder's to keep, not the app's to
  /// change: only the writes that put text into a file ask this. Naming such
  /// a file, moving it and removing it are the folder's own business, which
  /// is why the three of them go through.
  Never _refusePlain(NoteFile note) {
    throw ArgumentError(
      '${note.relativePath} is a read-only text file',
    );
  }

  /// Whether the folder asks for the file at [relativePath], which is what
  /// puts it in the notes list: a Markdown note always is asked for, a text
  /// file only while one of the folder's patterns names it. A rename can end
  /// that, leaving a file on disk that the list no longer shows - which the
  /// UI says rather than lets the user wonder about. Answered from the
  /// patterns read at the last scan, the same ones the list was built from.
  bool folderAsksFor(String relativePath) =>
      relativePath.endsWith('.md') || _include.includes(relativePath);

  /// Get cached notes.
  List<NoteFile> get cachedNotes => List.unmodifiable(cache.values);

  /// Re-read one note from disk: `null` when it no longer exists.
  Future<NoteFile?> loadByRelativePath(String relativePath) async {
    final store = storageService.store;
    if (store == null) throw Exception('Storage not initialized');

    final storePath = StorageService.notePath(relativePath);
    final mtime = await store.modified(storePath);
    final content = relativePath.endsWith('.md')
        ? await store.read(storePath)
        : await _readPlain(store, storePath);
    if (content == null) {
      cache.remove(relativePath);
      lastModified.remove(relativePath);
      return null;
    }
    final note = itemFromContent(StoreEntry(storePath, mtime), content)!;
    cache[relativePath] = note;
    if (mtime != null) lastModified[relativePath] = mtime;
    rememberDisk(storePath, mtime, content);
    return note;
  }

  /// Save note file. With [expected], fails with [FileConflictException]
  /// when the file no longer holds that content.
  Future<void> save(NoteFile noteFile, {ExpectedContent? expected}) async {
    if (noteFile.plain) _refusePlain(noteFile);
    try {
      final store = storageService.store!;
      if (expected != null) await checkExpected(noteFile.path, expected);
      forgetDisk(noteFile.path);
      await store.write(noteFile.path, noteFile.content);
      cache[noteFile.relativePath] =
          noteFile.copyWith(lastModified: DateTime.now());
      try {
        final mtime = await store.modified(noteFile.path);
        if (mtime != null) lastModified[noteFile.relativePath] = mtime;
      } catch (_) {}
      Log.d('📝 NoteRepository: Saved note file ${noteFile.relativePath}');
    } catch (e) {
      Log.e('❌ NoteRepository: Error saving note file', error: e);
      rethrow;
    }
  }

  /// The path a write to the notes folder may use: inside it, no `..`, and
  /// ending in [extension] when it does not already - `.md` for a note of the
  /// app's own, and nothing for a file whose whole name, extension included,
  /// is what was typed.
  String _sanitizeRelativePath(String relativePath,
      {String extension = '.md'}) {
    final trimmed = relativePath.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Note path cannot be empty');
    }

    final normalized = path.posix.normalize(trimmed.replaceAll('\\', '/'));

    if (path.posix.isAbsolute(normalized)) {
      throw ArgumentError('Note path must be relative');
    }

    final segments =
        path.posix.split(normalized).where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty || segments.any((s) => s == '.' || s == '..')) {
      throw ArgumentError('Invalid note path');
    }

    var sanitized = path.posix.joinAll(segments);
    if (extension.isNotEmpty && !sanitized.endsWith(extension)) {
      sanitized = '$sanitized$extension';
    }

    return sanitized;
  }

  /// Create a note that must not exist yet. Throws
  /// [FileAlreadyExistsException] instead of overwriting an existing file.
  Future<NoteFile> createNew(String relativePath, String content) async {
    if (!storageService.isInitialized) {
      throw Exception('Storage not initialized');
    }

    final sanitizedRelativePath = _sanitizeRelativePath(relativePath);
    final storePath = StorageService.notePath(sanitizedRelativePath);
    if (await storageService.store!.exists(storePath)) {
      throw FileAlreadyExistsException(
        'A note named $sanitizedRelativePath already exists',
        filePath: storePath,
      );
    }
    return create(sanitizedRelativePath, content);
  }

  /// Write a note, creating or overwriting it (used by the editor's saves).
  Future<NoteFile> create(
    String relativePath,
    String content, {
    ExpectedContent? expected,
  }) async {
    if (!storageService.isInitialized) {
      throw Exception('Storage not initialized');
    }

    final sanitizedRelativePath = _sanitizeRelativePath(relativePath);

    final noteFile = NoteFile(
      path: StorageService.notePath(sanitizedRelativePath),
      relativePath: sanitizedRelativePath,
      content: content,
      lastModified: DateTime.now(),
      naming: _naming,
    );

    await save(noteFile, expected: expected);
    return noteFile;
  }

  /// Rename/move a note within the notes directory.
  ///
  /// A text file the folder was asked to list is renamed like any other file -
  /// its name is the folder's business, only its content is not - and keeps
  /// the name as typed, extension included: `map.txt` is looked up by that
  /// name by whatever wrote it. It stays a text file, whatever name it is
  /// given; see the guard below for why the app will not hand it its editor.
  Future<NoteFile> rename(NoteFile noteFile, String newRelativePath) async {
    final sanitized = _sanitizeRelativePath(newRelativePath,
        extension: noteFile.plain ? '' : '.md');
    // An extension is not only a name: it decides which reader a file gets.
    // Markdown goes through the strict batch read, which expects UTF-8 and
    // takes the whole notes list down with one file that is not - and an old
    // mindmap dump is under no obligation to be. A text file the folder only
    // reads is therefore named within its own kind; making one of the app's
    // own notes is a step of rewriting it, which read-only rules out.
    if (noteFile.plain && sanitized.endsWith('.md')) {
      throw ArgumentError(
        '${noteFile.relativePath} is a read-only text file, which keeps its '
        'extension',
      );
    }
    final newStorePath = StorageService.notePath(sanitized);

    final store = storageService.store!;
    if (await store.exists(newStorePath)) {
      throw ArgumentError('A note named $sanitized already exists');
    }

    await store.rename(noteFile.path, newStorePath);
    cache.remove(noteFile.relativePath);
    lastModified.remove(noteFile.relativePath);

    final renamed = noteFile.copyWith(
      path: newStorePath,
      relativePath: sanitized,
      lastModified: DateTime.now(),
      // The extension decides what the file is, so it decides this too: a
      // note renamed away from Markdown becomes a text file the folder only
      // reads, which is what the next scan will say as well.
      plain: !sanitized.endsWith('.md'),
    );
    cache[renamed.relativePath] = renamed;
    Log.d('📝 NoteRepository: Renamed ${noteFile.relativePath} → $sanitized');
    return renamed;
  }

  /// Move [noteFile] to `archives/`, in the same subfolder: out of the
  /// notes list, still in the synced folder. A name already taken there
  /// gets a number. Returns the archived file's store path.
  ///
  /// The extension travels with the file, which for a text file the folder
  /// only reads is part of what it is: an archived `map.txt` is still the
  /// file its own program opens, wherever it is put.
  Future<String> archive(NoteFile noteFile) async {
    final store = storageService.store!;
    final extension = path.posix.extension(noteFile.relativePath);
    final base = path.posix.withoutExtension(noteFile.relativePath);
    var target = '${StorageService.archivesDirName}/$base$extension';
    for (var n = 2; await store.exists(target); n++) {
      target = '${StorageService.archivesDirName}/$base ($n)$extension';
    }
    await store.rename(noteFile.path, target);
    cache.remove(noteFile.relativePath);
    lastModified.remove(noteFile.relativePath);
    Log.d('📝 NoteRepository: Archived ${noteFile.relativePath} to $target');
    return target;
  }

  /// Move the file archived at [archivedPath] back to [relativePath] in the
  /// notes. Throws [FileAlreadyExistsException] if that name is taken again.
  Future<NoteFile?> unarchive(String archivedPath, String relativePath) async {
    final store = storageService.store!;
    final target = StorageService.notePath(relativePath);
    if (await store.exists(target)) {
      throw FileAlreadyExistsException(
        'A note named $relativePath already exists',
        filePath: target,
      );
    }
    await store.rename(archivedPath, target);
    return loadByRelativePath(relativePath);
  }

  /// Delete note file - a text file the folder only reads included, once the
  /// user has been asked: a file is not less theirs because the app was told
  /// to keep its hands off its contents.
  Future<void> delete(NoteFile noteFile) async {
    try {
      await storageService.store!.delete(noteFile.path);
      cache.remove(noteFile.relativePath);
      Log.d('📝 NoteRepository: Deleted note file ${noteFile.relativePath}');
    } catch (e) {
      Log.e('❌ NoteRepository: Error deleting note file', error: e);
      rethrow;
    }
  }
}
