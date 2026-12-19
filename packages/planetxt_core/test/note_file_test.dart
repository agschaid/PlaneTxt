import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

NoteFile note(String relativePath, {bool plain = false}) => NoteFile(
      path: 'notes/$relativePath',
      relativePath: relativePath,
      content: 'x',
      lastModified: DateTime(2026, 10, 10),
      plain: plain,
    );

void main() {
  group('NoteFile naming', () {
    test('a markdown note is named by its stem, prettified', () {
      final n = note('team/project-plan.md');
      expect(n.fileName, 'project-plan');
      expect(n.displayName, 'project plan');
      expect(n.folderPath, 'team');
    });

    test('a plain note is named exactly as its folder names it', () {
      // The name is the one the mindmap app wrote; dashes, underscores,
      // dots and a missing extension are all the file's own, not for us
      // to prettify.
      final txt = note('old/1998 notes.txt', plain: true);
      expect(txt.fileName, '1998 notes.txt');
      expect(txt.displayName, '1998 notes.txt');

      final mindmap = note('mindmaps/quarter-plan', plain: true);
      expect(mindmap.displayName, 'quarter-plan');
      expect(mindmap.folderPath, 'mindmaps');
    });

    test('only the `.md` at the end is the extension', () {
      // A note may well be named for a file: the stem is everything up to the
      // one extension the folder named the file by, not what is left after
      // every piece of `.md` anywhere in the name is taken out.
      final n = note('2024.md.notes.md');
      expect(n.fileName, '2024.md.notes');
      expect(n.displayName, '2024.md.notes');
    });

    test('copyWith keeps the plain flag unless told otherwise', () {
      final n = note('a.txt', plain: true);
      expect(n.copyWith(content: 'y').plain, isTrue);
      expect(n.copyWith(plain: false).plain, isFalse);
    });
  });
}
