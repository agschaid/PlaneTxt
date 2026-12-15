import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

TextInclude parse(String patterns) => TextInclude.parse(patterns);

void main() {
  group('TextInclude.parse', () {
    test('says nothing about a file no pattern speaks of', () {
      final include = parse('');
      expect(include.includes('a.txt'), isFalse);
      expect(TextInclude.none.includes('a.md'), isFalse);
    });

    test('a comment and an empty line say nothing', () {
      final include = parse('# only comments here\n\n   \n');
      expect(include.includes('anything.txt'), isFalse);
    });
  });

  group('TextInclude.includes', () {
    test('an extension reaches into every folder', () {
      final include = parse('*.txt');
      expect(include.includes('old note.txt'), isTrue);
      expect(include.includes('deeper/still/older.txt'), isTrue);
      expect(include.includes('a.md'), isFalse);
      // `*` never crosses a folder boundary: the extension alone must not
      // pretend to. A name merely ending in the letters is no match either.
      expect(include.includes('txt'), isFalse);
      expect(include.includes('notes.txtx'), isFalse);
    });

    test('a name matches in any folder, a path in none but its own', () {
      final loose = parse('map.txt');
      expect(loose.includes('map.txt'), isTrue);
      expect(loose.includes('mindmaps/map.txt'), isTrue);

      final anchored = parse('/map.txt');
      expect(anchored.includes('map.txt'), isTrue);
      expect(anchored.includes('mindmaps/map.txt'), isFalse);

      // A pattern with a folder in it is a path, anchored as if it began
      // with a slash - the gitignore rule.
      final pathed = parse('mindmaps/map.txt');
      expect(pathed.includes('mindmaps/map.txt'), isTrue);
      expect(pathed.includes('deeper/mindmaps/map.txt'), isFalse);
    });

    test('a trailing slash takes in a whole folder, name or nothing', () {
      final include = parse('mindmaps/');
      expect(include.includes('mindmaps/plans'), isTrue);
      expect(include.includes('mindmaps/deep/deeper/plan'), isTrue);
      // A folder rule talks about folders: the same name as a file, or as
      // part of one, is not it.
      expect(include.includes('mindmaps'), isFalse);
      expect(include.includes('mindmaps.txt'), isFalse);
      expect(include.includes('old-mindmaps/plan'), isFalse);
      // A folder named anywhere, since the pattern holds no slash.
      expect(include.includes('archive/mindmaps/plan'), isTrue);
    });

    test('a folder pattern holds whatever stands under it', () {
      // The example from the notes folder itself: every file the mindmap
      // app writes, however deep, and every old .txt beside them.
      final include = parse('mindmaps/\n*.txt');
      expect(include.includes('mindmaps/2019 meeting'), isTrue);
      expect(include.includes('mindmaps/sub/plan.gv'), isTrue);
      expect(include.includes('notes/1998.txt'), isTrue);
      expect(include.includes('notes/plan.pdf'), isFalse);
    });

    test('a question mark stands for one letter, never a folder step', () {
      final include = parse('map?.txt');
      expect(include.includes('map1.txt'), isTrue);
      expect(include.includes('map.txt'), isFalse);
      expect(include.includes('map1/other.txt'), isFalse);
    });

    test('stars cross folders only when doubled', () {
      final crossing = parse('exports/**');
      expect(crossing.includes('exports/a/b.txt'), isTrue);

      final local = parse('exports/*');
      expect(local.includes('exports/a.txt'), isTrue);
      expect(local.includes('exports/deep/a.txt'), isFalse);

      // `a/**/b` also stands for `a/b`: the doubled star may eat nothing.
      final middle = parse('mindmaps/**/plan.txt');
      expect(middle.includes('mindmaps/plan.txt'), isTrue);
      expect(middle.includes('mindmaps/2019/plan.txt'), isTrue);
    });

    test('the last pattern that speaks of a file answers', () {
      final include = parse('mindmaps/\n!mindmaps/exports/');
      expect(include.includes('mindmaps/plan'), isTrue);
      expect(include.includes('mindmaps/exports/plan.pdf'), isFalse);
      // A later pattern may take the same file back.
      final back = parse('mindmaps/\n!mindmaps/exports/\nmindmaps/exports/**');
      expect(back.includes('mindmaps/exports/plan.pdf'), isTrue);
    });

    test('a bang alone rescues nothing', () {
      final include = parse('*.txt\n!\n!');
      expect(include.includes('a.txt'), isTrue);
    });

    test('a backslash keeps a star a star', () {
      final include = parse(r'odd\*name.txt');
      expect(include.includes('odd*name.txt'), isTrue);
      expect(include.includes('oddXname.txt'), isFalse);
    });

    test('dots are dots, and dots in folders stay the app’s business', () {
      final include = parse('a.txt');
      // A dot in a pattern is the dot in a name, not any letter - gitignore,
      // not regex.
      expect(include.includes('a.txt'), isTrue);
      expect(include.includes('axtxt'), isFalse);
      // ...but a hidden path is no file of the app's, pattern or none:
      // whatever the patterns say, a dot-segment is out.
      expect(include.includes('.hidden/a.txt'), isFalse);
      expect(include.includes('.textinclude'), isFalse);
    });
  });

  group('TextInclude with the notes folder rules', () {
    test('the shipped example behaves as advertised', () {
      final include = parse('mindmaps/\n*.txt');
      expect(include.includes('mindmaps/team sync'), isTrue);
      expect(include.includes('old/todo.txt'), isTrue);
      expect(include.includes('plans.pdf'), isFalse);
      // Markdown belongs to the app through its own door, never this one.
      expect(include.includes('a.md'), isFalse);
    });
  });
}
