import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// What a repository knows about the disk behind the files it holds, and
/// the one way to write without overwriting what someone else changed.
///
/// A save that carries an [ExpectedContent] compares content rather than
/// modification times alone: a sync tool keeps the source's mtime, which can
/// be older than this repository's last write, so the times can agree while
/// the files differ. What a repository read is remembered so that a check
/// can skip the read when the file's mtime has not moved since - and only
/// when that mtime is old enough to be trusted, since two writes in one
/// tick of a coarse clock look like one.
///
/// The knowledge belongs to a repository rather than to a path: two of them
/// may hold the same file - the backlog is a note in the Notes tab and the
/// backlog in its own - and each is refused a write that contradicts what
/// *it* read, which is the only claim it can honestly make.
mixin DiskKnowledge {
  /// The store the files are read from and written to.
  StorageService get storageService;

  /// Short tag for log messages (e.g. `📅 DailyRepository`).
  String get tag;

  /// Two writes closer than this can share an mtime (FAT and exFAT round
  /// to 2 s), so an mtime alone can't tell them apart.
  static const Duration mtimePrecision = Duration(seconds: 2);

  /// Last content this repository read per store path, with the file's
  /// mtime and when it was read: lets [checkExpected] skip a read when the
  /// file has not been touched since.
  final Map<String, (DateTime, DateTime, String)> _knownDisk = {};

  /// Record that a read of [relPath] returned [content] while the file had
  /// modification time [mtime].
  void rememberDisk(String relPath, DateTime? mtime, String content) {
    if (mtime == null) {
      _knownDisk.remove(relPath);
    } else {
      _knownDisk[relPath] = (mtime, DateTime.now(), content);
    }
  }

  /// Drop what is known of [relPath], after writing it: another write in
  /// the same mtime tick would go unnoticed, so the next check reads it.
  void forgetDisk(String relPath) => _knownDisk.remove(relPath);

  /// Throw [FileConflictException] unless [relPath] still holds what the
  /// caller expects. Compares content, not mtimes alone: sync tools keep
  /// the source mtime, which can be older than our last write. The known
  /// content stands in for a read only if it was read once the file's
  /// mtime tick was over (the "racy timestamp" check git does).
  Future<void> checkExpected(String relPath, ExpectedContent expected) async {
    final store = storageService.store!;
    final mtime = await store.modified(relPath);
    final known = _knownDisk[relPath];
    final onDisk = (mtime != null &&
            known != null &&
            known.$1 == mtime &&
            known.$2.difference(mtime) >= DiskKnowledge.mtimePrecision)
        ? known.$3
        : await store.read(relPath);
    if (onDisk != expected.content) {
      Log.w('⚠️ $tag: $relPath changed on disk since it was read');
      throw FileConflictException(
        '$relPath changed on disk since it was read',
        filePath: relPath,
        diskContent: onDisk,
      );
    }
  }
}
