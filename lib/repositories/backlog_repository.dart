import 'package:planetxt/repositories/disk_knowledge.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// The backlog: one file of what has no day yet, read and written whole.
///
/// One file rather than a folder's worth, so there is nothing to scan and no
/// cache to keep: the pile is small enough to read on each refresh, and a
/// read of it is what the dot's count costs. Where it lives is
/// [StorageService.backlogRelPath]'s answer - the folder's words decide - so
/// this repository never guesses, and the command line reading the same
/// folder lands on the same file.
///
/// A write carries what the writer believes the file holds and is refused
/// when it no longer does (see [DiskKnowledge.checkExpected]). That matters
/// here more than anywhere else in the app: the same file is a note in the
/// Notes tab and the backlog in its own, and another program is expected to
/// be appending to it while the app is open. Refusing is the honest answer;
/// winning the race is not.
class BacklogRepository with DiskKnowledge {
  @override
  final StorageService storageService;

  BacklogRepository(this.storageService);

  @override
  String get tag => '📥 BacklogRepository';

  /// The file's place, relative to the storage root.
  String get path => storageService.backlogRelPath;

  /// What the file holds, or null when it is not there yet: a folder with
  /// nothing to deal with has no reason to have met a backlog before.
  ///
  /// The modification time comes along so a write can be checked against
  /// the read it came from. A store that cannot be reached is the one case
  /// this answers by throwing rather than by saying `null`, because an
  /// unreadable pile and an empty one must not look alike to the screen
  /// that shows them.
  Future<BacklogRead?> read() async {
    final store = storageService.store;
    if (store == null) {
      throw FileOperationException(
        'No storage folder to read the backlog from',
        filePath: path,
      );
    }
    try {
      final content = await store.read(path);
      if (content == null) {
        forgetDisk(path);
        return null;
      }
      final mtime = await store.modified(path);
      rememberDisk(path, mtime, content);
      return BacklogRead(content: content, modified: mtime);
    } on FileOperationException {
      rethrow;
    } catch (e) {
      Log.e('❌ BacklogRepository: cannot read $path', error: e);
      throw FileOperationException(
        'Failed to read the backlog',
        filePath: path,
        details: e.toString(),
        originalError: e,
      );
    }
  }

  /// Write [content] over the file, refusing when it no longer holds what
  /// the caller read. The file is created when it is missing, which is how a
  /// folder comes by its first backlog: someone writes down the first line
  /// that has no day.
  ///
  /// A missing file is what [ExpectedContent] says of a file that should not
  /// exist yet, so two programs that each find nothing and each write a
  /// first line cannot both win: the second is refused and reads again.
  Future<void> write(String content, {ExpectedContent? expected}) async {
    final store = storageService.store;
    if (store == null) {
      throw FileOperationException(
        'No storage folder to write the backlog to',
        filePath: path,
      );
    }
    try {
      if (expected != null) await checkExpected(path, expected);
      forgetDisk(path);
      await store.write(path, content);
      rememberDisk(path, await store.modified(path), content);
      Log.d('📥 BacklogRepository: wrote $path');
    } on FileConflictException {
      rethrow; // the caller has the disk content and a screen to show it on
    } on FileOperationException {
      rethrow;
    } catch (e) {
      Log.e('❌ BacklogRepository: cannot write $path', error: e);
      throw FileOperationException(
        'Failed to write the backlog',
        filePath: path,
        details: e.toString(),
        originalError: e,
      );
    }
  }
}

/// What the backlog file held, and when it last changed.
class BacklogRead {
  final String content;
  final DateTime? modified;

  const BacklogRead({required this.content, this.modified});

  /// What the rule makes of the content: which lines wait and which were put
  /// aside. Asked once per read, which is what keeps the dot's count and the
  /// tab's list one answer about one file rather than two about two moments.
  BacklogReading get reading => Backlog.read(content);
}
