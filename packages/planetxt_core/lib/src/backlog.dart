import 'markdown_parser.dart';
import 'storage_path.dart';

/// One line of a backlog, named by where it stands in the file.
class BacklogLine {
  /// Which line of the file it is, counting from zero. Every write that takes a
  /// line away, moves it to a day, or puts one back where it stood, starts
  /// here.
  final int line;

  /// The line as the file holds it, indentation and marks and all: the backlog
  /// shows what was written to it rather than what it makes of it, which is why
  /// a row can be trusted to say what the file says, and why a write can check
  /// the line it is about to change.
  final String text;

  /// What is written under the line, the lines themselves and none of them
  /// this one: the reach [read] stepped over with it.
  ///
  /// Only a todo has a body, because only a todo's indented lines are its own -
  /// the line under an idea is an idea, and [read] lists it beside this. So an
  /// idea's answer is always empty, and a screen that folds a body has something
  /// to fold exactly where the rule says a body is.
  ///
  /// It travels with the line rather than being looked up from the file again:
  /// a row's body is read with the row, so a line piped in above cannot leave a
  /// screen holding a body that belongs to the thought below the one it shows.
  final List<String> body;

  /// Whether anything is written under this line, which is what a row asks
  /// when it decides whether to say *there is more here*. Spacing is no answer:
  /// the reach that ends a body ends past the blank lines before the next line
  /// of the file, and a row that offered to open them would open on nothing.
  bool get hasBody => body.any((line) => line.trim().isNotEmpty);

  /// [body] as text meant to be read: dedented by [MarkdownParser.dedent], so
  /// the whole block loses the indentation it shares and keeps the indentation
  /// one line has deeper than its neighbours.
  ///
  /// This is what a screen hands to a Markdown reader. The lines as the file
  /// holds them would say something false there, because four spaces are an
  /// indented code block and a body is indented by about that much; and
  /// [MarkdownParser]'s own reading of a description trims every line, which
  /// files away the nesting a hand-written body was given. Neither is what a
  /// body is for.
  ///
  /// [body] stays the thing a screen keys on and a write works from: this is the
  /// body read, not the body as it stands, and the difference is one tab in a
  /// file that another program wrote.
  String get bodyText => MarkdownParser.dedent(body).join('\n');

  const BacklogLine({
    required this.line,
    required this.text,
    this.body = const [],
  });
}

/// What reading a backlog file answered: the ideas nobody has turned into
/// anything yet, and the todos that are actionable and have no day.
class BacklogReading {
  /// The ideas, in the order the file holds them. These are the lines the tab
  /// is for: written down, not yet dealt with, and counted by its dot.
  final List<BacklogLine> ideas;

  /// The todos, in the order the file holds them: actionable, and waiting for a
  /// day the way a letter waits for a stamp. What is written under a todo
  /// belongs to it and is read with it, not beside it.
  final List<BacklogLine> todos;

  const BacklogReading({required this.ideas, required this.todos});

  /// How many ideas there are, which is what the tab's dot counts: no idea
  /// means no dot, and the dot falls as the ideas do. It is state rather than
  /// news, so there is nothing to dismiss and no count to lie about afterwards.
  ///
  /// Todos are counted nowhere. Having no day is a decision its owner made on
  /// purpose, and a dot that reddened over a pile of undated todos would be
  /// nagged at for a week and then stopped being believed - which would cost
  /// the ideas their nag too.
  int get ideaCount => ideas.length;
}

