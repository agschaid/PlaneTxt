import 'package:planetxt_core/planetxt_core.dart';

/// One day, note or the backlog matching a search, with the lines that matched.
class SearchHit {
  /// The day (`yyyyMMdd`) for a daily file, null for a note or the pile.
  final String? date;
  final NoteFile? note;
  final List<String> lines;

  /// Which line of the pile's file the first match stands on, for a hit there;
  /// null for a day or a note. The pile is one file rather than a shelf of them,
  /// so a hit in it is a line of it - and a line the app has a way of opening
  /// on, which a search that only says "the backlog" would leave the person to
  /// look for.
  final BacklogLine? backlog;

  const SearchHit.day(String this.date, this.lines)
      : note = null,
        backlog = null;
  const SearchHit.note(NoteFile this.note, this.lines)
      : date = null,
        backlog = null;
  const SearchHit.backlog(BacklogLine this.backlog, this.lines)
      : date = null,
        note = null;
}

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a', 'å': 'a', //
  'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'î': 'i', 'ï': 'i', 'í': 'i', 'ì': 'i', 'ñ': 'n', //
  'ô': 'o', 'ö': 'o', 'ó': 'o', 'ò': 'o', 'õ': 'o', //
  'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u', 'ÿ': 'y', //
  'œ': 'oe', 'æ': 'ae', 'ß': 'ss',
};

/// [text] lowercased without accents: "Réunion" and "reunion" match.
String foldForSearch(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}

/// The days, the pile and the notes containing [query], ignoring case and
/// accents: days newest first, then the backlog (`backlog`, the file's content,
/// which the tab keeps read), then notes whose name matches, then notes whose
/// text does. Each hit keeps at most [maxLines] matching lines.
///
/// The pile is searched as the file it is rather than as the two lists the tab
/// makes of it: a word may sit in a chapter's header or in a line another
/// program marked, and neither is less of an answer for not being an idea.
List<SearchHit> searchAll(
  String query, {
  required Iterable<DailyFile> dailies,
  required Iterable<NoteFile> notes,
  String? backlog,
  int maxLines = 3,
}) {
  final folded = foldForSearch(query.trim());
  if (folded.isEmpty) return const [];

  /// The lines of [content] that answer, trimmed as a preview is, and where the
  /// first of them stands in the file. Only the pile has a use for the place:
  /// a day and a note are opened whole.
  ({List<String> lines, BacklogLine? at}) answering(String content) {
    // The pile's own splitter, so a line counted here is the line the editor
    // is brought to.
    final raw = MarkdownParser.splitLines(content);
    final lines = <String>[];
    BacklogLine? at;
    for (var i = 0; i < raw.length; i++) {
      final line = raw[i].trim();
      if (!foldForSearch(line).contains(folded)) continue;
      lines.add(line);
      at ??= BacklogLine(line: i, text: raw[i]);
      if (lines.length == maxLines) break;
    }
    return (lines: lines, at: at);
  }

  final days = <SearchHit>[];
  for (final daily in dailies) {
    final found = answering(daily.content);
    if (found.lines.isNotEmpty) days.add(SearchHit.day(daily.date, found.lines));
  }
  days.sort((a, b) => b.date!.compareTo(a.date!));

  final pile = <SearchHit>[];
  if (backlog != null) {
    final found = answering(backlog);
    final at = found.at;
    if (found.lines.isNotEmpty && at != null) {
      pile.add(SearchHit.backlog(at, found.lines));
    }
  }

  final byName = <SearchHit>[];
  final byText = <SearchHit>[];
  for (final note in notes) {
    final found = answering(note.content);
    // Both the name and the file's stem: a folder that crosses a space to an
    // underscore shows one word and holds the other, and whichever was typed
    // is a person looking for this note. Under the plainest crossing the two
    // are the same word and the second ask costs a comparison.
    final named = foldForSearch(note.displayName).contains(folded) ||
        foldForSearch(note.fileName).contains(folded);
    if (named) {
      byName.add(SearchHit.note(note, found.lines));
    } else if (found.lines.isNotEmpty) {
      byText.add(SearchHit.note(note, found.lines));
    }
  }
  return [...days, ...pile, ...byName, ...byText];
}
