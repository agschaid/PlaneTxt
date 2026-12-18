import 'package:test/test.dart';

import 'package:planetxt_core/planetxt_core.dart';

/// Every idea as `line:text`, so one expectation shows which lines of the file
/// answered and what each of them said. A wrong index is as much a bug as a
/// wrong line: the app edits an idea where it stands.
List<String> _ideas(String content) =>
    Backlog.ideas(content).map((w) => '${w.line}:${w.text}').toList();

/// Every todo the file holds, the same way.
List<String> _todos(String content) =>
    Backlog.read(content).todos.map((w) => '${w.line}:${w.text}').toList();

void main() {
  group('the rule, read from the bottom up', () {
    test('an empty file holds no idea', () {
      expect(_ideas(''), isEmpty);
    });

    test('spacing is no thought of its own', () {
      // A piped block arrives with blank lines around it. Counting them would
      // redden the dot twice over for one thought.
      expect(_ideas('\n\n   \n\t\n \n'), isEmpty);
      expect(Backlog.ideaCount('\n\n   \n\t\n'), 0);
    });

    test('a plain line is an idea', () {
      expect(_ideas('Call the plumber'), ['0:Call the plumber']);
    });

    test('a bullet of nobody\'s making is an idea', () {
      // `- item` carries no marker this app knows. It is no header and no
      // todo, so the file keeps it and says so.
      expect(_ideas('- just a bullet'), ['0:- just a bullet']);
    });

    test('a line is an idea whatever the rest of the file is doing', () {
      final file = [
        '# Inbox', // structure
        '',
        'Book the train', // an idea
        '- [ ] Pay the invoice', // a todo
        '  27.12.2026 - wire it',
        '',
        '  0171 222 3333', // the todo's second paragraph: its own
        '- ! a log of something', // no todo, so an idea
      ].join('\n');
      // The blank line does not end a description: a body that runs over more
      // than one paragraph is what the day reads under a todo, and the backlog
      // reads it the same way because it asks the day what a body is.
      expect(_ideas(file), [
        '2:Book the train',
        '7:- ! a log of something',
      ]);
    });
  });

  group('headers are structure', () {
    test('at every level the syntax allows', () {
      for (final level in [1, 2, 3, 4, 5, 6]) {
        final line = '${'#' * level} Chapter';
        expect(_ideas(line), isEmpty, reason: line);
      }
    });

    test('indented is still a header', () {
      expect(_ideas('   ## Chapter'), isEmpty);
    });

    test('a header needs the space after its hashes', () {
      // `#nospace` and seven hashes are text to the reader of a day, so they
      // are text here too - and text in a backlog is an idea.
      expect(_ideas('#nospace'), ['0:#nospace']);
      expect(_ideas('####### too deep'), ['0:####### too deep']);
    });

    test('a header that was piped in is structure all the same', () {
      // The known hole, taken with open eyes: structure only for the chapters
      // one folder's patterns know would have a backlog organised under
      // headings of its own nag until it was taken apart by hand.
      expect(_ideas('# Status\nsome idea\n'), ['1:some idea']);
    });
  });

  group('a todo is actionable, and so is what it holds', () {
    test('undone, done, and however the bullet is spelled', () {
      expect(_ideas('- [ ] Call the plumber'), isEmpty);
      expect(_ideas('- [x] Call the plumber'), isEmpty);
      expect(_ideas('- [X] Call the plumber'), isEmpty);
      expect(_ideas('* [ ] Call the plumber'), isEmpty);
      expect(_ideas('+ [ ] Call the plumber'), isEmpty);
    });

    test('a checkbox with no text is still a todo', () {
      expect(_ideas('- [ ]'), isEmpty);
    });

    test('the lines under a todo travel with it', () {
      final file = [
        '- [ ] Call the plumber',
        '  the number is in the drawer',
        '',
        '  second paragraph, still its description',
      ].join('\n');
      expect(_ideas(file), isEmpty);
    });

    test('a nested todo is inside its parent\'s body', () {
      expect(_ideas('- [ ] outer\n  - [ ] inner'), isEmpty);
    });

    test('the next todo is no part of the body before it', () {
      final file = [
        '- [ ] Call the plumber',
        '  the number is in the drawer',
        '- [ ] Pay the invoice',
      ].join('\n');
      expect(_ideas(file), isEmpty);
    });

    test('the paragraph under a todo is the file\'s, not the todo\'s', () {
      // An unindented line under a task is a line of the file, which here
      // means it is an idea of its own. Only what is indented belongs to the
      // todo.
      final file = [
        '- [ ] Call the plumber',
        '',
        'and then buy a wrench',
      ].join('\n');
      expect(_ideas(file), ['2:and then buy a wrench']);
    });

    test('indented under no todo is indented under nothing', () {
      // The rule says "under a todo" and means it, or a program that happens
      // to pipe in indented text hides its own lines in a body that is not
      // there.
      expect(_ideas('# Status\n  an idea'), ['1:  an idea']);
      expect(
          _ideas('a line\n  another line'), ['0:a line', '1:  another line']);
    });
  });

  group('what a day marks, a backlog does not', () {
    test('a note, a log and an event are all ideas', () {
      // A consequence rather than an intuition: these are no todo, so nothing
      // here reads their marks. They stay ideas until they are sent to a day
      // that does.
      expect(_ideas('- & a note of something'), ['0:- & a note of something']);
      expect(_ideas('- ! a log of something'), ['0:- ! a log of something']);
      expect(_ideas('- @09:30 Standup'), ['0:- @09:30 Standup']);
      expect(_ideas('- @ Birthday of Sam'), ['0:- @ Birthday of Sam']);
    });

    test('an event\'s description is an idea beside it', () {
      // Not a todo's body, so nothing carries it: the line and what is written
      // under it both stand in the file on their own.
      final file = ['- @09:30 Standup', '  bring the numbers'].join('\n');
      expect(_ideas(file), ['0:- @09:30 Standup', '1:  bring the numbers']);
    });
  });

  group('nothing hides here', () {
    test('a > over a todo leaves it an idea', () {
      // In a day this line would be out of sight, and the day has a screen to
      // be out of. This file is the place things go to wait, so a hiding over
      // it says nothing: the line is still nobody's decision, and the tab has
      // to show it and the dot has to count it.
      final file = '>> - [ ] Call the plumber';
      expect(_ideas(file), ['0:>> - [ ] Call the plumber']);
      expect(_todos(file), isEmpty);
      expect(Backlog.ideaCount(file), 1);
    });

    test('what is written under it is an idea too, each line on its own', () {
      // The line is no todo, so it holds no body: a hiding hides nothing, and
      // it does not gather what stands under it either. Loud rather than lost.
      final file = [
        '>> - [ ] Call the plumber',
        '    the number is in the drawer',
      ].join('\n');
      expect(_ideas(file), [
        '0:>> - [ ] Call the plumber',
        '1:    the number is in the drawer',
      ]);
    });

    test('a > over prose, or over a header, is text', () {
      expect(_ideas('>> a thought worth keeping'),
          ['0:>> a thought worth keeping']);
      expect(_ideas('>> # Chapter'), ['0:>> # Chapter']);
      expect(_ideas('> # Put aside title'), ['0:> # Put aside title']);
    });
  });

  group('the count the tab\'s dot reads', () {
    test('it counts the ideas, in step with the ideas themselves', () {
      final file = 'one\n\n# Chapter\n- [ ] todo\n  its own line\ntwo\n';
      expect(Backlog.ideaCount(file), Backlog.ideas(file).length);
      expect(Backlog.ideaCount(file), 2);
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
      expect(Backlog.ideaCount(file), 0);
    });

    test('a piped block reddens the dot once per thought, not per blank', () {
      final piped = '\n\nfirst line\nsecond line\n\n';
      expect(Backlog.ideaCount(piped), 2);
    });

    test('a file written with CRLF counts lines, not line endings', () {
      expect(Backlog.ideaCount('one\r\ntwo\r\n'), 2);
      expect(_ideas('one\r\ntwo\r\n'), ['0:one', '1:two']);
    });

    test('the whole file read at once, as the monitor hands it over', () {
      final file = [
        '# Inbox', // 0  structure
        '', // 1
        'Book the train home', // 2  an idea
        '', // 3
        '- [ ] Pay the invoice', // 4  a todo
        '  27.12.2026 - wire it', // 5  its body
        '', // 6
        '  0171 222 3333', // 7  the body's second paragraph
        '- & found a good biography', // 8  no todo, so an idea
        '  worth reading twice', // 9  and so is what stands under it
        '@misc whatever the mail gave me', // 10 an idea
        '', // 11
        '## Someday', // 12 structure
        '- [ ] Learn to sail', // 13 a todo
      ].join('\n');
      // Line 9 is the one worth pausing on: it is indented, and it is under
      // nothing that counts. A note holds no body here, because a note is no
      // todo, so the words piped beneath it are ideas in their own right.
      expect(_ideas(file), [
        '2:Book the train home',
        '8:- & found a good biography',
        '9:  worth reading twice',
        '10:@misc whatever the mail gave me',
      ]);
      expect(Backlog.ideaCount(file), 4);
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
      // t1 and t2 are todos, and `xxx`, `yyy` and `zzz` go with them: a
      // description runs over paragraphs, so the blank line before `zzz` ends
      // nothing. `t3` carries a hiding nobody here asked for, which is text.
      // What is left is what was written plainly, and nothing else.
      expect(_ideas(file), ['0:asd1', '4:asd2', '11:>> - [ ] t3']);
      expect(_todos(file), ['1:- [ ] t1', '5:- [ ] t2']);
      expect(Backlog.ideaCount(file), 3);
    });
  });

  group('the todos of the pile', () {
    test('a todo is listed by the line it stands on, with its body its own',
        () {
      final file = [
        'a thought',
        '- [ ] book the train',
        '    its description',
        '>> - [ ] a hiding that hides nothing',
        '- [x] written down and done',
        '# chapter',
      ].join('\n');
      // Both open todos and the ticked one are listed: the pile's todos are a
      // list of what the person has already decided about, which the tab shows
      // so that a line it has just promoted can be watched moving down the
      // screen rather than leaving it. The description under the first belongs
      // to it and is not listed beside it; line 3 is no todo at all, so it is
      // an idea; a header is structure.
      expect(_todos(file), [
        '1:- [ ] book the train',
        '4:- [x] written down and done',
      ]);
      expect(_ideas(file),
          ['0:a thought', '3:>> - [ ] a hiding that hides nothing']);
    });
  });

  group('what a line carries with it', () {
    /// The bodies the reading attached, the same way the file's lines are
    /// written down elsewhere here: joined so that one expectation shows both
    /// what was taken and how it was kept.
    List<String> bodies(String content) => Backlog.read(content)
        .todos
        .map((t) => '${t.line}:${t.body.join('|')}')
        .toList();

    test('a todo comes with what is indented under it', () {
      final file = [
        '- [ ] Call the plumber',
        '    the number is in the drawer',
        '    she takes cash only',
        '- [ ] Pay the invoice',
      ].join('\n');
      // Kept as the file has them, indentation and all: the reach is the
      // file's own, and a screen that showed those lines with the indentation
      // filed away would be showing something the file does not say.
      expect(bodies(file), [
        '0:    the number is in the drawer|    she takes cash only',
        '3:',
      ]);
    });

    test('a todo with nothing under it carries nothing', () {
      expect(
          Backlog.read('- [ ] Pay the invoice').todos.single.hasBody, isFalse);
      expect(bodies('- [ ] Pay the invoice'), ['0:']);
    });

    test('spacing is left where the reach left it', () {
      // The blank between a todo and its first paragraph is part of what is
      // written under it, so a screen that wants the line to show has to look
      // for the first one that says something. The spacing *after* the body is
      // no part of it - the reach ends at the last line of the description -
      // so a body is never made of nothing but spacing, which is why a row can
      // ask [BacklogLine.hasBody] before offering to open something.
      final file = '- [ ] Call the plumber\n\n    cash only\n\n\n';
      final todo = Backlog.read(file).todos.single;
      expect(todo.body, ['', '    cash only']);
      expect(todo.hasBody, isTrue);

      expect(Backlog.read('- [ ] Call the plumber\n   \n').todos.single.body,
          isEmpty);
      expect(Backlog.read('- [ ] Call the plumber\n   \n').todos.single.hasBody,
          isFalse);
    });

    test('an idea carries nothing, whatever stands under it', () {
      // The line under an idea is an idea, so it comes along in the list
      // beside it rather than tucked under it. Only a todo's indented lines are
      // its own, and only a todo has anything to open.
      final file = 'a thought\n  written under it';
      final reading = Backlog.read(file);
      expect(reading.ideas.map((i) => i.body), everyElement(isEmpty));
      expect(reading.ideas.map((i) => i.hasBody), [false, false]);
      expect(reading.todos, isEmpty);
    });

    test('the body is not counted, and is not a line of the file either', () {
      final file = '- [ ] Call the plumber\n    the number is in the drawer\n';
      final reading = Backlog.read(file);
      expect(reading.ideaCount, 0);
      expect(reading.todos.single.body, ['    the number is in the drawer']);
    });

    test('a body the file took back leaves with the reading that read it', () {
      // A row holds the body its reading found. That is the point of carrying
      // it: nothing looks in the file again behind the row's back, so a line
      // piped in above shifts the rows and their bodies together.
      final file = '- [ ] Call the plumber\n    cash only\n- [ ] Pay\n';
      final before = Backlog.read(file).todos.first;
      final after = Backlog.read('an idea\n$file').todos.first;
      expect(before.body, ['    cash only']);
      expect(after.body, ['    cash only'],
          reason: 'the body came along with the row through a read of a file '
              'that has grown a line above it');
      expect(after.line, before.line + 1);
    });
    test('the text a reader is handed has the block\'s indentation off it', () {
      // What the pile's body is for: `body` is the file's own lines, for a write
      // to check and a row to key on, and `bodyText` is those lines as prose -
      // read verbatim by a Markdown reader they would be a code block.
      final file = '- [ ] Call the plumber\n'
          '    the number is in the drawer\n'
          '    \n'
          '        and it is her mobile\n';
      final todo = Backlog.read(file).todos.single;
      expect(todo.body, [
        '    the number is in the drawer',
        '    ',
        '        and it is her mobile',
      ]);
      expect(todo.bodyText,
          'the number is in the drawer\n\n    and it is her mobile');
    });

    test('a body of one line is text with nothing taken off it', () {
      expect(
          Backlog.read('- [ ] Pay\n    card at the desk\n')
              .todos
              .single
              .bodyText,
          'card at the desk');
      // However deep or shallow the file indented it: the share of a body of one
      // line is whatever that line happens to carry.
      expect(
          Backlog.read('- [ ] Pay\n  card at the desk\n').todos.single.bodyText,
          'card at the desk');
    });

    test('an idea has no text either, having no body', () {
      // Nothing to read under a line that owns nothing.
      expect(Backlog.read('a thought').ideas.single.bodyText, isEmpty);
    });

    test('spacing under a todo is no body, but is part of the text', () {
      // The blank between two paragraphs is the description's own spacing, which
      // is why it is in the text a reader gets and not in what a row counts.
      final todo = Backlog.read('- [ ] Call the plumber\n\n    cash only\n')
          .todos
          .single;
      expect(todo.body, ['', '    cash only']);
      expect(todo.bodyText, '\ncash only');
      expect(todo.hasBody, isTrue);
    });
  });

  group('promoting an idea to a todo', () {
    test('a line of no particular shape becomes one', () {
      expect(Backlog.markTodo('Call the plumber'), '- [ ] Call the plumber');
      // Indentation is the line's place in the file, and a mark written at
      // the margin would move it out from under whatever it belongs to.
      expect(
          Backlog.markTodo('  Call the plumber'), '  - [ ] Call the plumber');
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
      expect(
          Backlog.markTodo('- & found a biography'), '- & found a biography');
      expect(Backlog.markTodo('- ! fixed the gate'), '- ! fixed the gate');
      expect(Backlog.markTodo('- @09:30 standup'), '- @09:30 standup');
      // A todo is already the thing being asked for.
      expect(Backlog.markTodo('- [ ] already'), '- [ ] already');
      expect(Backlog.markTodo('- [x] done'), '- [x] done');
    });

    test('what the line says is kept, marks of its own included', () {
      // Promoting writes the checkbox and nothing else. Taking characters out
      // of a line a person wrote is not this app's business, so a line that
      // begins with a `>` becomes a todo that says so - a shape no one should
      // leave lying about, and one the file is free to hold.
      expect(Backlog.markTodo('>> a thought'), '- [ ] >> a thought');
      expect(Backlog.markTodo('- a thought'), '- [ ] a thought');
    });

    test('a promoted idea stops being counted, in the same write', () {
      expect(Backlog.ideaCount('a thought'), 1);
      expect(Backlog.ideaCount(Backlog.markTodo('a thought')), 0);
      expect(_todos(Backlog.markTodo('a thought')), ['0:- [ ] a thought']);
    });
  });

  group('what a line holds, and what it says to a day', () {
    test('an idea holds its line and nothing else', () {
      // The line under an idea is an idea of its own, so there is no body to
      // take with it: a write that moved ideas around would otherwise leave a
      // tail of thoughts nobody wrote down on their own.
      final file = 'a thought\n  written under it\n';
      expect(Backlog.blockOf(file, Backlog.ideas(file).first), ['a thought']);
    });

    test('a todo holds what is indented under it, paragraph and all', () {
      final file = [
        '- [ ] Call the plumber',
        '    the number is in the drawer',
        '',
        '    and she takes cash only',
        '- [ ] Pay the invoice',
      ].join('\n');
      final todo = Backlog.read(file).todos.first;
      expect(Backlog.blockOf(file, todo), [
        '- [ ] Call the plumber',
        '    the number is in the drawer',
        '',
        '    and she takes cash only',
      ]);
      // The second todo is the reach's end: a body stops where the next item
      // of the file begins.
      expect(Backlog.blockOf(file, Backlog.read(file).todos.last),
          ['- [ ] Pay the invoice']);
    });

    test('nothing is held by a line the file no longer has', () {
      // A screen asks about the pile it read; the file has since been written
      // short. Answering with no lines is how the write learns to stop.
      expect(Backlog.blockOf('one', const BacklogLine(line: 4, text: 'gone')),
          isEmpty);
    });

    test('a todo says its text to the day, its marks left behind', () {
      final file = '- [ ] Call the plumber';
      final todo = Backlog.todoFor(file, Backlog.read(file).todos.single)!;
      expect(todo.text, 'Call the plumber');
      expect(todo.isCompleted, isFalse);
      expect(todo.description, isEmpty);
      expect(todo.line, 0);
    });

    test('what it holds arrives as the day\'s description', () {
      // The indentation is the pile's way of saying "this belongs above"; the
      // day has an indentation of its own, and the todo is written there in
      // the day's shape rather than the pile's.
      final file = [
        '  - [ ] Call the plumber',
        '        the number is in the drawer',
        '',
        '        and she takes cash only',
      ].join('\n');
      final todo = Backlog.todoFor(file, Backlog.read(file).todos.single)!;
      expect(todo.text, 'Call the plumber');
      expect(todo.description,
          'the number is in the drawer\n\nand she takes cash only');
    });

    test('a ticked todo says that too, since a day may be told', () {
      final file = '- [x] Booked the train';
      final todo = Backlog.todoFor(file, Backlog.read(file).todos.single)!;
      expect(todo.isCompleted, isTrue);
    });

    test('an idea says nothing, because there is nothing to give a day', () {
      final file = 'just a thought\n  and another';
      for (final idea in Backlog.ideas(file)) {
        expect(Backlog.todoFor(file, idea), isNull);
      }
    });

    test('a line of marks and no words says nothing either', () {
      // The rule calls `- [ ]` a todo, so it is listed; the day reads no task
      // out of a line with nothing on it, and so there is no todo to send.
      final file = '- [ ]';
      expect(Backlog.read(file).todos.length, 1);
      expect(Backlog.todoFor(file, Backlog.read(file).todos.single), isNull);
    });
  });
}