/// The backlog's one rule, read over the content of a file.
///
/// The pile holds two kinds of line and no third: an **idea** that nobody has
/// turned into anything anyone could do, and a **todo** that is actionable and
/// has no day because no day has been chosen for it. The rule takes away and
/// calls the rest ideas:
///
///  * a header is structure, at any level and however it is spelled, so it is
///    neither an idea nor a todo;
///  * a todo, `- [ ]` or `- [x]`, is actionable, and with it every line written
///    under it - which is [MarkdownParser.ownBlockEnd], the same reach the day
///    gives a todo when it carries one to another day, so a body means one thing
///    in the file, one thing in the app and one thing in the cli. A todo ticked
///    off is a todo: written down and done is dealt with;
///  * a line with nothing on it is spacing between two thoughts, not a thought
///    of its own;
///  * *everything else is an idea, and nags.*
///
/// Nothing hides here. In a day a `>` in front of an item puts it out of sight,
/// where there is something to be hidden from; this file *is* the place things go
/// to be out of the way, so a second hiding over it says nothing, and
/// `>> - [ ] Call the plumber` is an idea like any other. The alternative - a
/// mark that made a line neither an idea nor a todo - would let one character
/// hide a line a person wrote, uncounted and off every screen, which is the one
/// thing an inbox may not do.
///
/// An inbox is judged by what it keeps rather than by what it recognises, and the
/// rule is written subtractive for that. A program that knows none of this file's
/// syntax pipes in a line: it is no header and no todo, so it is an idea and the
/// dot counts it. A shape the app has never met is loud rather than quietly
/// ignored, and a file that lost what it could not parse would be worse than no
/// file.
///
/// Two consequences are worth having in hand, because they follow from the rule
/// rather than from any feel for it:
///
///  * `- &` notes, `- !` logs and `- @09:30` events are no todo, so here they are
///    ideas. A line another program marked is unmarked as far as this pile is
///    concerned, until it is sent to a day that reads the mark - which is why
///    [markTodo] leaves such a line alone rather than writing over someone
///    else's mark;
///  * a body is reached by never being looked at: the walk steps from a todo over
///    everything it holds, so an indented line is only ever seen when the line
///    above it was no todo at all. That is what "under a todo" has to mean, or a
///    program that pipes in indented text hides its own lines in a body that was
///    never there.
///
/// And one hole, taken knowingly: any header is structure, including one that was
/// piped in, so a file of `# Status` headings says nothing is an idea. The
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

  /// Which lines of [content] are ideas, and which are todos with no day, each
  /// with what stands under it. See the class comment for the rule and for what
  /// it takes on.
  static BacklogReading read(String content) {
    final lines = MarkdownParser.splitLines(content);
    final ideas = <BacklogLine>[];
    final todos = <BacklogLine>[];
    for (var i = 0; i < lines.length;) {
      final line = lines[i];
      if (line.trim().isEmpty || MarkdownParser.headerLine.hasMatch(line)) {
        i++; // spacing, or structure
      } else if (MarkdownParser.isTodoLine(line)) {
        final end = MarkdownParser.ownBlockEnd(lines, i);
        // The body comes along with the todo. The reach was already taken to
        // know where the next line of the file begins, so this costs nothing to
        // say here and a good deal to ask again line by line later: a screen
        // showing what waits under each of forty todos would otherwise read the
        // file forty times over.
        todos.add(
            BacklogLine(line: i, text: line, body: lines.sublist(i + 1, end)));
        i = end;
      } else {
        ideas.add(BacklogLine(line: i, text: line));
        i++;
      }
    }
    return BacklogReading(ideas: ideas, todos: todos);
  }

  /// The ideas. See [read].
  static List<BacklogLine> ideas(String content) => read(content).ideas;

  /// How many ideas there are: what the fourth destination's `Badge` reads.
  static int ideaCount(String content) => read(content).ideaCount;

  /// The lines [line] holds: itself, and whatever is indented under it, as the
  /// file has them.
  ///
  /// A todo holds a body and an idea holds nothing - the line under an idea is
  /// an idea of its own - so this answers with one line for everything the rule
  /// did not call a todo. It is the same reach [read] stepped over, asked
  /// again of the line it named, which is what lets a write move a todo with
  /// what belongs to it and leave no orphan behind: a todo taken out of the
  /// pile and not its body would hand the body back as an idea, nagging for a
  /// todo that is no longer there.
  ///
  /// Nothing is answered for a line the file no longer holds, which is how a
  /// write learned that a screen is asking about a pile it has not read.
  static List<String> blockOf(String content, BacklogLine line) {
    final lines = MarkdownParser.splitLines(content);
    if (line.line < 0 || line.line >= lines.length) return const [];
    final end = MarkdownParser.ownBlockEnd(lines, line.line);
    return lines.sublist(line.line, end);
  }

  /// [line] as a day reads it, or null when it is no todo.
  ///
  /// This is the shape a scheduled todo arrives in: the text with the pile's
  /// own marks taken off it, and what was indented under it as the description
  /// a day shows under its line. The parsing is the day's - [read] asks the day
  /// what a body is, and this asks the day what a todo says - so a line the
  /// pile has held since before the app saw it reaches the day saying what the
  /// day would have read from it anyway.
  static TaskItem? todoFor(String content, BacklogLine line) {
    final block = blockOf(content, line);
    if (block.isEmpty) return null;
    final items = MarkdownParser.parseTasks(block.join('\n'));
    if (items.isEmpty || items.first.line != 0) return null;
    return TaskItem(
      text: items.first.text,
      isCompleted: items.first.isCompleted,
      marks: items.first.marks,
      line: line.line,
      description: items.first.description,
    );
  }

  /// [line] as a todo, which is what the tab does with an idea it has turned
  /// into something actionable: the checkbox is the mark of that, and the rule
  /// stops counting the line as an idea in the same breath.
  ///
  /// The indentation the line has is kept, and a bullet it already carries is
  /// kept with it - `- fix the gate` gets its checkbox, not a second bullet.
  /// A line another program marked as a note, a log or an event is left as it
  /// stands: two marks on one line mean nothing, and the mark it has belongs to
  /// whoever wrote it, to be taken somewhere that reads it.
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
}
