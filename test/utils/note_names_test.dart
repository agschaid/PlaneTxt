import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/utils/note_names.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  group('sanitizeNoteName', () {
    // The naming here is the one a silent folder asks for, which is the whole
    // point: adding the setting may not rename a single file of a folder that
    // never mentions it.
    test('keeps accented letters', () {
      expect(sanitizeNoteName('Réunion équipe', const NoteNaming()),
          'Réunion_équipe');
      expect(sanitizeNoteName('Ça marche, ou pas ?', const NoteNaming()),
          'Ça_marche_ou_pas');
    });

    test('drops path separators and symbols', () {
      expect(sanitizeNoteName(' a/b\\c ', const NoteNaming()), 'a_b_c');
      expect(sanitizeNoteName('...', const NoteNaming()), '');
      expect(sanitizeNoteName('to-do_list 2', const NoteNaming()),
          'to-do_list_2');
    });

    test('a folder that keeps its spaces gets a name with them', () {
      // What the person typed is what the file is called, which is the reason
      // the crossing is asked for rather than done.
      final asWritten = NoteNaming.asWritten;
      expect(sanitizeNoteName('winter plans', asWritten), 'winter plans');
      // Two spaces typed are still one word: the folding of a run has nothing
      // to do with what the space is written as.
      expect(sanitizeNoteName('winter   plans', asWritten), 'winter plans');
      // A separator still becomes a space rather than crossing to anything:
      // it is the one thing no name may carry.
      expect(sanitizeNoteName('a/b\\c', asWritten), 'a b c');
    });

    test('a name is written with the one sequence the folder asks for', () {
      final naming = NoteNaming.fromConfig({'writing': '__'})!;
      expect(sanitizeNoteName('winter plans', naming), 'winter__plans');
    });

    test('no crossing can empty a name the cleaning left', () {
      // The rename field asks whether a name survives before the folder's words
      // are read; that question has to be answerable without reading them.
      for (final naming in [
        const NoteNaming(),
        NoteNaming.asWritten,
        NoteNaming.fromConfig({'writing': '__'})!,
      ]) {
        expect(sanitizeNoteName('  ', naming), '');
        expect(sanitizeNoteName('?!', naming), '');
        expect(sanitizeNoteName(' a ', naming), isNotEmpty);
      }
    });
  });

  group('sanitizeFileName', () {
    test('keeps the name as it was typed, extension included', () {
      expect(sanitizeFileName('old notes.txt'), 'old notes.txt');
      expect(sanitizeFileName('  quarter plan  '), 'quarter plan');
      // What another program wrote is what that program looks for: no
      // underscores, no dropped comma, nothing prettified.
      expect(sanitizeFileName('Réunion, 1998.txt'), 'Réunion, 1998.txt');
    });

    test('takes out what no file may carry, or what would hide it', () {
      // A separator would move the file to another folder, which a rename
      // asked for by name is not.
      expect(sanitizeFileName('a/b\\c.txt'), 'abc.txt');
      expect(sanitizeFileName('a*b?c"d<e>f|g.txt'), 'abcdefg.txt');
      // A leading dot hides a file from the notes list; dots and spaces at the
      // end are what Windows and several sync tools drop on their own.
      expect(sanitizeFileName('.hidden.txt'), 'hidden.txt');
      expect(sanitizeFileName('name. '), 'name');
      expect(sanitizeFileName('...'), '');
    });
  });

  group('sanitizeNoteFolder', () {
    test('cleans every segment and drops the empty ones', () {
      expect(sanitizeNoteFolder('Travail/Réunions', const NoteNaming()),
          'Travail/Réunions');
      expect(sanitizeNoteFolder('/a//../b\\c/', const NoteNaming()), 'a/b/c');
    });

    test('a folder being created is spelled by the words it spells its notes '
        'with', () {
      // The leaf node of the change is what the folder's words are asked about,
      // and a folder typed out is a folder being created - so it is crossed like
      // the notes beside it, which is what a folder of `Winter Plans.md` wants
      // when it says its spaces are spaces.
      expect(sanitizeNoteFolder('My Projects/2026 plans', const NoteNaming()),
          'My_Projects/2026_plans');
      expect(sanitizeNoteFolder('My Projects/2026 plans', NoteNaming.asWritten),
          'My Projects/2026 plans');
    });
  });
  group('what a typed prompt path names', () {
    // One field for finding a note and naming one, so the typed line is read as
    // a path: the `/`s are folders, the last of them is the note, and what comes
    // out is where the note would stand. The gate is the add dialog's own, so
    // the two file the same words the same way.
    test('the slashes are folders and the last of them is the note', () {
      final path = promptPath('ideas/2026/winter', const NoteNaming())!;
      expect(path.folder, 'ideas/2026');
      expect(path.name, 'winter');
      expect(path.namesFolder, isTrue);
      expect(path.relativePath, 'ideas/2026/winter.md');
      // A Windows-shaped path is the same path.
      expect(
          promptPath('ideas\\2026\\winter', const NoteNaming())!.relativePath,
          'ideas/2026/winter.md');
    });

    test('a name alone stands at the top of the pile', () {
      final path = promptPath('winter plans', const NoteNaming())!;
      expect(path.namesFolder, isFalse);
      expect(path.relativePath, 'winter_plans.md');
    });

    test('what is named is spelled by the folder the note goes to', () {
      final asWritten = NoteNaming.asWritten;
      final path = promptPath('My Projects/winter plans', asWritten)!;
      // Both leaf and folder are being named by this one line, so both are
      // crossed; the folder is a leaf somewhere else's change and nobody's here.
      expect(path.relativePath, 'My Projects/winter plans.md');
      expect(promptPath('My Projects/winter plans', const NoteNaming())!
          .relativePath, 'My_Projects/winter_plans.md');
    });

    test('a `.md` typed at the end is the extension, not a letter of the name',
        () {
      // `sanitizeNoteName` drops dots, so without this the note typed `todo.md`
      // is written *todomd* - and a prompt is exactly where a person types it.
      expect(promptPath('todo.md', const NoteNaming())!.name, 'todo');
      expect(promptPath('TODO.MD', const NoteNaming())!.name, 'TODO');
      // Only the one at the end, and only this one: the middle of a name and an
      // extension of somebody else's are handled below.
      expect(promptPath('a.md.notes', const NoteNaming()), isNull);
      expect(withoutMarkdownExtension('a.md.notes.md'), 'a.md.notes');
      expect(withoutMarkdownExtension('md'), 'md');
    });

    test("a leaf carrying another program's extension names no note to write",
        () {
      // The app writes Markdown notes: *map.txt* made into one would be
      // `maptxt.md`, a file whose name promises the other. The prompt says
      // nothing, which leaves the file to be opened as it always was.
      expect(promptPath('map.txt', const NoteNaming()), isNull);
      expect(promptPath('ideas/map.txt', const NoteNaming()), isNull);
      expect(promptPath('v1.2', const NoteNaming()), isNull);
    });

    test('a line that names nothing asks for nothing', () {
      for (final naming in [const NoteNaming(), NoteNaming.asWritten]) {
        expect(promptPath('', naming), isNull);
        expect(promptPath('   ', naming), isNull);
        expect(promptPath('?!', naming), isNull);
        // A folder with no leaf after it is a folder, not a note.
        expect(promptPath('ideas/', naming), isNull);
      }
    });

    test('a path stays inside the notes folder', () {
      // `..` is what the folder's own cleaning drops, here as everywhere.
      expect(promptPath('../secret', const NoteNaming())!.relativePath,
          'secret.md');
    });
  });
}
