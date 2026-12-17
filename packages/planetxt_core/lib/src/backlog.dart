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

/// What reading a backlog file answered: what waits, what was set apart, and
/// what has been dealt with without leaving the file.
class BacklogReading {
  /// The lines that wait, in the order the file holds them.
  final List<BacklogLine> waiting;

  /// The lines their owner put aside behind `>`, so that they are seen without
  /// waiting: [Backlog]'s rule takes them for dealt with, and the tab still
  /// lists them, so a mark is never a way to lose a line.
  final List<BacklogLine> aside;

  /// The todos the file holds that stand open, ticked or not. The rule is
  /// quiet about them - a todo is dealt with - and the tab still lists them,
  /// because a line the tab has just marked has to go somewhere the eye can
  /// follow rather than out of the screen. A todo put aside is in [aside]
  /// instead, with its marks; what is written under either belongs to it and
  /// is read with it, not beside it.
  final List<BacklogLine> todos;

  const BacklogReading({
    required this.waiting,
    required this.aside,
    required this.todos,
  });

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
///    thing in the file, one thing in the app and one thing in the cli. The
///    todo itself is listed under [BacklogReading.todos]: quiet by the rule,
///    and still a line someone wrote down;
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

  /// Which lines of [content] wait, which were put aside, and which are the
  /// file's own todos.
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
    final todos = <BacklogLine>[];
    for (var i = 0; i < lines.length;) {
      final line = lines[i];
      if (line.trim().isEmpty || MarkdownParser.headerLine.hasMatch(line)) {
        i++; // spacing, or structure
      } else if (MarkdownParser.isTodoLine(line)) {
        todos.add(BacklogLine(line: i, text: line));
        i = MarkdownParser.ownBlockEnd(lines, i); // the todo, and its body
      } else if (MarkdownParser.isSetAsideItemLine(line)) {
        aside.add(BacklogLine(line: i, text: line));
        i = MarkdownParser.ownBlockEnd(lines, i); // hidden, and its body
      } else {
        waiting.add(BacklogLine(line: i, text: line));
        i++;
      }
    }
    return BacklogReading(waiting: waiting, aside: aside, todos: todos);
  }

  /// The lines that wait. See [read].
  static List<BacklogLine> waiting(String content) => read(content).waiting;

  /// The lines their owner put aside behind `>`. See [read].
  static List<BacklogLine> aside(String content) => read(content).aside;

  /// How many lines wait: what the fourth destination's `Badge` reads.
  static int waitingCount(String content) => read(content).waitingCount;

  /// [line] as a todo, which is how a line a tool piped in becomes one every
  /// reader of the format knows: the mark is what says someone has decided
  /// what the line is, and the rule takes a todo for dealt with, so the tab's
  /// dot falls in the same breath.
  ///
  /// The indentation the line has is kept, and a bullet it already carries is
  /// kept with it - `- fix the gate` gets its checkbox, not a second bullet.
  /// A line another program marked as a note, a log or an event is left as it
  /// stands: two marks on one line mean nothing, and the mark it has belongs
  /// to whoever wrote it, to be taken somewhere that reads it.
  static String markTodo(String line) {
    if (MarkdownParser.isTodoLine(line) ||
        MarkdownParser.isNoteLine(line) ||
        MarkdownParser.isLogLine(line) ||
        MarkdownParser.isEventLine(line)) {
      return line;
    }
    final bullet = _bullet.firstMatch(line);
    if (bullet != null) {
      return '${bullet.group(1)}[ ] ${line.substring(bullet.end)}';
    }
    final at = MarkdownParser.indentOf(line);
    return '${line.substring(0, at)}- [ ] ${line.substring(at)}';
  }

  static final RegExp _bullet = RegExp(r'^(\s*[-*+]\s+)');

  /// [line] put aside behind a `>`, the mark the day puts in front of an item
  /// it is told not to show. It is one of the file's own marks rather than a
  /// deletion, which is what lets the tab list the line apart and undo the
  /// decision. See [letWait].
  ///
  /// A `>` in front of prose quotes it, and a quote the day shows - so a line
  /// that is no item yet is made one as it is hidden, and the mark it gains is
  /// the todo's. Hiding is a decision about a line, and a decision written as a
  /// quotation would leave the line waiting behind it: the mark would say one
  /// thing and the rule answer another.
  static String putAside(String line) {
    final item = markTodo(line);
    final at = MarkdownParser.indentOf(item);
    return '${item.substring(0, at)}>> ${item.substring(at)}';
  }

  /// [line] as one that waits again: taken from behind the `>`s it was hidden
  /// behind, and with the checkbox that says it is settled taken off too. What
  /// the line says, its indentation and a bullet it carries are kept; only the
  /// marks that make the rule quiet about it are taken back out.
  ///
  /// Undoing the hiding alone would not answer what the tab promises. A line
  /// [putAside] hid gained a todo mark with its `>`, and a todo does not wait,
  /// so the two marks a tab writes are taken back together - which is also
  /// what a line hidden by hand, behind a `>` and a checkbox nobody here put
  /// there, would expect. A line that is no item behind its `>` was quoted
  /// rather than hidden, and a quote is what its writer meant.
  static String letWait(String line) {
    final seen = MarkdownParser.isSetAsideItemLine(line)
        ? MarkdownParser.lookThroughMarks(line)
        : line;
    if (!MarkdownParser.isTodoLine(seen)) return seen;
    final mark = _todoMark.firstMatch(seen);
    if (mark == null) return seen;
    return '${mark.group(1)}${seen.substring(mark.end)}';
  }

  static final RegExp _todoMark =
      RegExp(r'^(\s*[-*+]\s*)\[\s*[xX\s]\s*\]\s*');
}
