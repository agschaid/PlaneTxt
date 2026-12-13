// Read a whole day, write to it, and ask how little the write was allowed to
// change.
//
// The obvious version of this test would be `write(parse(x)) == x`, and it is
// not expressible here: the app has no writer that turns a parsed day back
// into text. MarkdownParser only reads, and DailyContentHelper splices new
// lines into the text that is already on disk, so the output of a write is
// meant to differ from its input — by exactly the item that was added, and by
// nothing else. That is what the properties below say, over and over, for
// every day a generator can produce:
//
//   * a write with nothing to write changes nothing at all,
//   * a write that adds one item adds that item and nothing else,
//   * no line disappears, no line moves, no line is re-indented,
//   * no empty line is removed and at most one is added,
//   * what the parser read before the write it still reads after it,
//   * a write the app can undo leaves the file as it found it.
//
// The corpus is generated from a fixed seed, so a failure is reproducible;
// raise [_seeds] to widen it. Each seed yields two days: one in the layout the
// app itself writes, one with everything someone typing markdown may produce.
// Together they give every property below some 15000 (day, write) pairs, of
// which a handful are excluded as described next.
//
// Where a property does not hold for a given write path, that path is left out
// of the loop and the comment names the test in
// daily_write_property_bad_cases_test.dart that pins today's behaviour. Fixing
// the writer fails that test, and the path can then join the property here.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/models/calendar_event.dart';
import 'package:planetxt/utils/daily_content_helper.dart';
import 'package:planetxt/utils/markdown_parser.dart';

const _date = '20261212';
const _eventsChapter = AppConstants.defaultEventHeaderRegex;
const _todosChapter = AppConstants.defaultTodoHeaderRegex;
const _logsChapter = AppConstants.defaultLogHeaderRegex;

/// The item each write adds. The generators never use this word, so a line
/// holding it can only be the new item's.
const _newEvent = '- @12:34 quiet newt';
const _newTodo = '- [ ] quiet newt';
const _newLog = '- 12:34 quiet newt';
const _newText = 'quiet newt';

/// Days generated per shape.
const _seeds = 1500;

/// The writes that add something to a day, named after the action behind them.
/// DailyContentHelper has three more: setTodoDone and removeUndoneTodos, which
/// the last group below exercises as the app's only undo, and
/// insertAfterHeader, which no screen calls and
/// daily_content_helper_test.dart covers.
final _writes = <String, String Function(String content)>{
  // the quick-add sheet
  'quick-add an event': (c) =>
      DailyContentHelper.insertAfterLastEvent(c, _newEvent, _eventsChapter),
  'quick-add a todo': (c) =>
      DailyContentHelper.insertAfterLastTodo(c, _newTodo, _todosChapter),
  'quick-add a log': (c) =>
      DailyContentHelper.insertAtEndOfSection(c, _newLog, _logsChapter),
  // "add to PlaneTxt" from a calendar app, through the share intent
  'share calendar events': (c) => DailyContentHelper
      .insertEventsChronologically(c, [_newEvent], _eventsChapter),
  // an .ics file opened in the app
  'import an ics file': (c) =>
      DailyContentHelper.insertEvents(c, [_imported], _eventsChapter).content,
};

/// The lines each write is allowed to add.
final _added = <String, List<String>>{
  'quick-add an event': [_newEvent],
  'quick-add a todo': [_newTodo],
  'quick-add a log': [_newLog],
  'share calendar events': [_newEvent],
  'import an ics file': [_newEvent],
};

CalendarEvent get _imported => CalendarEvent(
      title: _newText,
      time: DateTime(2026, 12, 12, 12, 34),
      description: '',
      date: _date,
    );

