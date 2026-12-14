import 'package:planetxt_cli/src/compose.dart';
import 'package:planetxt_cli/src/config.dart';
import 'package:planetxt_cli/src/day_parts.dart';
import 'package:test/test.dart';

void main() {
  group('composeItems', () {
    test('todos get their boxes', () {
      expect(composeItems(DayPart.todos, 'Buy milk'), ['- [ ] Buy milk']);
      expect(composeItems(DayPart.todos, '- [x] Done'), ['- [x] Done']);
      expect(composeItems(DayPart.todos, '[x] Done'), ['- [x] Done']);
      expect(composeItems(DayPart.todos, '- plain bullet'),
          ['- [ ] plain bullet']);
    });

    test('events keep an hour and gain the at-sign', () {
      expect(composeItems(DayPart.events, '09:30 Standup'),
          ['- @09:30 Standup']);
      expect(composeItems(DayPart.events, '@09:30 Standup'),
          ['- @09:30 Standup']);
      expect(composeItems(DayPart.events, 'Birthday of Sam'),
          ['- @ Birthday of Sam']);
      expect(composeItems(DayPart.events, '- @14:00 Dentist'),
          ['- @14:00 Dentist']);
    });

    test('logs and notes carry the mark that names them', () {
      expect(composeItems(DayPart.logs, 'Called the council'),
          ['- ! Called the council']);
      expect(composeItems(DayPart.notes, 'Ring Alice'), ['- & Ring Alice']);
      expect(composeItems(DayPart.logs, '- ! Already marked'),
          ['- ! Already marked']);
      expect(composeItems(DayPart.notes, '- plain in chapter'),
          ['- & plain in chapter']);
    });

    test('an indented line describes the item above it', () {
      expect(
        composeItems(DayPart.todos, 'Buy milk\n  cold\n  salted'),
        ['- [ ] Buy milk', '    cold', '    salted'],
      );
    });

    test('empty lines say nothing at all', () {
      expect(composeItems(DayPart.todos, 'one\n\n  \ntwo'),
          ['- [ ] one', '- [ ] two']);
    });

    test('a description above every item makes no sense', () {
      expect(() => composeItems(DayPart.todos, '  describes nothing'),
          throwsA(isA<CliFailure>()));
    });

    test('nothing at all composes to nothing', () {
      expect(composeItems(DayPart.notes, '  \n\n'), isEmpty);
    });

    test('every part knows its chapter', () {
      const config = CliConfig();
      expect(headerRegexFor(config, DayPart.todos), config.todoHeaderRegex);
      expect(headerRegexFor(config, DayPart.events),
          config.eventHeaderRegex);
      expect(headerRegexFor(config, DayPart.logs), config.logHeaderRegex);
      expect(headerRegexFor(config, DayPart.notes),
          config.notesHeaderRegex);
    });
  });
}
