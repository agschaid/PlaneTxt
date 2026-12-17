import 'package:test/test.dart';

import 'package:planetxt_core/planetxt_core.dart';

/// Every waiting line as `line:text`, so one expectation shows which lines of
/// the file answered and what each of them said. A wrong index is as much a
/// bug as a wrong line: the app edits a waiting line where it stands.
List<String> _waits(String content) =>
    Backlog.waiting(content).map((w) => '${w.line}:${w.text}').toList();

/// Every line put aside, the same way.
List<String> _aside(String content) =>
    Backlog.aside(content).map((w) => '${w.line}:${w.text}').toList();

/// Every todo the file holds, the same way.
List<String> _todos(String content) =>
    Backlog.read(content).todos.map((w) => '${w.line}:${w.text}').toList();

void main() {
  group('the rule, read from the bottom up', () {
    test('an empty file says nothing is waiting', () {
      expect(_waits(''), isEmpty);
    });

    test('spacing is no thought of its own', () {
      // A piped block arrives with blank lines around it. Counting them would
      // redden the dot twice over for one thought.
      expect(_waits('\n\n   \n\t\n \n'), isEmpty);
      expect(Backlog.waitingCount('\n\n   \n\t\n'), 0);
    });

    test('a plain line waits', () {
      expect(_waits('Call the plumber'), ['0:Call the plumber']);
    });

    test('a bullet of nobody\'s making waits', () {
      // `- item` carries no marker this app knows. It is no header and no
      // todo, so the file keeps it and says so.
      expect(_waits('- just a bullet'), ['0:- just a bullet']);
    });

    test('a line waits whatever the rest of the file is doing', () {
      final file = [
        '# Inbox',                       // structure
        '',
        'Book the train',                // waits
        '- [ ] Pay the invoice',         // dealt with
        '  27.12.2026 - wire it',
        '',
        '  0171 222 3333',               // the todo's second paragraph: its own
        '- ! a log of something',        // no todo, so it waits
      ].join('\n');
      // The blank line does not end a description: a body that runs over more
      // than one paragraph is what the day reads under a todo, and the backlog
      // reads it the same way because it asks the day what a body is.
      expect(_waits(file), [
        '2:Book the train',
        '7:- ! a log of something',
      ]);
    });
  });

  group('headers are structure', () {
    test('at every level the syntax allows', () {
      for (final level in [1, 2, 3, 4, 5, 6]) {
        final line = '${'#' * level} Chapter';
        expect(_waits(line), isEmpty, reason: line);
      }
    });

    test('indented is still a header', () {
      expect(_waits('   ## Chapter'), isEmpty);
    });

    test('a header needs the space after its hashes', () {
      // `#nospace` and seven hashes are text to the reader of a day, so they
      // are text here too - and text in a backlog waits.
      expect(_waits('#nospace'), ['0:#nospace']);
      expect(_waits('####### too deep'), ['0:####### too deep']);
    });

    test('a header behind a > opens no chapter', () {
      expect(_waits('> # Put aside title'), ['0:> # Put aside title']);
    });

    test('a header that was piped in is structure all the same', () {
      // The known hole, taken with open eyes: structure only for the chapters
      // one folder's patterns know would have a backlog organised under
      // headings of its own nag until it was taken apart by hand.
      expect(_waits('# Status\nsome idea\n'), ['1:some idea']);
    });
  });

  group('a todo is dealt with, and so is what it holds', () {
    test('undone, done, and however the bullet is spelled', () {
      expect(_waits('- [ ] Call the plumber'), isEmpty);
      expect(_waits('- [x] Call the plumber'), isEmpty);
      expect(_waits('- [X] Call the plumber'), isEmpty);
      expect(_waits('* [ ] Call the plumber'), isEmpty);
      expect(_waits('+ [ ] Call the plumber'), isEmpty);
    });

    test('a checkbox with no text is still a todo', () {
      expect(_waits('- [ ]'), isEmpty);
    });

    test('the lines under a todo travel with it', () {
      final file = [
        '- [ ] Call the plumber',
        '  the number is in the drawer',
        '',
        '  second paragraph, still its description',
      ].join('\n');
      expect(_waits(file), isEmpty);
    });

    test('a nested todo is inside its parent\'s body', () {
      expect(_waits('- [ ] outer\n  - [ ] inner'), isEmpty);
    });

    test('the next todo is no part of the body before it', () {
      final file = [
        '- [ ] Call the plumber',
        '  the number is in the drawer',
        '- [ ] Pay the invoice',
      ].join('\n');
      expect(_waits(file), isEmpty);
    });

    test('the paragraph under a todo is the day\'s, not the todo\'s', () {
      // An unindented line under a task is a line of the file, which here
      // means it waits. Only what is indented belongs to the todo.
      final file = [
        '- [ ] Call the plumber',
        '',
        'and then buy a wrench',
      ].join('\n');
      expect(_waits(file), ['2:and then buy a wrench']);
    });

    test('indented under no todo is indented under nothing', () {
      // The rule says "under a todo" and means it, or a program that happens
      // to pipe in indented text hides its own lines in a body that is not
      // there.
      expect(_waits('# Status\n  an idea'), ['1:  an idea']);
      expect(_waits('a line\n  another line'),
          ['0:a line', '1:  another line']);
    });
  });

  group('what a day marks, a backlog does not', () {
    test('a note, a log and an event all wait', () {
      // A consequence rather than an intuition: these are no todo, so nothing
      // here reads their marks. They are unmarked until they are sent to a day
      // that does.
      expect(_waits('- & a note of something'), ['0:- & a note of something']);
      expect(_waits('- ! a log of something'), ['0:- ! a log of something']);
      expect(_waits('- @09:30 Standup'), ['0:- @09:30 Standup']);
      expect(_waits('- @ Birthday of Sam'), ['0:- @ Birthday of Sam']);
    });

    test('an event\'s description waits beside it', () {
      // Not a todo's body, so nothing carries it: the line and what is written
      // under it both stand in the file waiting.
      final file = ['- @09:30 Standup', '  bring the numbers'].join('\n');
      expect(_waits(file), ['0:- @09:30 Standup', '1:  bring the numbers']);
    });

    test('a > in front of prose quotes it, which is no hiding', () {
      // Only a `>` in front of an item is the day's way of being done with a
      // line; in front of prose it is a quote, and a quote the day shows. So
      // this waits, and nothing is listed under it.
      expect(_waits('>> a thought worth keeping'),
          ['0:>> a thought worth keeping']);
      expect(_aside('>> a thought worth keeping'), isEmpty);
    });

    test('a > in front of a header waits, and opens no chapter', () {
      expect(_waits('>> # Chapter'), ['0:>> # Chapter']);
      expect(_aside('>> # Chapter'), isEmpty);
    });
  });

  group('what was put aside is dealt with, and still shown', () {
    test('a hidden todo sets the dot no more, and is listed aside', () {
      final file = '>> - [ ] Call the plumber';
      expect(_waits(file), isEmpty);
      expect(_aside(file), ['0:>> - [ ] Call the plumber']);
      expect(Backlog.waitingCount(file), 0);
    });

    test('a hidden todo keeps its body beside it', () {
      final file = [
        '>> - [ ] Call the plumber',
        '    the number is in the drawer',
        '',
        '    second paragraph',
      ].join('\n');
      // One line listed, because the list is of the things a person can take a
      // decision about; what is written under them goes wherever they go.
      expect(_aside(file), ['0:>> - [ ] Call the plumber']);
      expect(_waits(file), isEmpty);
    });

    test('hiding is a way out of the pile only if the pile agrees', () {
      final file = [
        '- [ ] Book the train',
        '>> - [ ] Call the plumber',
        '>> - [ ] Return the books',
      ].join('\n');
      expect(Backlog.waitingCount(file), 0);
      expect(Backlog.aside(file).length, 2);
    });

    test('the marks are kept, since undoing one needs them', () {
      expect(Backlog.aside('>> - [ ] t')[0].text, '>> - [ ] t');
    });
  });

  group('the count the tab\'s dot reads', () {
    test('it counts the lines, in step with the lines themselves', () {
      final file = 'one\n\n# Chapter\n- [ ] todo\n  its own line\ntwo\n';
      expect(Backlog.waitingCount(file), Backlog.waiting(file).length);
      expect(Backlog.waitingCount(file), 2);
    });

    test('a file of nothing but structure and todos is quiet', () {
      final file = [
        '# Inbox',
        '',
        '- [x] Booked the train',
        '  confirmation in the mail',
        '',
        '## Later',
        '- [ ] Renew the passport',
      ].join('\n');
      expect(Backlog.waitingCount(file), 0);
    });

    test('a piped block reddens the dot once per thought, not per blank', () {
      final piped = '\n\nfirst line\nsecond line\n\n';
      expect(Backlog.waitingCount(piped), 2);
    });

    test('a file written with CRLF counts lines, not line endings', () {
      expect(Backlog.waitingCount('one\r\ntwo\r\n'), 2);
      expect(_waits('one\r\ntwo\r\n'), ['0:one', '1:two']);
    });

    test('the whole file read at once, as the monitor hands it over', () {
      final file = [
        '# Inbox',                          // 0  structure
        '',                                 // 1
        'Book the train home',              // 2  waits
        '',                                 // 3
        '- [ ] Pay the invoice',            // 4  dealt with
        '  27.12.2026 - wire it',           // 5  its body
        '',                                 // 6
        '  0171 222 3333',                  // 7  the body's second paragraph
        '- & found a good biography',       // 8  no todo, so it waits
        '  worth reading twice',            // 9  and so does what is under it
        '@misc whatever the mail gave me',  // 10 waits
        '',                                 // 11
        '## Someday',                       // 12 structure
        '- [ ] Learn to sail',              // 13 dealt with
      ].join('\n');
      // Line 9 is the one worth pausing on: it is indented, and it is under
      // nothing that counts. A note holds no body here, because a note is no
      // todo, so the words piped beneath it wait in their own right.
      expect(_waits(file), [
        '2:Book the train home',
        '8:- & found a good biography',
        '9:  worth reading twice',
        '10:@misc whatever the mail gave me',
      ]);
      expect(Backlog.waitingCount(file), 4);
    });

    test('a file as it is really written', () {
      final file = [
        'asd1',
        '- [ ] t1',
        '',
        '# chapter',
        'asd2',
        '- [ ] t2',
        '    xxx',
        '    yyy',
        '',
        '    zzz',
        '',
        '>> - [ ] t3',
      ].join('\n');
      // t1 and t2 are todos and so are dealt with, `xxx`, `yyy` and `zzz` with
      // them: a description runs over paragraphs, so the blank line before
      // `zzz` ends nothing. `t3` is hidden, which is a decision rather than a
      // line nobody has looked at. What is left is what was written plainly,
      // and nothing else.
      expect(_waits(file), ['0:asd1', '4:asd2']);
      expect(Backlog.waitingCount(file), 2);
      expect(_aside(file), ['11:>> - [ ] t3']);
    });
  });

  group('the file\'s own todos', () {
    test('a dealt-with line is still a line someone wrote down', () {
      final file = [
        'a thought',
        '- [ ] book the train',
        '    its description',
        '>> - [ ] hidden',
        '- [x] written down and done',
        '# chapter',
      ].join('\n');
      // The rule is quiet about all three todos, and the tab has to be able
      // to say where they went: a line the tab has just marked would
      // otherwise leave the screen without a trace. The body under the first
      // belongs to it and is listed with it, not beside it; the hidden one is
      // the aside list\'s, not this one\'s; a header is structure.
      expect(_todos(file), ['1:- [ ] book the train', '4:- [x] written down and done']);
      expect(_aside(file), ['3:>> - [ ] hidden']);
      expect(_waits(file), ['0:a thought']);
    });
  });

  group('the marks a tab writes', () {
    test('a line of no particular shape becomes a todo', () {
      expect(Backlog.markTodo('Call the plumber'), '- [ ] Call the plumber');
      // Indentation is the line\'s place in the file, and a mark written at
      // the margin would move it out from under whatever it belongs to.
      expect(Backlog.markTodo('  Call the plumber'), '  - [ ] Call the plumber');
    });

    test('a bullet it already carries is kept', () {
      // `- fix the gate` is a list item already: the checkbox goes after the
      // bullet it has rather than behind a second one.
      expect(Backlog.markTodo('- fix the gate'), '- [ ] fix the gate');
      expect(Backlog.markTodo('  * fix the gate'), '  * [ ] fix the gate');
      expect(Backlog.markTodo('+32 plain text with a plus'),
          '- [ ] +32 plain text with a plus');
    });

    test('a line somebody else marked keeps their mark', () {
      // Two marks on one line mean nothing, and the mark it has belongs to
      // whoever wrote it: taking a note to a day that reads `&` is the way to
      // deal with such a line, not overwriting it here.
      expect(Backlog.markTodo('- & found a biography'), '- & found a biography');
      expect(Backlog.markTodo('- ! fixed the gate'), '- ! fixed the gate');
      expect(Backlog.markTodo('- @09:30 standup'), '- @09:30 standup');
      // A todo is already the thing being asked for.
      expect(Backlog.markTodo('- [ ] already'), '- [ ] already');
      expect(Backlog.markTodo('- [x] done'), '- [x] done');
    });

    test('hiding a line makes an item of it first', () {
      // A `>` in front of prose quotes it, and the day shows a quote, so a
      // mark that left the line waiting would say one thing and answer
      // another. Hiding is done to an item, so an item is what it becomes.
      expect(Backlog.putAside('a thought'), '>> - [ ] a thought');
      expect(Backlog.putAside('  a thought'), '  >> - [ ] a thought');
      expect(Backlog.putAside('- [ ] book the train'),
          '>> - [ ] book the train');
      expect(Backlog.putAside('- & found a biography'),
          '>> - & found a biography');
      // And what the marks did, the rule undoes: the line is dealt with, and
      // the dot falls for it.
      expect(Backlog.waitingCount(Backlog.putAside('a thought')), 0);
      expect(Backlog.aside(Backlog.putAside('a thought')).single.text,
          '>> - [ ] a thought');
    });

    test('letting a line wait again takes both marks off', () {
      // The hiding and the checkbox are undone together, because the promise
      // is the rule's answer - that this line waits - and a todo behind an
      // opened `>` would still not wait.
      expect(Backlog.letWait('>> - [ ] a thought'), '- a thought');
      expect(Backlog.letWait('- [x] a thought'), '- a thought');
      // Marks of somebody\'s own, of any depth, mean the same thing.
      expect(Backlog.letWait('> > - [ ] a thought'), '- a thought');
      // The bullet it was written with is kept: it is not a mark of being
      // settled, and a plain bullet waits.
      expect(Backlog.letWait('  - [ ] a thought'), '  - a thought');
      // A mark that was not there is not invented, and a quote is a quote.
      expect(Backlog.letWait('- a thought'), '- a thought');
      expect(Backlog.letWait('> a quoted thought'), '> a quoted thought');
      expect(Backlog.letWait('- & found a biography'), '- & found a biography');
    });

    test('what the marks do, the marks undo', () {
      // The round trip a tab\'s menu is: hidden out of the pile and back into
      // it, with the line\'s own words and shape the whole way.
      final hidden = Backlog.putAside('a thought');
      expect(_waits(hidden), isEmpty);
      expect(_waits(Backlog.letWait(hidden)), ['0:- a thought']);
      // The same answer for a line hidden by hand, behind a `>` and a
      // checkbox nobody here wrote: the marks meant the same thing, so they
      // come off the same way, and the line is again what its writer wrote.
      expect(_waits(Backlog.letWait('>> - [ ] written by hand')),
          ['0:- written by hand']);
    });
  });
}
