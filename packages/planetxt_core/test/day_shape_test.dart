import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

/// The four chapters, asked for the way the app spells them now: a chapter
/// is a top-level one.
const h1 = {
  DayChapter.events: r'^#\s+.*Events?',
  DayChapter.todos: r'^#\s+.*(Todos?|Tasks?)',
  DayChapter.logs: r'^#\s+.*(Journal|Logs?)',
  DayChapter.notes: r'^#\s+.*Notes?',
};

DayShape shape(String template,
        {Map<DayChapter, String> patterns = h1}) =>
    DayShape(template: template, patterns: patterns);

void main() {
  group('the shipped shape', () {
    test('the default template answers for every chapter', () {
      final check = shape(planetxtDailyTemplate).check();
      expect(check.sound, isTrue);
      expect(check.warnings, isEmpty);
      expect(check.partOf(DayChapter.todos)!.header, '# ✅ Todos');
    });

    test('a fresh day grown from it holds the four headers, and nothing '
        'besides', () {
      final grown = shape(planetxtDailyTemplate).repair('# My diary\n');
      expect(grown.added, DayChapter.values);
      expect(grown.content, '''# My diary

$planetxtDailyTemplate''');
    });
  });

  group('cutting the template', () {
    test('prose before the first chapter belongs to none and falls out', () {
      final parts = shape('# Above\n\nnotes here\n\n# Todos\n').parts;
      expect(parts.map((p) => p.header), ['# Above', '# Todos']);
    });

    test('a chapter holds the chapters written under it', () {
      final parts = shape('# Logs\n\n### Yesterday\nprose\n\n# Notes\n').parts;
      expect(parts.length, 2);
      expect(parts.first.head, ['# Logs', '', '### Yesterday']);
    });

    test('the head of a chapter stops at its first line of content', () {
      final parts = shape('# Todos\n- [ ] prompt\n').parts;
      expect(parts.first.head, ['# Todos']);
    });

    test('a template with no top-level chapter is no shape at all', () {
      final check = shape('## Events\n\n## Todos\n').check();
      expect(check.parts, isEmpty);
      expect(check.findings[DayChapter.todos]!.verdict,
          ChapterVerdict.wrongLevel);
    });
  });

  group('what the template answers', () {
    // The template that started all this: the headers are there, but the
    // chapters are not, and getting the right thing out of it would take
    // rules nobody could hold in their head. So it is said plainly instead.
    const buried = '''# Some chapter

## Todos
- [ ] a todo

## Something else

# new top level
''';

    test('a header buried in another chapter is said so, by line', () {
      final finding = shape(buried).check().findings[DayChapter.todos]!;
      expect(finding.verdict, ChapterVerdict.wrongLevel);
      expect(finding.line, '## Todos');
      expect(finding.at, 3);
      expect(finding.trusted, isFalse);
    });

    test('and no chapter of that template is trusted, so none is written',
        () {
      final repair = shape(buried).repair('- [ ] a loose todo\n');
      expect(repair.added, isEmpty);
      expect(repair.skipped, DayChapter.values);
      expect(repair.content, '- [ ] a loose todo\n'); // left exactly as it was
    });

    test('a template saying nothing of a chapter says so', () {
      expect(shape('# 📅 Events\n').check().findings[DayChapter.notes]!.verdict,
          ChapterVerdict.absent);
    });

    test('two chapters answering one pattern is said, and the first is meant',
        () {
      final check = shape('# Tasks\n\n# Todos\n').check();
      final finding = check.findings[DayChapter.todos]!;
      expect(finding.verdict, ChapterVerdict.ambiguous);
      expect(finding.line, '# Tasks');
      expect(finding.trusted, isFalse);
    });

    test('a header two chapters claim is said, naming who claimed it first',
        () {
      final check = shape('# Notes\n', patterns: {
        ...h1,
        DayChapter.logs: r'^#\s+.*Notes?', // the notes pattern claims it first
      }).check();
      final finding = check.findings[DayChapter.notes]!;
      expect(finding.verdict, ChapterVerdict.shared);
      expect(finding.claimed, DayChapter.logs);
    });

    test('a pattern that is no expression is said, not swallowed', () {
      final check = shape(planetxtDailyTemplate,
              patterns: {...h1, DayChapter.events: r'^#\s+(Todo'})
          .check();
      expect(check.findings[DayChapter.events]!.verdict, ChapterVerdict.broken);
      // The rest of the shape stands on its own.
      expect(check.findings[DayChapter.todos]!.trusted, isTrue);
    });
  });

  group('growing a day', () {
    final defaultShape = shape(planetxtDailyTemplate);

    test('a day holding every chapter is not touched', () {
      const day = '# 📅 Events\n- @09:30 Standup\n\n# ✅ Todos\n\n'
          '# 📝 Logs\n\n# 🗒️ Notes\n';
      expect(defaultShape.repair(day).content, day);
    });

    test('reading stays as lenient as the pattern: a chapter at any depth '
        'counts as held', () {
      // The patterns people had before the top level was expected: they
      // reach a chapter at either depth, and what they see is what repair
      // respects - nothing is appended beside a chapter already there.
      const levelAgnostic = {
        DayChapter.events: r'^#{1,2}\s+.*Events?',
        DayChapter.todos: r'^#{1,2}\s+.*(Todos?|Tasks?)',
        DayChapter.logs: r'^#{1,2}\s+.*(Journal|Logs?)',
        DayChapter.notes: r'^#{1,2}\s+.*Notes?',
      };
      const day = '## Events\n\n## Todos\n\n## Journal\n\n## Notes\n';
      final repair = shape(planetxtDailyTemplate, patterns: levelAgnostic)
          .repair(day);
      expect(repair.added, isEmpty);
      expect(repair.content, day);
    });

    test('only what is missing is grown, and only its header', () {
      const day = '# 📅 Events\n- @09:30 Standup\n\n# 🗒️ Notes\nprose\n';
      final repair = defaultShape.repair(day);
      expect(repair.added, [DayChapter.todos, DayChapter.logs]);
      expect(repair.content, '''# 📅 Events
- @09:30 Standup

# 🗒️ Notes
prose

# ✅ Todos

# 📝 Logs
''');
    });

    test('a template that prefill-prompts a chapter keeps its prompt to '
        'itself', () {
      final repair = shape('# Todos\n- [ ] Buy milk\n').repair('# Notes\n');
      expect(repair.content, '# Notes\n\n# Todos\n');
    });

    test('grown once is grown enough: a repair never repeats', () {
      final once = defaultShape.repair('# My diary\n');
      final twice = defaultShape.repair(once.content);
      expect(twice.content, once.content);
      expect(twice.added, isEmpty);
    });

    test('a template holding prose and foreign chapters gives a day neither',
        () {
      final repair = shape('''My journal, written by two programs.

# 📅 Events

# ✅ Todos

# 🙂 Mood
- ''')
          .repair('- [ ] a todo\n');
      expect(repair.content, '''- [ ] a todo

# 📅 Events

# ✅ Todos
''');
    });

    test('a day ending inside a code block is left alone, and said so', () {
      const day = '# 📅 Events\n\n```\n- [ ] not a todo, only text\n';
      final repair = defaultShape.repair(day);
      expect(repair.changed, isFalse);
      expect(repair.content, day);
      expect(repair.refusal, contains('code block'));
    });

    test("a day's chapters keep their order, and the grown ones stand below "
        'them one blank line apart', () {
      final repair = defaultShape.repair('# Notes\n\n\n\n');
      expect(repair.content, '''# Notes

# 📅 Events

# ✅ Todos

# 📝 Logs
'''); // the day's own chapter stands first, its trailing blanks gathered
    });

    test('a day written with CRLF and no ending newline stays that way', () {
      final repair = defaultShape.repair('# My diary\r\n- a line');
      expect(repair.content.split('\r\n').length, greaterThan(2));
      expect(repair.content.replaceAll('\r\n', '¦').contains('\n'), isFalse);
      expect(repair.content.endsWith('\r\n'), isFalse);
    });

    test('an empty day is grown whole, without a leading blank line', () {
      final repair = defaultShape.repair('');
      expect(repair.content, planetxtDailyTemplate);
    });

    test('a chapter written deeper than the pattern can reach is grown '
        'beside it: the readers cannot see the one they have', () {
      // The price of asking for top-level chapters, and the reason the old
      // level-agnostic defaults keep working for those who have them.
      // Rewriting that line to `# ✅ Todos` where it stands was weighed and
      // refused: the deeper header may be a heading written on purpose, and
      // promoting it moves its items from one chapter of the day to another.
      // Which of the two the day should keep is for its author to say, so
      // repair only ever adds a header and leaves the merging to them.
      final repair = defaultShape.repair('## ✅ Todos\n- [ ] a todo\n');
      expect(repair.added, DayChapter.values);
      expect(repair.content, '''## ✅ Todos
- [ ] a todo

# 📅 Events

# ✅ Todos

# 📝 Logs

# 🗒️ Notes
''');
    });

    test('a broken pattern asks nothing of a day, and skips nothing', () {
      final repair = shape(planetxtDailyTemplate,
              patterns: {...h1, DayChapter.events: r'^#\s+(Todo'})
          .repair('# 🗒️ Notes\n');
      expect(repair.added, [DayChapter.todos, DayChapter.logs]);
      expect(repair.skipped, isEmpty); // events: nothing could be asked
    });
  });

  group('pointing the reader', () {
    test('a chapter is found wherever its pattern can see it', () {
      // Reading asks the pattern and nothing else: a pattern that reaches
      // the second level finds a chapter standing there.
      final logs = shape(planetxtDailyTemplate,
          patterns: {...h1, DayChapter.logs: r'^#{1,2}\s+.*(Journal|Logs?)'});
      expect(logs.lineOf(DayChapter.logs, '# 📅 Events\n\n## 📝 Journal\n'), 3);
      expect(shape(planetxtDailyTemplate).lineOf(DayChapter.logs,
          '# 📅 Events\n\n## 📝 Journal\n'),
          isNull); // an h1-anchored pattern cannot see it, and says so
    });

    test('a day holding none gives nothing', () {
      expect(shape(planetxtDailyTemplate).lineOf(DayChapter.todos, '# Notes\n'),
          isNull);
    });
  });
}