void main() {
  group('a write changes nothing but its own item', () {
    test('the day keeps every line it had', () {
      for (final o in _outcomes) {
        expect(o.lostLines, isEmpty, reason: o.report);
      }
    });

    test('the only new lines are the item that was asked for', () {
      for (final o in _outcomes) {
        expect(o.extraLines, isEmpty, reason: o.report);
        for (final line in _added[o.writeName]!) {
          expect(o.afterLines, contains(line), reason: o.report);
        }
      }
    });

    test('the lines that were there keep their order', () {
      for (final o in _outcomes) {
        expect(o.orderKept, isTrue, reason: o.report);
      }
    });

    test('no empty line is removed, and at most one is added', () {
      for (final o in _outcomes) {
        expect(o.blankDelta, inInclusiveRange(0, 1), reason: o.report);
      }
    });
  });

  group('a write changes nothing but the item it wrote', () {
    test('every event of the day is still there, same description', () {
      for (final o in _outcomes) {
        expect(o.eventsKept, isTrue, reason: o.report);
      }
    });

    test('every todo of the day is still there, same state', () {
      for (final o in _outcomes) {
        expect(o.todosKept, isTrue, reason: o.report);
      }
    });

    test('every log and note of the day is still there', () {
      for (final o in _outcomes) {
        expect(o.freeTextKept, isTrue, reason: o.report);
      }
    });
  });

  group('writing nothing writes nothing', () {
    test('sharing no calendar events leaves the day alone', () {
      for (final day in _corpus) {
        expect(
          DailyContentHelper.insertEventsChronologically(
              day.content, [], _eventsChapter),
          day.content,
          reason: '$day',
        );
      }
    });

    test('an ics import with no event leaves the day alone', () {
      for (final day in _corpus) {
        expect(
          DailyContentHelper.insertEvents(day.content, [], _eventsChapter)
              .content,
          day.content,
          reason: '$day',
        );
      }
    });

    test('carrying over no todo leaves the day alone', () {
      for (final day in _corpus) {
        expect(
          DailyContentHelper.removeUndoneTodos(day.content, []),
          day.content,
          reason: '$day',
        );
      }
    });

    // The three quick-adds are not in this group: they have no empty call, an
    // item is always what they were asked for.
  });

  group('a write the app can undo restores the day', () {
    test('tapping a todo checkbox and tapping it back changes nothing', () {
      for (final day in _corpus) {
        final tasks = MarkdownParser.parseTasks(day.content);
        if (tasks.isEmpty) continue;
        final tapped = DailyContentHelper.setTodoDone(
            day.content, tasks.first, !tasks.first.isCompleted);
        final back = DailyContentHelper.setTodoDone(
            tapped, _sameTaskIn(tapped, tasks.first), tasks.first.isCompleted);
        expect(back, day.content, reason: '$day');
      }
    });

    // Not byte-for-byte: quick-adding into an empty Todos chapter adds the
    // empty line that separates a chapter, and carrying the todo away again
    // does not take it back — see "BUG: the empty line the insertion brought
    // stays behind" in daily_write_property_bad_cases_test.dart.
    test('a quick-added todo that is carried away leaves no text behind', () {
      for (final day in _corpus) {
        final added = DailyContentHelper.insertAfterLastTodo(
            day.content, _newTodo, _todosChapter);
        expect(
          _nonBlank(DailyContentHelper.removeUndoneTodos(added, [_newText])),
          _nonBlank(day.content),
          reason: '$day',
        );
      }
    });

    test('in a day the app wrote, quick-add then carry-over is a no-op', () {
      for (final day
          in _corpus.where((d) => d.writtenByTheApp && d.hasTodos)) {
        final added = DailyContentHelper.insertAfterLastTodo(
            day.content, _newTodo, _todosChapter);
        expect(
          DailyContentHelper.removeUndoneTodos(added, [_newText]),
          day.content,
          reason: '$day',
        );
      }
    });

    test('a todo carried to another day arrives with what it held', () {
      for (final day in _corpus) {
        for (final todo in MarkdownParser.parseTasks(day.content)) {
          if (todo.isCompleted) continue;
          // A header is no block's text, so a description holding one is
          // read back short of it — the limit `# Logs` ends a block, which
          // a description of an event has always had too.
          if (todo.description
              .split('\n')
              .any((line) => MarkdownParser.headerLine.hasMatch(line.trim()))) {
            continue;
          }
          final target = DailyContentHelper.insertAfterLastTodo(
              '# ✅ Todos\n', DailyContentHelper.todoBlock(todo), _todosChapter);
          final carried = _todoSummaries(target);
          // The block arrived whole, and what it holds of todos came along as
          // todos of the new day besides — nothing else turned up.
          expect(carried.first,
              _summary(todo.isCompleted, todo.text, todo.description),
              reason: '$day\n--- the todo at line ${todo.line}');
          expect(carried.length,
              1 + MarkdownParser.parseTasks(todo.description).length,
              reason: '$day\n--- the todo at line ${todo.line}');
        }
      }
    });
  });

  group('replaying a write that deduplicates changes nothing', () {
    test('the same ics file imported twice adds its event once', () {
      for (final o in _outcomes.where(_isImport)) {
        final again = DailyContentHelper.insertEvents(
            o.after, [_imported], _eventsChapter);
        expect(again.content, o.after, reason: o.report);
        expect(again.added, 0, reason: o.report);
      }
    });

    // Sharing looks for duplicates inside the events chapter only, so a day
    // without one gets a second copy: see "BUG: sharing the same events twice
    // into a day without an events chapter adds them twice" in
    // daily_write_property_bad_cases_test.dart.
    test('the same events shared twice into a chapter are added once', () {
      for (final o in _outcomes.where(
          (o) => o.writeName == 'share calendar events' && o.day.hasEvents)) {
        expect(
          DailyContentHelper.insertEventsChronologically(
              o.after, [_newEvent], _eventsChapter),
          o.after,
          reason: o.report,
        );
      }
    });
  });
}

