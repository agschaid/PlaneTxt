import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/utils/search.dart';
import 'package:planetxt_core/planetxt_core.dart';

void main() {
  DailyFile day(String date, String content) =>
      DailyFile(path: 'dailies/$date.md', date: date, content: content);
  NoteFile note(String relPath, String content) => NoteFile(
        path: 'notes/$relPath',
        relativePath: relPath,
        content: content,
        lastModified: DateTime(2026),
      );

  test('ignores case and accents', () {
    final hits = searchAll('REUNION',
        dailies: [day('20261010', '- @09:00 Réunion équipe')], notes: []);
    expect(hits.single.date, '20261010');
    expect(hits.single.lines, ['- @09:00 Réunion équipe']);
  });

  test('lists days newest first, then notes by name, then by text', () {
    final hits = searchAll('plan', dailies: [
      day('20261001', 'plan A'),
      day('20261005', 'plan B'),
    ], notes: [
      note('Ideas.md', 'a plan'),
      note('Plan.md', 'nothing here'),
    ]);
    expect(hits.map((h) => h.date ?? h.note!.relativePath),
        ['20261005', '20261001', 'Plan.md', 'Ideas.md']);
  });

  group('a note named one way and filed another', () {
    // The two words a note has - the one the list shows and the one the folder
    // holds - are both asked, whichever way the folder crosses them: a person
    // typing either is looking for this note.
    NoteFile named(String relPath, NoteNaming naming) => NoteFile(
          path: 'notes/$relPath',
          relativePath: relPath,
          content: 'nothing here',
          lastModified: DateTime(2026),
          naming: naming,
        );

    test('the name typed as the file stands is an answer', () {
      // A folder read as written holds `winter_plans.md` and shows the same
      // word; the file's stem is what a shell showed the person.
      final asWritten = named('winter_plans.md', NoteNaming.asWritten);
      expect(
          searchAll('winter_plans', dailies: [], notes: [asWritten]).single.note
              ?.relativePath,
          'winter_plans.md');
      // And a word that is neither the name nor the stem is no hit at all.
      expect(searchAll('summer', dailies: [], notes: [asWritten]), isEmpty);
    });

    test('the name as the folder crosses it is an answer too', () {
      // Today's crossing: the file is `winter_plans.md`, the row says *winter
      // plans*, and both words find it.
      final crossed = named('winter_plans.md', const NoteNaming());
      for (final word in ['winter plans', 'winter_plans']) {
        expect(
            searchAll(word, dailies: [], notes: [crossed]).single.note
                ?.relativePath,
            'winter_plans.md',
            reason: word);
      }
    });

    test('a note matched by its file stem is a hit by name, not by text', () {
      // By-name hits are listed before by-text ones; a folder read as written
      // would otherwise lose its notes to the bottom of the list.
      final asWritten = named('winter_plans.md', NoteNaming.asWritten);
      final byText = NoteFile(
        path: 'notes/Ideas.md',
        relativePath: 'Ideas.md',
        content: 'plans elsewhere',
        lastModified: DateTime(2026),
        naming: NoteNaming.asWritten,
      );
      final hits = searchAll('plans', dailies: [], notes: [byText, asWritten]);
      expect(hits.map((h) => h.note!.relativePath),
          ['winter_plans.md', 'Ideas.md']);
    });
  });

  test('keeps a few matching lines per hit', () {
    final content = List.generate(10, (i) => 'call $i').join('\n');
    final hits = searchAll('call', dailies: [day('20261010', content)], notes: []);
    expect(hits.single.lines, ['call 0', 'call 1', 'call 2']);
  });

  test('finds a line of the backlog and says which line it stands on', () {
    final hits = searchAll('plumber',
        dailies: [], notes: [], backlog: 'a thought\n- [ ] call the plumber\n');
    final hit = hits.single;
    // The previews are trimmed; the place is the file's own line, indent and
    // marks included, because it is where the editor will be brought.
    expect(hit.lines, ['- [ ] call the plumber']);
    expect(hit.backlog?.line, 1);
    expect(hit.backlog?.text, '- [ ] call the plumber');
  });

  test('searches the pile as the file it is, not as the tab lists it', () {
    // A header and a line another program marked are neither idea nor todo, and
    // a word sitting in one is no less of an answer for it.
    final hits = searchAll('wedding',
        dailies: [],
        notes: [],
        backlog: '# Wedding\n- & ideas from the wedding\n');
    expect(hits.single.lines, ['# Wedding', '- & ideas from the wedding']);
  });

  test('puts the pile after the days and before the notes', () {
    final hits = searchAll('plan',
        dailies: [day('20261001', 'plan A')],
        notes: [note('Ideas.md', 'a plan'), note('Plan.md', 'nothing here')],
        backlog: 'the plan with no day');
    expect(
        hits.map((h) =>
            h.date ?? (h.backlog != null ? 'backlog' : h.note!.relativePath)),
        ['20261001', 'backlog', 'Plan.md', 'Ideas.md']);
  });

  test('a pile with nothing in it answers nothing', () {
    expect(
        searchAll('plan', dailies: [], notes: [], backlog: '').map((h) => h.lines),
        isEmpty);
  });

  test('an empty query finds nothing', () {
    expect(searchAll('  ', dailies: [day('20261010', 'x')], notes: []),
        isEmpty);
  });
}
