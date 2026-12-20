import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/widgets/chapter_strip.dart';
import 'package:planetxt/widgets/markdown_editor.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// One save the editor attempted: the text and the base it was checked
/// against.
typedef SaveCall = ({String content, String? expected});

void main() {
  late List<SaveCall> saves;
  late List<String> copies;
  late ValueNotifier<String?> disk;

  /// When set, the next save fails with a conflict: the file now holds this.
  String? conflictWith;
  bool conflictDeleted = false;

  setUp(() {
    saves = [];
    copies = [];
    disk = ValueNotifier<String?>('');
    conflictWith = null;
    conflictDeleted = false;
  });

  Future<void> save(String content, ExpectedContent expected) async {
    saves.add((content: content, expected: expected.content));
    if (conflictWith != null || conflictDeleted) {
      final theirs = conflictDeleted ? null : conflictWith;
      conflictWith = null;
      conflictDeleted = false;
      throw FileConflictException('changed', diskContent: theirs);
    }
  }

  Widget editor({
    String initial = '',
    DayShape? dayShape,
    int? revealLine,
  }) {
    disk.value = initial;
    return MaterialApp(
      home: ValueListenableBuilder<String?>(
        valueListenable: disk,
        builder: (context, diskContent, _) => MarkdownEditor(
          initialContent: initial,
          diskContent: diskContent,
          onSave: save,
          onAutoSave: save,
          onSaveCopy: (content) async => copies.add(content),
          title: 'Test',
          hintText: '',
          dayShape: dayShape,
          revealLine: revealLine,
          mode: EditorMode.fullscreen,
        ),
      ),
    );
  }

  String editorText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  group('MarkdownEditor autosave', () {
    testWidgets('saves pending text when closed before the debounce',
        (tester) async {
      await tester.pumpWidget(editor());
      await tester.enterText(find.byType(TextField), 'last words');

      // Close the editor 100ms later, well before the 500ms autosave.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(saves.map((s) => s.content), ['last words']);
    });

    testWidgets('does not save again on close when nothing is pending',
        (tester) async {
      await tester.pumpWidget(editor());
      await tester.enterText(find.byType(TextField), 'saved already');
      await tester.pump(const Duration(milliseconds: 600));

      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(saves.map((s) => s.content), ['saved already']);
    });

    testWidgets('saves pending text when the app goes to the background',
        (tester) async {
      await tester.pumpWidget(editor());
      await tester.enterText(find.byType(TextField), 'before pause');
      await tester.pump(const Duration(milliseconds: 100));

      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();

      expect(saves.map((s) => s.content), ['before pause']);
    });
  });

  group('MarkdownEditor opening on a line', () {
    // A long enough file that a line in the middle is off the screen: what the
    // caret is put at is the part of the promise a test can read; that the text
    // scrolled to it is the platform's own arithmetic about a caret.
    final file = [
      'first thought',
      '- [ ] a todo',
      '  and what belongs to it',
      '# a chapter',
      'the line I was sent to',
      'last line',
    ].join('\n');

    int caret(WidgetTester tester) => tester
        .widget<TextField>(find.byType(TextField))
        .controller!
        .selection
        .baseOffset;

    testWidgets('puts the caret at the start of the line it was given',
        (tester) async {
      await tester.pumpWidget(editor(initial: file, revealLine: 4));
      await tester.pumpAndSettle();

      expect(caret(tester), file.indexOf('the line I was sent to'));
    });

    testWidgets('says nothing about the file: the text is left as it was read',
        (tester) async {
      await tester.pumpWidget(editor(initial: file, revealLine: 4));
      await tester.pumpAndSettle();

      expect(caret(tester), greaterThan(0));
      expect(editorText(tester), file);
      expect(saves, isEmpty);
    });

    testWidgets('a line the file no longer has is clamped, not fatal',
        (tester) async {
      await tester.pumpWidget(editor(initial: file, revealLine: 40));
      await tester.pumpAndSettle();

      expect(caret(tester), file.indexOf('last line'));
    });

    testWidgets('no line asked for leaves the file as a file normally opens',
        (tester) async {
      await tester.pumpWidget(editor(initial: file));
      await tester.pumpAndSettle();

      expect(caret(tester), -1); // no caret at all, until one is asked for
      expect(editorText(tester), file);
    });
  });

  group('MarkdownEditor conflict detection', () {
    testWidgets('checks each save against the previous one', (tester) async {
      await tester.pumpWidget(editor(initial: 'v1'));

      await tester.enterText(find.byType(TextField), 'v2');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.enterText(find.byType(TextField), 'v3');
      await tester.pump(const Duration(milliseconds: 600));

      expect(saves, [
        (content: 'v2', expected: 'v1'),
        (content: 'v3', expected: 'v2'),
      ]);
    });

    testWidgets('reloads an external change when nothing is pending',
        (tester) async {
      await tester.pumpWidget(editor(initial: 'mine'));

      disk.value = 'changed by Syncthing';
      await tester.pump();

      expect(editorText(tester), 'changed by Syncthing');
      expect(saves, isEmpty);

      // The next save builds on the reloaded content.
      await tester.enterText(find.byType(TextField), 'edited after reload');
      await tester.pump(const Duration(milliseconds: 600));
      expect(saves.single.expected, 'changed by Syncthing');
    });

    testWidgets('keeps local typing over an external change', (tester) async {
      await tester.pumpWidget(editor(initial: 'v1'));
      await tester.enterText(find.byType(TextField), 'typing');

      disk.value = 'changed by Syncthing';
      conflictWith = 'changed by Syncthing'; // what the repository will see
      await tester.pump();

      expect(editorText(tester), 'typing');
      await tester.pump(const Duration(milliseconds: 600));
      expect(saves.single, (content: 'typing', expected: 'v1'));
      expect(find.text('File changed outside PlaneTxt'), findsOneWidget);
    });

    testWidgets('"Load theirs" replaces the text with the disk version',
        (tester) async {
      await tester.pumpWidget(editor(initial: 'v1'));
      conflictWith = 'theirs';
      await tester.enterText(find.byType(TextField), 'mine');
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('File changed outside PlaneTxt'), findsOneWidget);
      await tester.tap(find.text('Load theirs'));
      await tester.pumpAndSettle();

      expect(editorText(tester), 'theirs');
      expect(copies, isEmpty);
    });

    testWidgets('"Keep mine" overwrites, checked against their version',
        (tester) async {
      await tester.pumpWidget(editor(initial: 'v1'));
      conflictWith = 'theirs';
      await tester.enterText(find.byType(TextField), 'mine');
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text('Keep mine'));
      await tester.pumpAndSettle();

      expect(saves.last, (content: 'mine', expected: 'theirs'));
      expect(editorText(tester), 'mine');
    });

    testWidgets('"Keep both" saves a copy, then loads their version',
        (tester) async {
      await tester.pumpWidget(editor(initial: 'v1'));
      conflictWith = 'theirs';
      await tester.enterText(find.byType(TextField), 'mine');
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text('Keep both'));
      await tester.pumpAndSettle();

      expect(copies, ['mine']);
      expect(editorText(tester), 'theirs');
    });

    testWidgets('a file deleted meanwhile can be recreated', (tester) async {
      await tester.pumpWidget(editor(initial: 'v1'));
      conflictDeleted = true;
      await tester.enterText(find.byType(TextField), 'mine');
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text('Recreate with mine'));
      await tester.pumpAndSettle();

      expect(saves.last, (content: 'mine', expected: null));
    });

    testWidgets('a conflict found while closing keeps a copy',
        (tester) async {
      await tester.pumpWidget(editor(initial: 'v1'));
      conflictWith = 'theirs';
      await tester.enterText(find.byType(TextField), 'mine');
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(copies, ['mine']);
    });
  });
  group('MarkdownEditor editing', () {
    /// Put [text] in the field with the cursor at [cursor] (default: end).
    Future<void> setValue(WidgetTester tester, String text,
        {int? cursor, int? selectionStart}) async {
      await tester.showKeyboard(find.byType(TextField));
      tester.testTextInput.updateEditingValue(TextEditingValue(
        text: text,
        selection: TextSelection(
          baseOffset: selectionStart ?? cursor ?? text.length,
          extentOffset: cursor ?? text.length,
        ),
      ));
      await tester.pump();
    }

    /// Type Enter at the cursor of [text], as the keyboard sends it.
    Future<void> pressEnter(WidgetTester tester, String text,
        {int? cursor}) async {
      final at = cursor ?? text.length;
      await setValue(tester, text, cursor: at);
      tester.testTextInput.updateEditingValue(TextEditingValue(
        text: text.replaceRange(at, at, '\n'),
        selection: TextSelection.collapsed(offset: at + 1),
      ));
      await tester.pump();
    }

    /// Type the space bar at the cursor of [text], as the keyboard sends it.
    ///
    /// [composing] is the region an input method says it is still putting
    /// together, which is how Android marks a word it has not committed; the
    /// plain `tester.enterText` cannot say this, and the space bar's second
    /// meaning is exactly where the difference shows.
    Future<void> pressSpace(WidgetTester tester, String text,
        {int? cursor, TextRange? composing}) async {
      final at = cursor ?? text.length;
      await setValue(tester, text, cursor: at);
      tester.testTextInput.updateEditingValue(TextEditingValue(
        text: text.replaceRange(at, at, ' '),
        selection: TextSelection.collapsed(offset: at + 1),
        composing: composing ?? TextRange.empty,
      ));
      await tester.pump();
    }

    /// Type [word] at the cursor of [text] as one keystroke, which is what an
    /// input method's completion is. The formatter's rules are about single
    /// characters and let a word like this through untouched.
    Future<void> pressWord(
        WidgetTester tester, String text, String word) async {
      await setValue(tester, text);
      tester.testTextInput.updateEditingValue(TextEditingValue(
        text: '$text$word',
        selection: TextSelection.collapsed(offset: text.length + word.length),
      ));
      await tester.pump();
    }

    /// Delete [count] characters back from the cursor of [text], as the delete
    /// key sends it: a deletion, which none of the formatter's rules speak about.
    Future<void> pressDeleted(WidgetTester tester, String text, int count) async {
      await setValue(tester, text);
      tester.testTextInput.updateEditingValue(TextEditingValue(
        text: text.substring(0, text.length - count),
        selection: TextSelection.collapsed(offset: text.length - count),
      ));
      await tester.pump();
    }

    TextSelection caret(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.selection;

    testWidgets('Bold wraps the selection', (tester) async {
      await tester.pumpWidget(editor());
      await setValue(tester, 'a word', selectionStart: 2, cursor: 6);

      await tester.tap(find.byTooltip('Bold'));
      await tester.pump();

      expect(editorText(tester), 'a **word**');
    });

    testWidgets('Bold without selection puts the cursor inside',
        (tester) async {
      await tester.pumpWidget(editor());
      await setValue(tester, 'a ');

      await tester.tap(find.byTooltip('Bold'));
      await tester.pump();

      final controller =
          tester.widget<TextField>(find.byType(TextField)).controller!;
      expect(editorText(tester), 'a ****');
      expect(controller.selection, const TextSelection.collapsed(offset: 4));
    });

    testWidgets('a list marker goes to the start of the line',
        (tester) async {
      await tester.pumpWidget(editor());
      await setValue(tester, 'first\nsecond', cursor: 9);

      await tester.tap(find.byTooltip('Bullet List'));
      await tester.pump();

      expect(editorText(tester), 'first\n- second');
    });

    testWidgets('Enter after a checked todo starts an unchecked one',
        (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '- [x] done');

      expect(editorText(tester), '- [x] done\n- [ ] ');
    });

    testWidgets('Enter after a todo that says what it is starts a plain one',
        (tester) async {
      await tester.pumpWidget(editor());
      // The signs belong to the todo the line above, not to the one being begun:
      // a second todo carried the meaning of "this is the one in hand" merely by
      // being typed under one.
      await pressEnter(tester, '- [ ] !_ fix the gate');

      expect(editorText(tester), '- [ ] !_ fix the gate\n- [ ] ');
    });

    testWidgets('the toolbar ticks a todo without disturbing its signs',
        (tester) async {
      await tester.pumpWidget(editor());
      // The toolbar's verb belongs to the line the cursor stands on.
      await setValue(tester, '- [ ] !_ fix the gate');

      await tester.tap(find.byTooltip('Toggle Todo'));
      await tester.pump();

      // The box is all the toolbar writes, which is what lets a tap and the tap
      // back restore a line exactly.
      expect(editorText(tester), '- [x] !_ fix the gate');
    });

    testWidgets('Enter on an empty item ends the list', (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '- milk\n- ');

      expect(editorText(tester), '- milk\n');
    });

    testWidgets('Enter on an empty todo ends the list', (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '- [ ] a\n- [ ] ');

      expect(editorText(tester), '- [ ] a\n');
    });

    testWidgets('Enter continues a numbered list', (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '1. one');

      expect(editorText(tester), '1. one\n2. ');
    });

    testWidgets('Enter continues an event, hour or none', (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '- @14:05 Dentist');
      expect(editorText(tester), '- @14:05 Dentist\n- @14:05 ');

      await tester.pumpWidget(editor());
      await pressEnter(tester, '- @ Birthday');
      expect(editorText(tester), '- @ Birthday\n- @ ');
    });

    testWidgets('Enter on an empty event ends the list', (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '- @ Meeting\n- @ ');

      expect(editorText(tester), '- @ Meeting\n');
    });

    // The other half of the same wish: a description under a todo should be
    // something a keyboard writes, not something built out of spaces while a
    // thumb hunts for the space bar. Four spaces is what the parser reads as a
    // body and what the renderer dedents into prose, so the rule below is about
    // what a body is, not about tidiness.
    testWidgets('Enter keeps the indentation of the line it was typed on',
        (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '    the second line of a body');

      expect(editorText(tester), '    the second line of a body\n    ');
      expect(
          caret(tester), TextSelection.collapsed(offset: editorText(tester).length),
          reason: 'the caret stands on the new line, after its indentation');
    });

    testWidgets('a body deeper than four keeps the depth it was written at',
        (tester) async {
      await tester.pumpWidget(editor());
      // A body under an indented item is indented past that item, and a rule
      // that always wrote four would pull it back above the item it belongs to.
      await pressEnter(tester, '      six spaces deep');

      expect(editorText(tester), '      six spaces deep\n      ');
    });

    testWidgets('Enter on an empty indented line keeps the body',
        (tester) async {
      await tester.pumpWidget(editor());
      // A blank line inside a body is the paragraph break the person left there,
      // not the end of it - which is where a body and a list part company, since
      // an empty item below is nothing at all.
      await pressEnter(tester, '    a body\n    ');

      expect(editorText(tester), '    a body\n    \n    ');
      expect(caret(tester),
          TextSelection.collapsed(offset: editorText(tester).length));
    });

    testWidgets('the delete key is what ends a body, and Enter obeys it',
        (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '    a body');
      expect(editorText(tester), '    a body\n    ');

      // The spaces go, and the block with them: the indentation is the whole of
      // the body's being a body, so deleting it is the only way out.
      await pressDeleted(tester, editorText(tester), 4);
      expect(editorText(tester), '    a body\n');

      await pressEnter(tester, editorText(tester));
      expect(editorText(tester), '    a body\n\n',
          reason: 'at the margin Enter is a plain line break again');
    });

    testWidgets('Enter splits an indented line with its indentation on both',
        (tester) async {
      await tester.pumpWidget(editor());
      // The rule the list already has, said about a body: both halves of a split
      // keep standing where the line they came from stood.
      await pressEnter(tester, '    one body', cursor: 10);

      expect(editorText(tester), '    one bo\n    dy');
    });

    testWidgets('a space after a carried marker begins the body of the item',
        (tester) async {
      await tester.pumpWidget(editor());
      // Enter carried the marker; the person does not want a second todo.
      await pressEnter(tester, '- [ ] buy milk');
      await pressSpace(tester, editorText(tester));

      expect(editorText(tester), '- [ ] buy milk\n    ');
      expect(caret(tester),
          TextSelection.collapsed(offset: editorText(tester).length));
    });

    testWidgets('the space works under an event and under a number as well',
        (tester) async {
      await tester.pumpWidget(editor());
      await pressSpace(tester, '- @14:05 Dentist\n- @ ');
      expect(editorText(tester), '- @14:05 Dentist\n    ');

      await tester.pumpWidget(editor());
      await pressSpace(tester, '1. one\n2. ');
      expect(editorText(tester), '1. one\n    ');
    });

    testWidgets('the space that finishes a marker is only that space',
        (tester) async {
      await tester.pumpWidget(editor());
      // `- [ ]` with no space after it is a person writing a marker with this
      // very keystroke. Taking the space away would make a todo impossible to
      // type by hand, which is a worse bug than the one the rule above cures.
      await pressSpace(tester, '- [ ] buy milk\n- [ ]');

      expect(editorText(tester), '- [ ] buy milk\n- [ ] ');
    });

    testWidgets('a space a marker still has to the right is only that space',
        (tester) async {
      await tester.pumpWidget(editor());
      // The cursor stands after the marker of an item whose text goes on: this is
      // an item being edited, and its marker is wanted.
      await pressSpace(tester, '- [ ] buy', cursor: 6);

      expect(editorText(tester), '- [ ]  buy');
      expect(caret(tester), const TextSelection.collapsed(offset: 7));
    });

    testWidgets('a space inside a composition is a word, not a body',
        (tester) async {
      await tester.pumpWidget(editor());
      // How Android's keyboard sends a space it is still composing. The
      // substitution would eat a keystroke nobody could undo afterwards.
      await pressSpace(tester, '- [ ] buy milk\n- [ ] ',
          composing: const TextRange(start: 14, end: 21));

      expect(editorText(tester), '- [ ] buy milk\n- [ ]  ');
    });

    testWidgets('Enter, space, a word: a body written without leaving the row',
        (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, '- [ ] buy milk');
      await pressSpace(tester, editorText(tester));
      await pressWord(tester, editorText(tester), 'called the bank');
      await pressEnter(tester, editorText(tester));

      expect(editorText(tester), '- [ ] buy milk\n    called the bank\n    ');
      // And it is a body where it stands: the four spaces are not decoration,
      // they are what the parser reads as this todo's description.
      final task = MarkdownParser.parseTasks(editorText(tester)).single;
      expect(task.text, 'buy milk');
      expect(task.description.trim(), 'called the bank');
    });

    testWidgets('a text mostly in Persian is edited right to left (#7)',
        (tester) async {
      await tester.pumpWidget(editor(initial: '## Notes\nbuy milk'));
      TextDirection? direction() =>
          tester.widget<TextField>(find.byType(TextField)).textDirection;
      expect(direction(), TextDirection.ltr);

      await tester.enterText(
          find.byType(TextField), '## Notes\nتست نگارش واژگان English در بین');
      await tester.pump();
      expect(direction(), TextDirection.rtl);
    });

    testWidgets('Enter in plain text adds a plain line break',
        (tester) async {
      await tester.pumpWidget(editor());
      await pressEnter(tester, 'hello');

      expect(editorText(tester), 'hello\n');
    });
  });

  group('MarkdownEditor chapters', () {
    const template = '# 📅 Events\n\n# ✅ Todos\n\n# 📝 Logs\n\n# 🗒️ Notes\n';
    final dayShape = DayShape(
      template: template,
      patterns: const {
        DayChapter.events: r'^#\s+.*Events?',
        DayChapter.todos: r'^#\s+.*Todos?',
        DayChapter.logs: r'^#\s+.*Logs?',
        DayChapter.notes: r'^#\s+.*Notes?',
      },
    );

    /// The editor of a day of this shape, as the day screen opens it.
    Widget day(String initial) => editor(initial: initial, dayShape: dayShape);

    // A day whose todos, logs and notes headers are gone: written elsewhere,
    // or grown from an older template.
    const lost = '# 📅 Events\n- @09:00 Thing\n';

    testWidgets('a note, which has no chapters, shows no strip',
        (tester) async {
      await tester.pumpWidget(editor(initial: 'a note'));

      expect(find.byType(ChapterStrip), findsNothing);
    });

    testWidgets('the strip says where each chapter of the day stands',
        (tester) async {
      await tester.pumpWidget(day(lost));

      expect(find.text('Events · line 1'), findsOneWidget);
      expect(find.text('Tasks · no header'), findsOneWidget);
    });

    testWidgets('fixing the headers grows the text, which is then saved',
        (tester) async {
      await tester.pumpWidget(day(lost));

      await tester.tap(find.text('Fix headers'));
      await tester.pump();

      // The headers are in the editor, and the day is not written until the
      // editor's own saving runs: what grew is seen before it is made so.
      expect(
          editorText(tester),
          '# 📅 Events\n- @09:00 Thing\n\n'
          '# ✅ Todos\n\n# 📝 Logs\n\n# 🗒️ Notes\n');
      expect(saves, isEmpty);
      expect(find.text('Headers were added to the day: Tasks, Logs, Notes'),
          findsOneWidget);
      // The strip has nothing left to say, and goes: it was there for the
      // missing headers, not for the day's decoration.
      expect(find.text('Fix headers'), findsNothing);

      // The grown text is a pending edit like one typed by hand, so the
      // autosave carries it to the file.
      await tester.pump(const Duration(milliseconds: 600));
      expect(saves.map((save) => save.content), [
        '# 📅 Events\n- @09:00 Thing\n\n# ✅ Todos\n\n# 📝 Logs\n\n# 🗒️ Notes\n'
      ]);
    });

    testWidgets('a day that holds its chapters hears nothing of chapters',
        (tester) async {
      await tester.pumpWidget(day(template));

      expect(find.text('Fix headers'), findsNothing);
      expect(find.text('Events · line 1'), findsNothing);
    });
  });
}