// --- the corpus -----------------------------------------------------------

/// One day of the corpus.
class _Day {
  const _Day(this.label, this.content, {this.writtenByTheApp = false});

  final String label;
  final String content;

  /// Whether the day is in the layout the app writes itself, as opposed to
  /// whatever comes out of the markdown editor.
  final bool writtenByTheApp;

  /// Whether a write has an events chapter to work in, which every insertion
  /// that looks for a header assumes.
  bool get hasEvents =>
      RegExp(_eventsChapter, multiLine: true).hasMatch(content);

  /// Whether the Todos chapter has something to insert after, which is what
  /// the todo quick-add assumes: an empty chapter gets a separating empty
  /// line along with its first item.
  bool get hasTodos => MarkdownParser.parseTasks(content).isNotEmpty;

  @override
  String toString() => '$label:\n$content\n<end of day>';
}

final _corpus = <_Day>[
  _Day('the day a new install starts from', AppConstants.defaultDailyTemplate,
      writtenByTheApp: true),
  for (var seed = 0; seed < _seeds; seed++) ...[
    _Day('written by the app, seed $seed', _Days(Random(seed)).byTheApp(),
        writtenByTheApp: true),
    _Day('typed by hand, seed $seed', _Days(Random(seed)).byHand()),
  ],
];

/// One (day, write) pair, measured once for every property that needs it.
class _Outcome {
  _Outcome(this.day, this.writeName)
      : after = _writes[writeName]!(day.content);

  final _Day day;
  final String writeName;
  final String after;

  String get before => day.content;

  List<String> get beforeLines => _nonBlank(before);
  List<String> get afterLines => _nonBlank(after);

  /// Lines of the day the result no longer has.
  List<String> get lostLines => _minus(beforeLines, afterLines);

  /// Lines the result has beyond the item the write was asked to add.
  List<String> get extraLines =>
      _minus(_minus(afterLines, beforeLines), _added[writeName]!);

  bool get orderKept => _isSubsequence(beforeLines, afterLines);

  int get blankDelta => _blanks(after) - _blanks(before);

  bool get eventsKept =>
      _includes(_eventSummaries(before), _eventSummaries(after));

  bool get todosKept =>
      _includes(_todoSummaries(before), _todoSummaries(after));

  bool get freeTextKept => _includes(_freeText(before), _freeText(after));

  String get report =>
      '${day.label}, then: $writeName\n--- the day\n$before\n'
      '--- what the write made of it\n$after\n<end>';
}

final _outcomes = [
  for (final day in _corpus) //
    for (final name in _writes.keys) _Outcome(day, name),
];

bool _isImport(_Outcome o) => o.writeName == 'import an ics file';

/// A day's worth of lines, in the two shapes every write has to cope with.
class _Days {
  _Days(this._random);

  final Random _random;
  int _word = 0;

  String _pick(List<String> options) =>
      options[_random.nextInt(options.length)];
  String _indent() => _pick(['', '  ', '    ', '\t', '      ']);
  String _hour() => _pick(['07', '09', '10', '12', '14', '23']);
  String _minute() => _pick(['00', '15', '30', '45']);
  String _text() =>
      ['alpha', 'bravo', 'charlie', 'delta', 'echo', 'fox'][_word++ % 6];

  /// The layout the app writes itself: items at the left margin, descriptions
  /// indented by two spaces, one empty line between the chapters.
  String byTheApp() {
    final lines = <String>[];
    for (final chapter in [
      '# 📅 Events',
      '# ✅ Todos',
      '# 📝 Logs',
      '# 🗒️ Notes',
    ]) {
      lines.addAll([chapter, '']);
      final items = 1 + _random.nextInt(3);
      for (var i = 0; i < items; i++) {
        switch (chapter) {
          case '# 📅 Events':
            // Every now and then an event with no time, which the app puts
            // above the timed ones.
            lines.add(_random.nextInt(4) == 0
                ? '- @ ${_text()}'
                : '- @${_hour()}:${_minute()} ${_text()}');
            for (var d = 0; d < _random.nextInt(3); d++) {
              lines.add('  ${_text()} prose');
            }
          case '# ✅ Todos':
            lines.add(
                _random.nextBool() ? '- [ ] ${_text()}' : '- [x] ${_text()}');
          case '# 📝 Logs':
            lines.add('- ${_hour()}:${_minute()} ${_text()}');
          default:
            lines.add('- ${_text()} ${_text()}');
        }
      }
      lines.add('');
    }
    return lines.join('\n');
  }

