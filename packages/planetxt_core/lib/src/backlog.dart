import 'markdown_parser.dart';

/// One line of a backlog that no one has dealt with yet.
class WaitingLine {
  /// Which line of the file it is, counting from zero. A write that takes the
  /// line away - to a day, to a note, or nowhere - starts here.
  final int line;

  /// The line as the file holds it, indentation and marks and all: the backlog
  /// shows what was written to it, not what it makes of it.
  final String text;

  const WaitingLine({required this.line, required this.text});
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
///  * a line with nothing on it is spacing between two thoughts, not a thought
///    of its own;
///  * *everything else waits.*
///
/// Nothing on the list has to be understood to be kept, which is the point of
/// writing it this way round. A program that knows none of this file's syntax
/// pipes in a line: that line is no header and no todo, so it is waiting, and
/// the tab says so. A shape the app has never met is loud rather than quietly
/// ignored, and a file that lost what it could not parse would be worse than no
/// file at all.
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
  /// The lines that wait, in the order the file holds them.
  ///
  /// A body is reached by never being looked at: the walk steps from a todo
  /// over everything it holds, so an indented line is only ever seen when the
  /// line it belongs to was no todo. That is what "under a todo" has to mean -
  /// a program that pipes in indented text has its lines waiting rather than
  /// hidden inside a body that was never there.
  static List<WaitingLine> waiting(String content) {
    final lines = MarkdownParser.splitLines(content);
    final found = <WaitingLine>[];
    for (var i = 0; i < lines.length;) {
      final line = lines[i];
      if (line.trim().isEmpty || MarkdownParser.headerLine.hasMatch(line)) {
        i++; // spacing, or structure
      } else if (MarkdownParser.isTodoLine(line)) {
        i = MarkdownParser.ownBlockEnd(lines, i); // the todo, and its body
      } else {
        found.add(WaitingLine(line: i, text: line));
        i++;
      }
    }
    return found;
  }

  /// How many lines wait, which is what the tab's dot counts: no line means no
  /// dot, and the dot falls as the lines do. It is state rather than news, so
  /// there is nothing to dismiss and no count to lie about afterwards.
  static int waitingCount(String content) => waiting(content).length;
}
