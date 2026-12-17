import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/utils/note_names.dart';

void main() {
  group('sanitizeNoteName', () {
    test('keeps accented letters', () {
      expect(sanitizeNoteName('Réunion équipe'), 'Réunion_équipe');
      expect(sanitizeNoteName('Ça marche, ou pas ?'), 'Ça_marche_ou_pas');
    });

    test('drops path separators and symbols', () {
      expect(sanitizeNoteName(' a/b\\c '), 'a_b_c');
      expect(sanitizeNoteName('...'), '');
      expect(sanitizeNoteName('to-do_list 2'), 'to-do_list_2');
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
      expect(sanitizeNoteFolder('Travail/Réunions'), 'Travail/Réunions');
      expect(sanitizeNoteFolder('/a//../b\\c/'), 'a/b/c');
    });
  });
}
