import 'calendar_event.dart';
import 'log.dart';
import 'todo_mark.dart';

/// Single source of truth for the regular expressions used to recognise
/// task and event lines in daily markdown. Keeping these as `static final`
/// avoids re-compiling the patterns on every parse and also keeps the
/// recognition rules consistent across the parser, the content helpers,
/// and the notification service.
class MarkdownParser {
  /// Matches the shape of a todo line (with or without text after `]`).
  /// Used for "is this line part of the tasks section" detection.
  static final RegExp todoLine =
      RegExp(r'^\s*[-*+]\s*\[\s*[xX\s]\s*\]');

  /// Matches a todo line whose box is ticked.
  static final RegExp doneTodoLine = RegExp(r'^\s*[-*+]\s*\[\s*[xX]\s*\]');

  /// Matches a todo line that has text. Group 1 is the checkbox content
  /// (`x`, `X` or whitespace), group 2 the group of signs written after the
  /// box - see `TodoMark` - and group 3 the task text.
  ///
  /// The group has to stand after a space and have something to say: a line
  /// whose whole text is signs (`- [ ] !`) is a todo that says `!`, and
  /// `!important` is a task about an exclamation rather than an important one.
  /// A group written against the box (`- [ ]!x`) is still read, because the
  /// signs soak up the missing space rather than making the line vanish.
  static final RegExp _todoLineWithText =
      RegExp(r'^\s*[-*+]\s*\[\s*([xX\s])\s*\]\s*([?!_]*)\s+(.+)$');

  /// Matches an event line: bullet followed by `@HH:MM` (24h).
  /// Group 1 is hours (1-2 digits), group 2 is minutes (2 digits).
  static final RegExp eventLine =
      RegExp(r'^\s*[-*+]\s*@(\d{1,2}):(\d{2})\b\s*(.*)$');

  /// Matches an event with no time, which runs the whole day: a bullet, `@`,
  /// a space, then its text — `- @ Birthday`. Group 1 is that text. As for a
  /// log or a note, a marker with nothing to say is no event, and a `@` that
  /// runs straight into a word (`- @alice`) is prose.
  static final RegExp allDayEventLine =
      RegExp(r'^\s*[-*+]\s*@\s+(\S.*)$');

  /// Matches the start of an explicit log: a bullet and `!`, with a space or
  /// nothing after the marker — `- !` alone is a marker that says nothing, as
  /// an empty checkbox is no task. A log is one wherever it sits, not only
  /// under the header the user names the logs chapter.
  static final RegExp logLine = RegExp(r'^\s*[-*+]\s*!(?:\s|$)');

  /// Matches the start of an explicit note: a bullet and `&`, with a space or
  /// nothing after the marker. A note is one wherever it sits, not only
  /// outside the logs chapter.
  static final RegExp noteLine = RegExp(r'^\s*[-*+]\s*&(?:\s|$)');

  /// Matches any header (level 1-6); group 1 holds its `#`s, which say how
  /// deep the chapter is.
  static final RegExp headerLine = RegExp(r'^\s*(#{1,6})\s+');

  /// How deep the chapter [line] opens is: how many `#` it starts with, or 0
  /// for a line that is no header. A chapter holds every header deeper than
  /// its own, which is what makes a sub-chapter part of it.
  static int headerLevel(String line) =>
      headerLine.firstMatch(line)?.group(1)!.length ?? 0;

  /// Matches a non-task bullet line (used by parseNotes).
  static final RegExp _bulletLine = RegExp(r'^\s*[-*+]\s+');

  /// Matches a line the day puts aside: a run of `>` over the line's own
  /// indentation, each taking at most one space after it. `>` is markdown's
  /// own way to set a passage apart, which is why a comment looks like a
  /// quotation everywhere the day is read and not only here.
  static final RegExp _setAside = RegExp(r'^(\s*)((?:\s*>\s*)+)(.*)$');

  static final RegExp _setAsideMark = RegExp(r'>\s?');

  static final RegExp _lineBreak = RegExp(r'\r?\n');

  /// Split [content] into lines, accepting CRLF as well as LF: files edited
  /// on Windows keep a trailing `\r` on every line otherwise, and none of
  /// the `...$` patterns above would match.
  static List<String> splitLines(String content) => content.split(_lineBreak);

