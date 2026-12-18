import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/services/theme_file_service.dart';

/// The rule and the beat of the file that says light or dark on a desktop that
/// cannot hear its own. The pattern is the contract a theme script has with the
/// app, so most of what is worth holding is what does *not* match, and what a
/// missing half of the rule is held to mean: nothing, rather than a theme.
void main() {
  group('the pattern', () {
    test('is made of the words as written, or of none at all', () {
      expect(ThemeFileService.rule('dark')?.hasMatch('xdarkx'), isTrue);
      // The words are kept rather than folded: lower-casing the line before
      // asking a person's own expression would make `^Dark$` a pattern that can
      // never match anything, and `(?i)` is what that expression has for it.
      expect(ThemeFileService.rule(r'^Dark$')?.hasMatch('dark'), isFalse);
      expect(ThemeFileService.rule(r'(?i)^dark$')?.hasMatch('DARK'), isTrue);
      // Dart's engine has no inline flags, so the front is the one place `(?i)`
      // means anything; the settings field says so while the words are there.
      expect(ThemeFileService.rule('dark(?i)'), isNull);
      expect(ThemeFileService.rule(''), isNull);
      expect(ThemeFileService.rule('   '), isNull);
    });

    test('is nothing, and not an error, when the words do not compile', () {
      // An unsaved half-typed pattern is a field with `(` in it, and a settings
      // field that throws while it is being typed is a field nobody types in.
      expect(ThemeFileService.rule('('), isNull);
      expect(ThemeFileService.rule('[a-'), isNull);
      expect(() => ThemeFileService.rule('('), returnsNormally);
    });
  });

  group('the first line', () {
    final dark = ThemeFileService.rule(r'(?i)^dark$')!;

    test('is taken in the shapes a script and a hand leave it in', () {
      expect(ThemeFileService.firstLineMatches('dark', dark), isTrue);
      // What `echo dark > file` really leaves: the word and a newline, and the
      // spaces a person indents by, and a Windows tool's pair.
      expect(ThemeFileService.firstLineMatches('dark\n', dark), isTrue);
      expect(ThemeFileService.firstLineMatches('  dark\r', dark), isTrue);
      // Only the first line is asked, so a script that appends a log of its own
      // under the word is still saying that word.
      expect(ThemeFileService.firstLineMatches('dark\n23:01 went dark\n', dark),
          isTrue);
    });

    test('means no match when it is not there to mean anything else', () {
      expect(ThemeFileService.firstLineMatches('light', dark), isFalse);
      expect(ThemeFileService.firstLineMatches('', dark), isFalse);
      expect(ThemeFileService.firstLineMatches('   \n', dark), isFalse);
      // A line with the word in it, and a comment standing where the word
      // should: an anchored pattern is the person's business, and is why `^$`.
      expect(ThemeFileService.firstLineMatches('Darkly', dark), isFalse);
      expect(ThemeFileService.firstLineMatches('# dark', dark), isFalse);
    });

    test('is asked of a loose pattern too, because that is a fair thing to ask',
        () {
      final loose = ThemeFileService.rule('dark')!;
      expect(ThemeFileService.firstLineMatches('Adwaita-dark', loose), isTrue);
      expect(ThemeFileService.firstLineMatches('Adwaita', loose), isFalse);
    });

    test('answers no match where there is no rule to ask with', () {
      // Null is the rule being missing, which the caller holds separately as
      // "nothing said"; a bare ask is never an answer of its own.
      expect(ThemeFileService.firstLineMatches('dark', null), isFalse);
    });
  });

  group('the path a person types', () {
    final home =
        Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? '';

    test('names nothing when it says nothing', () {
      expect(ThemeFileService.namedFile(null), isNull);
      expect(ThemeFileService.namedFile(''), isNull);
      // The field holding a space is the field holding nothing.
      expect(ThemeFileService.namedFile('   '), isNull);
    });

    test('takes a ~ and a bare name from the home folder', () {
      // A path field that needs the home folder spelled out is a trap, and a
      // script's file lives in it more often than anywhere else.
      expect(ThemeFileService.namedFile('~/theme'), '$home/theme');
      expect(ThemeFileService.namedFile(r'$HOME/theme'), '$home/theme');
      expect(ThemeFileService.namedFile('theme'), '$home/theme');
      expect(ThemeFileService.namedFile('~'), home);
    });

    test('is taken as written when it is already absolute', () {
      expect(ThemeFileService.namedFile('/run/theme'), '/run/theme');
      expect(ThemeFileService.namedFile(r'C:\theme'), r'C:\theme');
    });
  });

  group('a file on disk', () {
    late Directory tempDir;
    late File file;
    const darkish = r'(?i)^dark$';

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('planetxt_theme_file_');
      file = File('${tempDir.path}/theme');
    });

    tearDown(() {
      ThemeFileService().stop();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    Future<void> read() =>
        ThemeFileService().prime(words: file.path, pattern: darkish);

    test('says matched when the line answers the pattern', () async {
      file.writeAsStringSync('dark\n');
      await read();
      expect(ThemeFileService().matched, isTrue);
    });

    test('says not matched when the line does not', () async {
      file.writeAsStringSync('Adwaita\n');
      await read();
      expect(ThemeFileService().matched, isFalse);
    });

    test('says nothing when it is gone, which is the ordinary machine',
        () async {
      await read();
      expect(ThemeFileService().matched, isNull);
      expect(ThemeFileService().silentAbout, ThemeFileSilence.noFile);
    });

    test('says nothing when the name holds a folder', () async {
      // The setting holds a path a person typed; a folder standing at that name
      // is no opinion, and must not be an exception on the beat either.
      Directory(file.path).createSync();
      await read();
      expect(ThemeFileService().matched, isNull);
    });

    test('says nothing without a pattern, however clear its line', () async {
      // Half a rule is not half an answer: with the pattern still missing the
      // file is not deciding anything, whatever a theme would have been made of
      // the line, and the switch on screen is still the one answering.
      file.writeAsStringSync('dark\n');
      await ThemeFileService().prime(words: file.path);
      expect(ThemeFileService().matched, isNull);
      expect(ThemeFileService().silentAbout, ThemeFileSilence.noPattern);
    });

    test('keeps the line it read, for the settings field to try against',
        () async {
      // Borrowed from the beat rather than read again: the field that asks has a
      // reading a second old at worst, which is the right age for a preview.
      file.writeAsStringSync('dark\n');
      await ThemeFileService().prime(words: file.path);
      expect(ThemeFileService().line, 'dark');

      // Where the file goes, so does its line: a preview built on a word that is
      // no longer there is a promise about a theme that cannot arrive.
      file.deleteSync();
      await ThemeFileService().askNow();
      expect(ThemeFileService().line, isNull);
    });

    test('follows the line while it is watched', () async {
      file.writeAsStringSync('dark\n');
      final heard = <bool?>[];
      await ThemeFileService().keepHearing(
          words: file.path, pattern: darkish, onMoved: heard.add);
      expect(ThemeFileService().matched, isTrue);
      // The first answer is what `prime` already gave, so a listener hears only
      // what moves from there.
      expect(heard, isEmpty);

      file.writeAsStringSync('light\n');
      await ThemeFileService().askNow();
      expect(heard, [false]);

      // The file going away is the file saying nothing, which is a move of its
      // own: a theme that stopped being ordered goes back to the switch, and a
      // listener that was not told would keep wearing the ordered one.
      file.deleteSync();
      await ThemeFileService().askNow();
      expect(heard, [false, null]);

      file.writeAsStringSync('dark\n');
      await ThemeFileService().askNow();
      expect(heard, [false, null, true]);
    });

    test('says nothing when the script writes the same line again', () async {
      // A theme script run on every wallpaper change rewrites `dark` over `dark`.
      // The stamp moves and the answer does not, and a listener woken for that
      // rebuilds every screen of the app for a colour that did not change.
      file.writeAsStringSync('dark\n');
      final heard = <bool?>[];
      await ThemeFileService().keepHearing(
          words: file.path, pattern: darkish, onMoved: heard.add);

      file.writeAsStringSync('dark\n');
      await ThemeFileService().askNow();
      expect(heard, isEmpty);
    });

    test('trusts its stamp, and so does not hear a line that leaves it alone',
        () async {
      // The cheap beat has a price, and it is worth knowing: a file whose words
      // changed with its size and its stamp both left where they were - a tool
      // that restores a timestamp, say - is a file that did not move. Nothing
      // else can tell a second of `stat` from a read of every file on it.
      file.writeAsStringSync('dark');
      final heard = <bool?>[];
      await ThemeFileService().keepHearing(
          words: file.path, pattern: darkish, onMoved: heard.add);
      final stamp = file.statSync().modified;

      file.writeAsStringSync('lite');
      file.setLastModifiedSync(stamp);
      await ThemeFileService().askNow();

      expect(heard, isEmpty);
      expect(ThemeFileService().matched, isTrue);
    });

    test('asks again under a new pattern, the old answer being worthless',
        () async {
      // The answer of a file is only ever as good as the rule it was read under,
      // so saving a pattern over a file nobody re-reads has to read it again -
      // the stamp is left alone here to prove the reading came from the rule.
      file.writeAsStringSync('dark\n');
      await ThemeFileService().prime(words: file.path);
      expect(ThemeFileService().matched, isNull);

      await ThemeFileService().keepHearing(
          words: file.path, pattern: darkish, onMoved: (_) {});
      expect(ThemeFileService().matched, isTrue);
    });

    test('keeps hearing on its own beat, without being asked', () async {
      // The one test that waits for the real timer, which is the whole point of
      // the feature: nobody tells the app the desktop went dark.
      file.writeAsStringSync('light\n');
      final heard = <bool?>[];
      await ThemeFileService().keepHearing(
          words: file.path, pattern: darkish, onMoved: heard.add);

      file.writeAsStringSync('dark\n');
      await Future<void>.delayed(const Duration(milliseconds: 2500));
      expect(heard, [true]);
    }, timeout: const Timeout(Duration(seconds: 20)));
  });
}
