import 'markdown_parser.dart';
import 'storage_path.dart';

/// One line of a backlog, named by where it stands in the file.
class BacklogLine {
  /// Which line of the file it is, counting from zero. A write that takes the
  /// line away - to a day, to a note, or nowhere - starts here.
  final int line;

  /// The line as the file holds it, indentation and marks and all: the backlog
  /// shows what was written to it, not what it makes of it. A line put aside is
  /// stored with its `>`, which is what a write that undoes one needs.
  final String text;

  const BacklogLine({required this.line, required this.text});
}

/// What reading a backlog file answered: what waits, and what was set apart.
class BacklogReading {
  /// The lines that wait, in the order the file holds them.
  final List<BacklogLine> waiting;

  /// The lines their owner put aside behind `>`, so that they are seen without
  /// waiting: [Backlog]'s rule takes them for dealt with, and the tab still
  /// lists them, so a mark is never a way to lose a line.
  final List<BacklogLine> aside;

  const BacklogReading({required this.waiting, required this.aside});

  /// How many lines wait, which is what the tab's dot counts: no line means no
  /// dot, and the dot falls as the lines do. It is state rather than news, so
  /// there is nothing to dismiss and no count to lie about afterwards.
  int get waitingCount => waiting.length;
}

/// The backlog's one rule, read over the content of a file.
///
/// A backlog is an inbox, and an inbox is judged by what it keeps rather than
/// by what it recognises. So the rule takes away and calls the rest waiting:
///
///  * a header is structure, at any level and however it is spelled, so it
///    waits nowhere;
///  * a todo is dealt with, and with it every line written under it - which is
///    [MarkdownParser.ownBlockEnd], the same reach the day gives a todo when it
///    carries one to another day or puts it out of sight, so a body means one
///    thing in the file, one thing in the app and one thing in the cli;
///  * so is a todo the day was told to hide, `>>` in front of it, and what is
///    written under that: hiding is a decision about a line rather than a line
///    no one has looked at, so it waits nowhere and sets the dot no more, and
///    it is listed under [BacklogReading.aside] for the tab to show. It cannot
///    be the way out of a pile while the pile still says it is in;
///  * a line with nothing on it is spacing between two thoughts, not a thought
///    of its own;
///  * *everything else waits.*
///
/// Nothing on the list has to be understood to be kept, which is the point of
/// writing it this round. A program that knows none of this file's syntax pipes
/// in a line: that line is no header and no todo, so it is waiting, and the tab
/// says so. A shape the app has never met is loud rather than quietly ignored,
/// and a file that lost what it could not parse would be worse than no file.
///
/// Only a `>` in front of an item is a hiding, which is what the day already
/// makes of it: a `>` in front of prose quotes it, and a quote the day shows.
/// So `>> - [ ] Call the plumber` is dealt with while `>> a thought` waits, and
/// `>> # Chapter` waits too, since a put-aside line opens no chapter.
///
/// Two consequences are worth having in hand, because they follow from the rule
/// rather than from any feel for it:
///
///  * `- &` notes, `- !` logs and `- @09:30` events are no todo, so here they
///    wait. A line another program marked is unmarked until it is sent
///    somewhere that reads the mark.
///  * A todo ticked off is a todo, so it does not nag: written down and done is
///    dealt with. What is written under it travels with it the same way.
///
/// And one hole, taken knowingly: any header is structure, including one that
/// was piped in, so a file of `# Status` headings says nothing is waiting. The
/// alternative - structure only for the chapter patterns one folder happens to
/// know - would have a backlog organised under headings of its own nag for as
/// long as it was kept.
class Backlog {
  /// The name the file has where the folder says nothing of it. It is a
  /// name rather than a path because the default sits beside the day
  /// files, and where those live is a setting of its own.
  static const defaultFileName = 'backlog.md';

  /// Where the file lives: [said], the folder's word in `backlog.file`,
  /// when it says a place within the storage folder, else the default
  /// beside [dailiesFolder].
  ///
  /// A word naming a place outside the storage folder is no word about
  /// the backlog, so it is refused here rather than trusted: a folder read
  /// on one device must not be steered by a sync tool into another one's
  /// files. Each reader decides how loudly to say so - the app falls back
  /// to the default and logs, a command line answers an error.
  static String pathFor({required String dailiesFolder, String? said}) {
    final path = said == null ? null : StoragePath.normalize(said);
    return path ?? StoragePath.within(dailiesFolder, defaultFileName);
  }

  /// Which lines of [content] wait, and which were put aside.
  ///
  /// A body is reached by never being looked at: the walk steps from an item
  /// over everything it holds, so an indented line is only ever seen when the
  /// line above it was no item at all. That is what "under a todo" has to mean
  /// - a program that pipes in indented text has its lines waiting rather than
  /// hidden inside a body that was never there.
  static BacklogReading read(String content) {
    final lines = MarkdownParser.splitLines(content);
    final waiting = <BacklogLine>[];
    final aside = <BacklogLine>[];
    for (var i = 0; i < lines.length;) {
      final line = lines[i];
      if (line.trim().isEmpty || MarkdownParser.headerLine.hasMatch(line)) {
        i++; // spacing, or structure
      } else if (MarkdownParser.isTodoLine(line)) {
        i = MarkdownParser.ownBlockEnd(lines, i); // the todo, and its body
      } else if (MarkdownParser.isSetAsideItemLine(line)) {
        aside.add(BacklogLine(line: i, text: line));
        i = MarkdownParser.ownBlockEnd(lines, i); // hidden, and its body
      } else {
        waiting.add(BacklogLine(line: i, text: line));
        i++;
      }
    }
    return BacklogReading(waiting: waiting, aside: aside);
  }

  /// The lines that wait. See [read].
  static List<BacklogLine> waiting(String content) => read(content).waiting;

  /// The lines their owner put aside behind `>`. See [read].
  static List<BacklogLine> aside(String content) => read(content).aside;

  /// How many lines wait: what the fourth destination's `Badge` reads.
  static int waitingCount(String content) => read(content).waitingCount;
}