  /// True if [line] is a markdown todo (checked or unchecked).
  static bool isTodoLine(String line) => todoLine.hasMatch(line);

  /// True if [line] is a todo whose box is ticked. A pile counts a ticked todo
  /// a todo - written down and done is dealt with, and it is still not a
  /// thought to wonder at - while a listing that speaks of what is left to do
  /// wants these apart from the rest.
  static bool isDoneTodoLine(String line) => doneTodoLine.hasMatch(line);

  /// True if [line] is an event line — a bullet followed by `@HH:MM`, or by
  /// `@ ` for an event that runs the whole day.
  static bool isEventLine(String line) =>
      eventLine.hasMatch(line) || allDayEventLine.hasMatch(line);

  /// True if [line] is an explicit log, `- ! <text>`.
  static bool isLogLine(String line) => logLine.hasMatch(line);

  /// True if [line] is an explicit note, `- & <text>`.
  static bool isNoteLine(String line) => noteLine.hasMatch(line);

  /// True if [line] is a line the day was told not to show: a `>` in front of
  /// a task, an event, a log or a note. A `>` in front of anything else quotes
  /// it, which the day shows, so a write that edits the day leaves a line put
  /// aside as it was written rather than marking it twice.
  static bool isSetAsideItemLine(String line) {
    final look = _lookThrough(line);
    return look.setAside > 0 && _isItem(_kindOf(look));
  }

  /// How far [line] stands from the margin once the `>`s in front of it are
  /// looked through: where the reader gives it a place among the lines of the
  /// day, which is where it stood before it was put aside.
  static int indentBehind(String line) => indentOf(_lookThrough(line).seen);

  /// [line] as the reader sees it once the `>`s in front of it are looked
  /// through: what stood there before the day was told to set it apart, which
  /// is what a write takes back when it undoes one. A line with no mark is
  /// itself, so a caller can tell the two apart by the answer changing.
  static String lookThroughMarks(String line) => _lookThrough(line).seen;

  /// Parse tasks from markdown content, each with whatever is indented under
  /// its line as its description.
  static List<TaskItem> parseTasks(String content) {
    final tasks = <TaskItem>[];
    final lines = splitLines(content);
    final seen = _read(lines);
    for (var i = 0; i < lines.length; i++) {
      if (seen.hidden[i]) continue; // put aside: the day holds no task here
      final m = _todoLineWithText.firstMatch(lines[i]);
      if (m == null) continue;
      tasks.add(TaskItem(
        text: m.group(3)!.trim(),
        isCompleted: m.group(1)!.toLowerCase() == 'x',
        marks: TodoMark.parse(m.group(2)!),
        line: i,
        description: _descriptionOf(seen, lines, i),
      ));
    }
    return tasks;
  }

  /// Parse the notes of [content] — the notes [parseFreeText] tells from the
  /// logs.
  static List<DayLine> parseNotes(String content, {String? logHeaderRegex}) =>
      parseFreeText(content, logHeaderRegex: logHeaderRegex).notes;