  /// Everything a person typing markdown leaves behind: chapters that only
  /// look like the app's, items at any indent, prose where an item should be,
  /// times that almost parse, explicit markers with what is indented under
  /// them, and both line endings.
  String byHand() {
    final lines = <String>[];
    final count = 6 + _random.nextInt(20);
    for (var i = 0; i < count; i++) {
      final line = switch (_random.nextInt(15)) {
        // chapters that only look like the app's
        0 || 1 => _pick([
            '# 📅 Events',
            '# Events',
            '## Events',
            '# ✅ Todos',
            '# ✅ Tasks',
            '# 📝 Logs',
            '# Journal',
            '# 🗒️ Notes',
            '# Other',
            '### 📝 Logs',
            '#nospace',
          ]),
        2 || 3 => '${_indent()}- @${_hour()}:${_minute()} ${_text()}',
        // a time that almost parses
        4 => '${_indent()}- @${_pick(['9:5', '25:70'])} ${_text()}',
        5 || 6 => '${_indent()}- [${_pick([' ', 'x'])}] ${_text()}',
        7 => '${_indent()}- ${_text()} ${_text()}',
        8 => '${_indent()}${_text()} ${_text()} ${_text()}',
        9 => '${_indent()}- ${_text()}',
        // an explicit log
        10 => '${_indent()}- ! ${_text()} ${_text()}',
        // an explicit note, and prose a space short of one
        11 => '${_indent()}- ${_pick(['& ', '&'])}${_text()} ${_text()}',
        // an event with no time, and prose a space short of one
        12 => '${_indent()}- ${_pick(['@ ', '@'])}${_text()} ${_text()}',
        // a marker with nothing to say
        13 => '${_indent()}- ${_pick(['!', '&', '@'])}',
        _ => '',
      };
      lines.add(line);
      // What a person leaves under the line they just typed: one that reaches
      // deeper, which the item holds, or one at the margin, which the day
      // keeps for itself.
      if (_random.nextInt(4) == 0) {
        lines.add('${_pick(['  ', '    ', '\t', ''])}${_text()} ${_text()}');
      }
    }
    final content = lines.join('\n');
    return _random.nextInt(4) == 0 ? content.replaceAll('\n', '\r\n') : content;
  }
}

// --- measuring a day before and after a write -----------------------------

List<String> _lines(String content) {
  final lines = content.split(RegExp(r'\r?\n'));
  if (lines.isNotEmpty && lines.last.isEmpty) lines.removeLast();
  return lines;
}

List<String> _nonBlank(String content) =>
    _lines(content).where((l) => l.isNotEmpty).toList();

int _blanks(String content) => _lines(content).where((l) => l.isEmpty).length;

/// The lines of [from] that [keep] does not have, counted like a multiset.
List<String> _minus(List<String> from, List<String> keep) {
  final pool = keep.toList();
  final left = <String>[];
  for (final line in from) {
    if (!pool.remove(line)) left.add(line);
  }
  return left;
}

bool _isSubsequence(List<String> wanted, List<String> got) {
  var i = 0;
  for (final line in got) {
    if (i < wanted.length && wanted[i] == line) i++;
  }
  return i == wanted.length;
}

/// Whether every element of [wanted] still occurs in [got].
bool _includes(List<String> wanted, List<String> got) =>
    _minus(wanted, got).isEmpty;

/// Time, title and description: what the day view shows of an event.
List<String> _eventSummaries(String content) =>
    MarkdownParser.parseEvents(_date, content)
        .map((e) => '${e.time}|${e.displayTitle}|${e.description}')
        .toList();

List<String> _todoSummaries(String content) => [
      for (final t in MarkdownParser.parseTasks(content))
        _summary(t.isCompleted, t.text, t.description),
    ];

/// A todo as the day lists it: its state, its text, and what it holds under
/// its line.
String _summary(bool done, String text, String description) =>
    '${done ? 'x' : ' '} $text${_shown(description)}';

List<String> _freeText(String content) {
  final text =
      MarkdownParser.parseFreeText(content, logHeaderRegex: _logsChapter);
  return [
    ...text.logs.map((l) => 'log: ${l.text}${_shown(l.description)}'),
    ...text.notes.map((n) => 'note: ${n.text}${_shown(n.description)}'),
  ];
}

/// What an item holds under its line, so a property that says the day is
/// still the day says it about the description as well.
String _shown(String description) => description.isEmpty
    ? ''
    : '|${description.replaceAll('\n', '⏎')}';

/// The parsed [task] again, as it is in [content], which the caller just
/// changed: the tap moved the checkbox, nothing else.
TaskItem _sameTaskIn(String content, TaskItem task) =>
    MarkdownParser.parseTasks(content).firstWhere(
        (t) => t.text == task.text,
        orElse: () => task);
