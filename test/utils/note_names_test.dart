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
}