  /// Split the free text of [content] between logs and notes. A line that
  /// says what it is — `- !` for a log, `- &` for a note — is one wherever it
  /// sits; a line that does not is a log in the first chapter [logHeaderRegex]
  /// names and in that chapter's sub-chapters, and a note everywhere else.
  /// With [notesOnlyInNotesChapter], which is the user's choice, a line that
  /// says nothing about itself is a note only in the first chapter
  /// [notesHeaderRegex] names and in that chapter's sub-chapters: elsewhere it
  /// is prose, which the day keeps to itself. A pattern that is missing or
  /// broken says nothing, and the day keeps its unmarked lines as notes, as it
  /// always did. Bullet and marker are stripped, so what the day shows is the
  /// text the user wrote, and a line that says what it is keeps whatever is
  /// indented under it as its description.
  static ({List<DayLine> notes, List<DayLine> logs}) parseFreeText(
    String content, {
    String? logHeaderRegex,
    String? notesHeaderRegex,
    bool notesOnlyInNotesChapter = false,
  }) {
    final notes = <DayLine>[];
    final logs = <DayLine>[];
    final logChapter = _Chapter(_headerRegex(logHeaderRegex));
    final notesChapter = _Chapter(
        notesOnlyInNotesChapter ? _headerRegex(notesHeaderRegex) : null);
    // A day that cannot say which chapter holds its notes — no pattern, or one
    // the reader cannot compile — keeps its unmarked lines as notes, as it
    // always did: a setting that breaks should hide nothing.
    final scoped = notesOnlyInNotesChapter && notesChapter.reads;
    final lines = splitLines(content);
    final seen = _read(lines);
    var inLogs = false;
    // A line written above every header stands in no chapter at all.
    var inNotes = !scoped;
    for (var i = 0; i < lines.length; i++) {
      final kind = seen.kinds[i];
      if (kind == _LineKind.header) {
        inLogs = logChapter.holds(lines[i]);
        if (scoped) inNotes = notesChapter.holds(lines[i]);
        continue;
      }
      final trimmed = lines[i].trim();
      // A line the day was told not to show shows nowhere: not as a log, not
      // as a note, not as the prose of a chapter.
      if (seen.hidden[i]) continue;
      // A line of a description is the event's, not a note of its own, and a
      // task line is a task even inside a description. A log or a note that
      // says what it is says it wherever it sits, so the block around it
      // holds the line as its text and the day lists it besides — as it does
      // a task or an event written there.
      final saysWhatItIs = kind == _LineKind.log || kind == _LineKind.note;
      final text = switch (kind) {
        _LineKind.log => _markerText(logLine, trimmed),
        _LineKind.note => _markerText(noteLine, trimmed),
        _LineKind.text when !seen.inBlock[i] => _plainText(trimmed),
        _ => '',
      };
      if (text.isEmpty) continue;
      final isLog = kind == _LineKind.log || (kind == _LineKind.text && inLogs);
      // A line that says nothing about itself, in a chapter that holds no
      // notes, is prose: the day reads it, and shows it nowhere.
      if (!isLog && kind == _LineKind.text && !inNotes) continue;
      (isLog ? logs : notes).add((
        text: text,
        // Only a line that says what it is is an item with a block of its own;
        // a line the day keeps for itself holds nothing.
        description: saysWhatItIs ? _descriptionOf(seen, lines, i) : '',
        line: i,
      ));
    }
    return (notes: notes, logs: logs);
  }

  /// What a line says once the [marker] it starts with is left out.
  static String _markerText(RegExp marker, String trimmed) =>
      trimmed.replaceFirst(marker, '').trim();

  /// A line of free text without the bullet it was written with.
  static String _plainText(String trimmed) => _bulletLine.hasMatch(trimmed)
      ? trimmed.replaceFirst(_bulletLine, '').trim()
      : trimmed;

  /// Parse events from markdown content. Only lines shaped like
  /// `- @HH:MM <title>` or `- @ <title>` (with bullet) are considered events;
  /// a stray `@9:00` mention inside a note or description is ignored.
  static List<CalendarEvent> parseEvents(String date, String content) {
    final events = <CalendarEvent>[];
    final lines = splitLines(content);

    int year, month, day;
    try {
      year = int.parse(date.substring(0, 4));
      month = int.parse(date.substring(4, 6));
      day = int.parse(date.substring(6, 8));
    } catch (e) {
      CoreLog.e('MarkdownParser: invalid date "$date"', error: e);
      return events;
    }

    final seen = _read(lines);
    for (var i = 0; i < lines.length; i++) {
      if (seen.hidden[i]) continue; // put aside: the day holds no event here
      if (seen.kinds[i] != _LineKind.event) continue;
      // The reader called the line an event on these same two patterns.
      final timed = eventLine.firstMatch(lines[i]);
      final allDay = allDayEventLine.firstMatch(lines[i]);
      if (timed == null && allDay == null) continue;

      try {
        final title = timed != null ? timed.group(3)! : allDay!.group(1)!;
        events.add(CalendarEvent(
          title: title.trim(),
          time: timed == null
              ? null
              : DateTime(year, month, day, int.parse(timed.group(1)!),
                  int.parse(timed.group(2)!)),
          description: _descriptionOf(seen, lines, i),
          date: date,
          line: i,
        ));
      } catch (e) {
        CoreLog.e('MarkdownParser: error parsing event on line ${i + 1}',
            error: e);
      }
    }
    return events;
  }

  /// Where [line] stands among the events of its day, in minutes since
  /// midnight, the way `CalendarEvent.orderMinutes` gives it for an event that
  /// was read: an event with no time — and a line that is no event — stands
  /// before every time of the day.
  static int eventOrderOf(String line) {
    final m = eventLine.firstMatch(line);
    return m == null
        ? CalendarEvent.beforeAnyTime
        : int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  }

