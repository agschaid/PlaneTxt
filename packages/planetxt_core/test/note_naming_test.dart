import 'package:planetxt_core/planetxt_core.dart';
import 'package:test/test.dart';

void main() {
  group('what a folder that says nothing asks for', () {
    // The default is not a taste: it is the crossing the app has done since
    // there were notes, so a folder gains nothing the day this setting is
    // added to a reader.
    test('a file\'s `_` and `-` read as spaces, and spaces write as `_`', () {
      const naming = NoteNaming();
      expect(naming.nameOf('winter_plans'), 'winter plans');
      expect(naming.nameOf('project-plan'), 'project plan');
      expect(naming.fileBaseOf('winter plans'), 'winter_plans');
    });

    test('the folder config saying nothing means exactly that', () {
      expect(FolderConfig.empty.spaceInNameSubstitution, isNull);
      expect(FolderDefaults.spaceInNameSubstitution.nameOf('a-b_c'), 'a b c');
      expect(FolderDefaults.spaceInNameSubstitution.fileBaseOf('a b'), 'a_b');
    });
  });

  group('what a folder can ask instead', () {
    test('a name written with a space, and read as it stands', () {
      final naming = NoteNaming.fromConfig({'writing': ' '})!;
      expect(naming.fileBaseOf('winter plans'), 'winter plans');
      expect(naming.nameOf('winter plans'), 'winter plans');
    });

    test('nothing crossed at all', () {
      expect(NoteNaming.asWritten.nameOf('winter_plans'), 'winter_plans');
      expect(NoteNaming.asWritten.fileBaseOf('winter plans'), 'winter plans');
    });

    test('`reading` is a list: more than one thing may stand for a space', () {
      final naming = NoteNaming.fromConfig({
        'reading': ['_', '-', '~']
      })!;
      expect(naming.nameOf('a-b_c~d'), 'a b c d');
      // Said nothing about the way out, which is therefore the way out of
      // nothing: the two halves answer separately.
      expect(naming.fileBaseOf('a b'), 'a b');
    });

    test('a sequence, not only a character, may stand for a space', () {
      final naming = NoteNaming.fromConfig({
        'reading': ['__'],
        'writing': '__'
      })!;
      expect(naming.nameOf('winter__plans'), 'winter plans');
      expect(naming.fileBaseOf('winter plans'), 'winter__plans');
    });

    test('spaces come back as one where nothing is written', () {
      // `sanitizeNoteName` has always folded a run of spaces to one `_`; the
      // same folding is what keeps `a   b` from naming a file no one typed.
      final naming = NoteNaming.fromConfig({'writing': null})!;
      expect(naming.fileBaseOf('winter   plans'), 'winter plans');
    });

    test('a run of the read characters is a run of spaces, not a hidden stem',
        () {
      // `notes__2` and `notes_2` are two files; names that read back as one
      // word could not be typed back into the file they came from.
      final naming = NoteNaming.fromConfig({
        'reading': ['_']
      })!;
      expect(naming.nameOf('notes__2'), 'notes  2');
      expect(naming.nameOf('notes_2'), 'notes 2');
    });
  });

  group('a half that is not said, and a half that cannot be read', () {
    test('the object standing with neither half crosses nothing', () {
      // Writing the object is the folder speaking; a half left out is a half
      // with nothing to ask, not a half handed back to the app's habit.
      final naming = NoteNaming.fromConfig({})!;
      expect(naming.nameOf('winter_plans'), 'winter_plans');
      expect(naming.fileBaseOf('winter plans'), 'winter plans');
    });

    test('an empty or null `writing` leaves the space standing', () {
      expect(NoteNaming.fromConfig({'writing': ''})!.fileBaseOf('a b'), 'a b');
      expect(
          NoteNaming.fromConfig({'writing': null})!.fileBaseOf('a b'), 'a b');
    });

    test('an empty entry in `reading` is skipped, not taken as nothing-at-all',
        () {
      // Crossing the empty string would put a space between every letter.
      final naming = NoteNaming.fromConfig({
        'reading': ['', '_']
      })!;
      expect(naming.nameOf('winter_plans'), 'winter plans');
    });

    test('a half of the wrong kind says nothing, as an unknown key does', () {
      final naming = NoteNaming.fromConfig({
        'reading': '_',
        'writing': 7
      })!;
      expect(naming.nameOf('winter_plans'), 'winter_plans');
      expect(naming.fileBaseOf('winter plans'), 'winter plans');
    });

    test('the whole setting being no object means the default again', () {
      expect(NoteNaming.fromConfig('_'), isNull);
      expect(NoteNaming.fromConfig('["_"]'), isNull);
      expect(NoteNaming.fromConfig(null), isNull);
    });
  });

  group('what the folder is asked, as it is said', () {
    test('the file\'s words are read as asked', () {
      final config = FolderConfig.tryParse('''
          {"notes": {"spaceInNameSubstitution":
              {"reading": ["_"], "writing": "__"}}}''')!;
      final naming = config.spaceInNameSubstitution!;
      expect(naming.nameOf('winter_plans'), 'winter plans');
      expect(naming.fileBaseOf('winter plans'), 'winter__plans');
    });

    test('a folder asking for none of it is read as asking for none', () {
      final config = FolderConfig.tryParse('''
          {"notes": {"spaceInNameSubstitution": {}}}''')!;
      final naming = config.spaceInNameSubstitution!;
      expect(naming.nameOf('a-b'), 'a-b');
      expect(naming.fileBaseOf('a b'), 'a b');
    });

    test('saying it anew keeps the rest of the file', () {
      final config = FolderConfig.tryParse('''
          {"version": 1, "notes": {"includeReadOnly": ["*.txt"]}}''')!;
      final said = config.copyWith(
          spaceInNameSubstitution:
              const NoteNaming(readsAsSpace: [], writesSpace: null));
      expect(said.json['notes'], {
        'includeReadOnly': ['*.txt'],
        'spaceInNameSubstitution': {
          'reading': <String>[],
          'writing': null
        }
      });
      expect(said.spaceInNameSubstitution?.nameOf('a-b'), 'a-b');
    });

    test('unsaying it leaves the default to speak again', () {
      final config = FolderConfig.tryParse('''
          {"notes": {"includeReadOnly": ["*.txt"],
                     "spaceInNameSubstitution": {"writing": " "}}}''')!;
      final unsaid = config.copyWith(spaceInNameSubstitution: null);
      expect(unsaid.json['notes'], {'includeReadOnly': ['*.txt']});
      expect(unsaid.spaceInNameSubstitution, isNull);
    });
  });

  group('a note\'s name, as its folder asks', () {
    NoteFile note(String relativePath, NoteNaming naming,
            {bool plain = false}) =>
        NoteFile(
          path: 'notes/$relativePath',
          relativePath: relativePath,
          content: 'x',
          lastModified: DateTime(2026, 10, 10),
          plain: plain,
          naming: naming,
        );

    test('a file named with spaces is named as it stands when nothing crosses',
        () {
      final n = note('winter plans.md', NoteNaming.asWritten);
      expect(n.fileName, 'winter plans');
      expect(n.displayName, 'winter plans');
    });

    test('a plain file keeps its own name whatever the folder asks', () {
      // The name is the one the mindmap app wrote; the crossing is a rule about
      // *notes*, and rewriting this file's name would lose the file itself.
      final n = note('quarter-plan.txt', const NoteNaming(), plain: true);
      expect(n.displayName, 'quarter-plan.txt');
    });

    test('a renamed note carries the folder\'s words to its new name', () {
      final n = note('winter plans.md', NoteNaming.asWritten);
      expect(n.copyWith(relativePath: 'spring plans.md').displayName,
          'spring plans');
    });
  });
}
