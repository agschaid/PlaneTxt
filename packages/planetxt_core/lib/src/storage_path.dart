/// A path as a storage folder says it: relative to the folder's root,
/// `/` between the parts, and nothing that steps outside.
///
/// Everything a folder keeps its paths as - the folder the days live in,
/// the file that holds the backlog - is a path of this one kind, and the
/// rules are the same for each: a setting that can name a place outside
/// the folder a person chose is a setting worth refusing. Keeping the
/// rules here rather than in one reader means the app and the command
/// line refuse the same words, which is the point of a folder both read.
class StoragePath {
  const StoragePath._();

  /// [raw] as a root-relative path: trimmed, `\` taken for `/`, empty
  /// parts and `.` parts dropped, so `notes\.\Dailies` and
  /// `notes/Dailies/` both answer `notes/Dailies`.
  ///
  /// Null when [raw] says nothing at all, which each setting reads as
  /// "the default". A [FormatException] when it names a place the storage
  /// folder does not hold: an absolute path, a drive letter, or a `..`
  /// that steps out - a folder read on one device must not be able to
  /// reach into another one's files by what a sync tool carried in.
  static String? normalize(String raw) {
    final slashed = raw.trim().replaceAll(r'\', '/');
    if (slashed.isEmpty) return null;
    if (slashed.startsWith('/') || RegExp(r'^[A-Za-z]:').hasMatch(slashed)) {
      throw const FormatException('an absolute path');
    }
    final segments = slashed
        .split('/')
        .where((s) => s.isNotEmpty && s != '.')
        .toList();
    if (segments.isEmpty) throw const FormatException('nothing is named');
    if (segments.contains('..')) {
      throw const FormatException('leaves the storage folder');
    }
    return segments.join('/');
  }

  /// [normalize], with the parts joined onto [base] - for a setting that
  /// names a place within a folder the folder itself names, as the
  /// backlog's default sits within the dailies folder. The same refusal
  /// covers both, and silence about [relative] is [base] alone.
  static String within(String base, String relative) {
    final root = normalize(base) ?? base;
    final path = normalize(relative);
    return path == null ? root : '$root/$path';
  }
}