  /// What the event [line] says, the `@` and its time left out, or null when
  /// [line] is no event line.
  static String? eventTitleOf(String line) {
    final timed = eventLine.firstMatch(line);
    if (timed != null) return timed.group(3)!.trim();
    return allDayEventLine.firstMatch(line)?.group(1)?.trim();
  }

  /// [blocks], each an event line with the lines under it, in the order a day
  /// shows its events: one with no time first, then by hour, and among events
  /// sharing an hour — or having none — in the order they came in. Events are
  /// few in a day, so the order they came in is worth keeping over the shuffle
  /// a sort makes of the events it cannot tell apart.
  static List<String> sortedEventBlocks(Iterable<String> blocks) {
    int orderOf(String block) => eventOrderOf(block.split('\n').first.trim());

    final ordered = <String>[];
    for (final block in blocks) {
      var at = 0;
      while (at < ordered.length && orderOf(ordered[at]) <= orderOf(block)) {
        at++;
      }
      ordered.insert(at, block);
    }
    return ordered;
  }

  /// The block the item at [from] holds, as the text of its description: every
  /// line trimmed, so an empty one is exactly `` — a block may hold empty lines
  /// between its paragraphs, never around them. A line that was put aside is
  /// left out: a thing the day does not show is no part of a description
  /// either, here as everywhere.
  static String _descriptionOf(_Seen seen, List<String> lines, int from) {
    final block = <String>[];
    for (var i = from + 1; i < seen.blockEnd[from]; i++) {
      if (seen.hidden[i]) continue;
      block.add(lines[i].trim());
    }
    return block.join('\n').trim();
  }

  /// [lines] with the indentation they all share taken off their fronts: the
  /// shape a block has for whoever means to read it as Markdown. What one line
  /// holds deeper than its neighbours is left standing; only what the block
  /// holds in common goes.
  ///
  /// Handing a block's lines over as the file holds them is a mistake rather
  /// than a fidelity: four spaces are an indented code block to Markdown, and a
  /// description is written indented by about that much, so the plain prose
  /// under a todo would come back as a block of monospace. What the indentation
  /// is *for* — that a line deeper than the one above it sits inside it — is the
  /// part some lines have more than the others, and that part is what a reader
  /// is left with here.
  ///
  /// A line of nothing but spacing is answered empty rather than measured:
  /// spacing says nothing about where a block sits, and one blank line carrying
  /// a stray space would otherwise lower what every other line was measured
  /// against. Indentation is counted in characters, as everywhere here, so a tab
  /// is one step in rather than the four a Markdown reader would count it as —
  /// which matters only to a body indented with tabs and spaces by turn, and both
  /// readings agree on a body indented the same way throughout.
  static List<String> dedent(List<String> lines) {
    final spoken = lines.where((line) => line.trim().isNotEmpty).toList();
    if (spoken.isEmpty) return [for (final _ in lines) ''];
    final shared = spoken
        .map((line) => line.length - line.trimLeft().length)
        .reduce((shortest, width) => width < shortest ? width : shortest);
    return [
      for (final line in lines)
        line.trim().isEmpty
            ? ''
            // The spacing goes and the rest of the line is the file's own.
            : line.substring(shared),
    ];
  }

  /// Index just past the description of the item at [index] in [lines]: where
  /// a line written after that item must go. An item that sits inside another
  /// one's description goes along with the block around it, so an insert never
  /// lands between a block's paragraphs.
  static int blockEnd(List<String> lines, int index) {
    final seen = _read(lines);
    for (var i = 0; i <= index; i++) {
      if (seen.blockEnd[i] > index) return seen.blockEnd[i];
    }
    return index + 1;
  }

  /// Index just past the description of the item at [index] itself, with no
  /// thought for the block around it: what belongs to that item alone, which
  /// is what a write that removes one item may take. A line that holds no
  /// description of its own answers with the line after it.
  static int ownBlockEnd(List<String> lines, int index) {
    final seen = _read(lines);
    return seen.blockEnd[index] >= 0 ? seen.blockEnd[index] : index + 1;
  }

  /// Lines after an event, indented no deeper than it, that still count as
  /// its description: the legacy of a description written as the paragraph
  /// under its `- @HH:MM` line. Deeper lines always count, however many: the
  /// ICS import writes them. No other item reaches them, because the
  /// unindented line under a task, a log or a note is a line of the day.
  static const int _maxLooseDescriptionLines = 4;

  /// How far [line] is indented, counted in characters: a tab counts as one.
  /// A line deeper than another line belongs to it, whatever it looks like.
  static int indentOf(String line) => line.length - line.trimLeft().length;

  /// A line as the reader sees it: with how many `>` it was put aside
  /// ([setAside]), what is left when they are looked through ([seen]), and
  /// whether it opens a chapter ([header]) — which a put-aside line never
  /// does, so a commented chapter title cannot move a chapter's bounds.
  static ({bool header, int setAside, String seen}) _lookThrough(String line) {
    final at = _setAside.firstMatch(line);
    // A `>` with nothing behind it puts nothing aside: an empty quote is the
    // quote line it always was.
    if (at == null || at.group(3)!.isEmpty) {
      return (header: headerLine.hasMatch(line), setAside: 0, seen: line);
    }
    final run = at.group(2)!;
    return (
      header: false,
      setAside: run.split('').where((c) => c == '>').length,
      // Each `>` and the one space it may take after it leave no trace, so
      // what is written behind them stands where it stood before the line was
      // put aside.
      seen: '${at.group(1)}${run.replaceAll(_setAsideMark, '')}${at.group(3)}',
    );
  }

  /// Whether the reader called [line] an item: a task, an event, a log or a
  /// note. Prose, a bullet, a header and an empty line are not, and so are
  /// never put aside — a `>` in front of them is a quotation, which shows.
  static bool _isItem(_LineKind kind) => switch (kind) {
        _LineKind.todo || _LineKind.event || _LineKind.log || _LineKind.note =>
          true,
        _ => false,
      };

  /// Whether the description block [looked] had up to [from] goes on at [from]:
  /// its first line that is not empty has to be indented deeper than the item
  /// the block belongs to and not be a header, which starts a new chapter
  /// wherever it sits. A task or an event found in the block is the block's
  /// own text and a task or event besides.
  ///
  /// The unindented lines the loose rule accepts are lazy continuation lines,
  /// and markdown knows no lazy *paragraph*: an empty line followed by a line
  /// that does not reach into the item ends the block. Only real indentation
  /// bridges an empty line.
  static bool _resumesBlock(List<_Look> looked, int from, int itemIndent) {
    for (var i = from; i < looked.length; i++) {
      if (looked[i].seen.trim().isEmpty) continue;
      return indentOf(looked[i].seen) > itemIndent && !looked[i].header;
    }
    return false;
  }

  /// What [lines] say: what each line [kinds] is, where the description of
  /// each item line [blockEnd]s — the line just past its last one, -1 for a
  /// line that is no item — which lines [inBlock] an item holds, and which
  /// [hidden] the day was told not to show.
  ///
  /// Blocks nest: a task, a log, a note or an event written inside a
  /// description is the block's own text and a task, log, note or event of the
  /// day besides, and the lines under it reach into it as well, so it is an
  /// item with a description of its own and a line of the one around it. The
  /// block that was opened first holds everything the ones inside it hold.
  ///
  /// A line put aside with `>` is [hidden] and stays the owner of what it
  /// holds, which is what keeps the prose of a hidden item from standing out
  /// of the block as notes of its own — and the prose a hidden line holds goes
  /// with it wherever it stands, so a hidden line inside a shown one leaves no
  /// body behind. Put aside with `>>`, it takes the block it holds along:
  /// everything under it is out of the day’s sight too, nested items
  /// included.
  static _Seen _read(List<String> lines) {
    final looked = [for (final line in lines) _lookThrough(line)];
    final kinds = List.filled(lines.length, _LineKind.text);
    final blockEnd = List.filled(lines.length, -1);
    final inBlock = List.filled(lines.length, false);
    final hidden = List.filled(lines.length, false);
    var heldUntil = 0; // one past the deepest line a block above has taken
    var setAsideUntil = 0; // one past a `>>` line's block
    // The items whose block holds the line, the outer one first: the last of
    // them is the one the line belongs to, since a block opened later reaches
    // no further than the one around it.
    final owners = <int>[];
    for (var i = 0; i < lines.length; i++) {
      while (owners.isNotEmpty && blockEnd[owners.last] <= i) {
        owners.removeLast();
      }
      kinds[i] = _kindOf(looked[i]);
      // Only an item is put aside by a `>`; in front of anything else the
      // mark is a quotation, and the day shows the quotation.
      final setAside = _isItem(kinds[i]) ? looked[i].setAside : 0;
      // The prose of a line that was put aside is that line's own, so it goes
      // with it — even through the block around it, which would otherwise
      // show what was hidden as the body of the item outside.
      final holder = owners.isEmpty ? -1 : owners.last;
      hidden[i] = setAside > 0 ||
          i < setAsideUntil ||
          (holder >= 0 &&
              hidden[holder] &&
              (kinds[i] == _LineKind.text || kinds[i] == _LineKind.blank));
      inBlock[i] = i < heldUntil;
      if (!_opensBlock(kinds[i], looked[i].seen.trim())) continue;
      // An item inside another item's description holds only what reaches
      // deeper than it: prose that stops there belongs to the outer one.
      final looseLines = inBlock[i] || kinds[i] != _LineKind.event
          ? 0
          : _maxLooseDescriptionLines;
      blockEnd[i] = _descriptionEnd(looked, i, looseLines);
      if (blockEnd[i] > heldUntil) heldUntil = blockEnd[i];
      if (setAside > 1 && blockEnd[i] > setAsideUntil) {
        setAsideUntil = blockEnd[i];
      }
      owners.add(i);
    }
    return (
      kinds: kinds,
      blockEnd: blockEnd,
      inBlock: inBlock,
      hidden: hidden,
    );
  }

  /// Whether a line of [kind] is an item with something to say, and so holds
  /// whatever is indented under it. A checkbox or a marker with no text says
  /// nothing: the lines under it belong to the day, not to an item that
  /// nothing shows.
  ///
  /// An item that does not say what it is — a plain bullet, prose — holds
  /// nothing either, which is what keeps the lines of the day from being
  /// swallowed one after the other. The unindented lines under an item belong
  /// to the day as well; only an event ever reached them, with its
  /// [_maxLooseDescriptionLines].
  static bool _opensBlock(_LineKind kind, String trimmed) => switch (kind) {
        _LineKind.event => true,
        _LineKind.todo => _todoLineWithText.hasMatch(trimmed),
        _LineKind.log => _markerText(logLine, trimmed).isNotEmpty,
        _LineKind.note => _markerText(noteLine, trimmed).isNotEmpty,
        _ => false,
      };

  /// The line just past the description of the event at [from]: the lines that
  /// reach deeper than it, whatever they look like, over as many empty lines
  /// and paragraphs as they like, up to a header or a line that does not reach
  /// deeper. [looseLines] is how many lines that do not reach deeper are
  /// taken as well, as long as they are plain text.
  static int _descriptionEnd(List<_Look> looked, int from, int looseLines) {
    final indent = indentOf(looked[from].seen);
    var end = from + 1;
    while (end < looked.length) {
      final trimmed = looked[end].seen.trim();
      if (trimmed.isEmpty) {
        if (!_resumesBlock(looked, end + 1, indent)) break;
      } else if (looked[end].header) {
        break; // the chapter is over, and with it the description
      } else if (indentOf(looked[end].seen) <= indent) {
        final holdsIt = looseLines > 0 &&
            _isLooseDescriptionLine(_kindOf(looked[end]), trimmed);
        if (!holdsIt) break; // a sibling item, or prose the day keeps itself
        looseLines--;
      }
      end++;
    }
    return end;
  }

  /// What the reader made of a line: empty, a header, a task, an event, an
  /// explicit log or note, or plain text. A `>` is looked through first, so a
  /// line the day was told not to show is still the item it was, and keeps the
  /// lines under it.
  static _LineKind _kindOf(_Look look) {
    final trimmed = look.seen.trim();
    return trimmed.isEmpty
        ? _LineKind.blank
        : look.header
            ? _LineKind.header
            : isTodoLine(trimmed)
                ? _LineKind.todo
                : isEventLine(trimmed)
                    ? _LineKind.event
                    : isLogLine(trimmed)
                        ? _LineKind.log
                        : isNoteLine(trimmed)
                            ? _LineKind.note
                            : _LineKind.text;
  }

  /// Whether a line at the event's own level is still taken as its
  /// description: plain text only — a bullet, a task or an event there is a
  /// line of the day of its own.
  static bool _isLooseDescriptionLine(_LineKind kind, String trimmed) =>
      kind == _LineKind.text && !_bulletLine.hasMatch(trimmed);

  /// [pattern] compiled, or null when empty or invalid (it comes from the
  /// user's settings).
  static RegExp? _headerRegex(String? pattern) {
    if (pattern == null || pattern.isEmpty) return null;
    try {
      return RegExp(pattern, multiLine: true);
    } on FormatException catch (e) {
      CoreLog.w('MarkdownParser: invalid header pattern "$pattern"',
          error: e);
      return null;
    }
  }
}

/// A chapter a header pattern names, followed as the day is read a line at a
/// time. It opens at the first header the pattern matches — a later one that
/// matches too is a chapter of its own, which is what the app looks in when it
/// inserts — and holds every header deeper than that one, so a sub-chapter
/// counts as part of it. A header of the chapter's own level or shallower is
/// the next chapter, and closes it.
class _Chapter {
  _Chapter(this._pattern);

  final RegExp? _pattern;
  bool _open = false;
  bool _seen = false;
  int _level = 0;

  /// Whether the pattern is there to read at all: an empty or broken one says
  /// nothing about the day.
  bool get reads => _pattern != null;

  /// Whether a line written under [header] stands inside the chapter.
  bool holds(String header) {
    final level = MarkdownParser.headerLevel(header);
    if (_open && level > _level) return true; // a sub-chapter: still inside
    _open = !_seen && (_pattern?.hasMatch(header) ?? false);
    _seen |= _open;
    _level = level;
    return _open;
  }
}

/// What the reader made of a file's lines: what each one [kinds] is, which
/// lines [inBlock] an item holds as its description, where the block of each
/// item line [blockEnd]s — -1 for a line that is no item — and which [hidden]
/// the day shows nowhere. See `MarkdownParser._read`.
typedef _Seen = ({
  List<_LineKind> kinds,
  List<bool> inBlock,
  List<int> blockEnd,
  List<bool> hidden,
});

/// A line as the reader sees it. See `MarkdownParser._lookThrough`.
typedef _Look = ({bool header, int setAside, String seen});

enum _LineKind { blank, header, todo, event, log, note, text }

/// A line of the day that is free text: a log or a note, with whatever was
/// indented under it as its [description].
typedef DayLine = ({
  String text,
  String description,

  /// Which line of the content the line was read from, counting from zero, so
  /// that a screen showing it can open the file again where it stands.
  int line,
});

/// The free text of a day: its logs and its notes.
typedef FreeText = ({List<DayLine> notes, List<DayLine> logs});

/// How the day tells its free text apart: the patterns of the chapters that
/// hold its logs and its notes, and whether a line that says nothing about
/// itself is prose outside the chapter of the notes. Rules are equal when they
/// say the same thing, which is how the day provider knows a memoised day
/// still answers them.
typedef FreeTextRules = ({
  String? logHeaderRegex,
  String? notesHeaderRegex,
  bool notesOnlyInNotesChapter,
});

class TaskItem {
  final String text;
  final bool isCompleted;

  /// What the line says about itself besides being done or not, as the group
  /// of signs written after its checkbox. See [TodoMark].
  final Set<TodoMark> marks;

  /// Index of the task's line in the parsed content, -1 if unknown.
  final int line;

  /// What was indented under the task's line, as [text] holds whatever the
  /// day shows under an event's title.
  final String description;

  const TaskItem({
    required this.text,
    required this.isCompleted,
    this.marks = const {},
    this.line = -1,
    this.description = '',
  });

  /// Whether the line is marked important.
  bool get isImportant => marks.contains(TodoMark.important);

  /// Where the line stands - parked, in hand, or nowhere in particular. A
  /// line claiming both is read as waiting. See [TodoMark.posture].
  TodoMark? get posture => TodoMark.posture(marks);

  /// The line's own words and its state, in the order a day writes them:
  /// the checkbox, the group of signs when there are any, then the text.
  /// Writers that rebuild a line from a parsed todo use this rather than
  /// spelling `- [ ]` themselves, which is how a mark survives being moved.
  String get asTodoLine => [
        '- [${isCompleted ? 'x' : ' '}]',
        if (marks.isNotEmpty) TodoMark.write(marks),
        text,
      ].join(' ');
}
