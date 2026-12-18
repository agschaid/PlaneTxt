import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/services/theme_file_service.dart';

/// The word rule and the beat of the file that says light or dark on a desktop
/// that cannot hear its own. The word is the whole contract a theme script has
/// with the app, so most of what is worth holding is what does *not* mean dark.
void main() {
  group('the first line’s word', () {
    test('is dark in the shapes a script and a hand leave it in', () {
      expect(ThemeFileService.darkIn('dark'), isTrue);
      // What `echo dark > file` really leaves: the word and a newline.
      expect(ThemeFileService.darkIn('dark\n'), isTrue);
      // A Windows tool's pair, and the spaces a person indents by.
      expect(ThemeFileService.darkIn('  dark\r\n'), isTrue);
      expect(ThemeFileService.darkIn('DARK'), isTrue);
      // An editor's byte-order mark is not whitespace to Dart, and is not meant
      // to be a word either.
      expect(ThemeFileService.darkIn('\uFEFFdark\n'), isTrue);
    });

    test('is not dark when it is anything else, which is the safe half', () {
      expect(ThemeFileService.darkIn('light'), isFalse);
      // An empty file, and a file caught half-written by the beat.
      expect(ThemeFileService.darkIn(''), isFalse);
      expect(ThemeFileService.darkIn('dar'), isFalse);
      // A word with the word in it, and a comment standing where the word
      // should: neither is an order to go dark.
      expect(ThemeFileService.darkIn('darkish'), isFalse);
      expect(ThemeFileService.darkIn('# dark'), isFalse);
      expect(ThemeFileService.darkIn('some words\ndark\n'), isFalse);
      expect(ThemeFileService.darkIn('   \n'), isFalse);
    });
  });

  group('the path a person types', () {
    final home = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        '';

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

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('planetxt_theme_file_');
      file = File('${tempDir.path}/theme');
    });

    tearDown(() => ThemeFileService().stop());

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    Future<void> read() => ThemeFileService().prime(file.path);

    test('says dark when the word is there', () async {
      file.writeAsStringSync('dark\n');
      await read();
      expect(ThemeFileService().isDark, isTrue);
    });

    test('says light when it is gone, which is the ordinary machine', () async {
      await read();
      expect(ThemeFileService().isDark, isFalse);
    });

    test('says light when the name holds a folder', () async {
      // The setting holds a path a person typed; a folder standing at that name
      // is no opinion, and must not be an exception on the beat either.
      Directory(file.path).createSync();
      await read();
      expect(ThemeFileService().isDark, isFalse);
    });

    test('follows the word while it is watched', () async {
      file.writeAsStringSync('dark\n');
      final heard = <bool>[];
      await ThemeFileService().keepHearing(
          words: file.path, onMoved: heard.add);
      expect(ThemeFileService().isDark, isTrue);
      // The first answer is what `prime` already told, so a listener hears only
      // what moves from there.
      expect(heard, isEmpty);

      file.writeAsStringSync('light\n');
      await ThemeFileService().askNow();
      expect(heard, [false]);
      expect(ThemeFileService().isDark, isFalse);

      // The file going away is light, which is the answer it was already
      // giving: heard once as a move, and not twice as the disappearance too.
      file.deleteSync();
      await ThemeFileService().askNow();
      expect(heard, [false]);

      file.writeAsStringSync('dark\n');
      await ThemeFileService().askNow();
      expect(heard, [false, true]);
    });

    test('says nothing when the script writes the same word again', () async {
      // A theme script run on every wallpaper change rewrites `dark` over
      // `dark`. The stamp moves and the words do not, and a listener woken for
      // that rebuilds every screen of the app for a colour that did not change.
      file.writeAsStringSync('dark\n');
      final heard = <bool>[];
      await ThemeFileService().keepHearing(
          words: file.path, onMoved: heard.add);

      file.writeAsStringSync('dark\n');
      await ThemeFileService().askNow();
      expect(heard, isEmpty);
    });

    test('trusts its stamp, and so does not hear words that leave it alone',
        () async {
      // The cheap beat has a price, and it is worth knowing: a file whose words
      // changed with its size and its stamp both left where they were - a tool
      // that restores a timestamp, say - is a file that did not move. Nothing
      // else can tell a second of `stat` from a read of every file on it.
      file.writeAsStringSync('dark');
      final heard = <bool>[];
      await ThemeFileService().keepHearing(
          words: file.path, onMoved: heard.add);
      final stamp = file.statSync().modified;

      file.writeAsStringSync('lite');
      file.setLastModifiedSync(stamp);
      await ThemeFileService().askNow();

      expect(heard, isEmpty);
      expect(ThemeFileService().isDark, isTrue);
    });

    test('keeps hearing on its own beat, without being asked', () async {
      // The one test that waits for the real timer, which is the whole point of
      // the feature: nobody tells the app the desktop went dark.
      file.writeAsStringSync('light\n');
      final heard = <bool>[];
      await ThemeFileService().keepHearing(
          words: file.path, onMoved: heard.add);

      file.writeAsStringSync('dark\n');
      await Future<void>.delayed(const Duration(milliseconds: 2500));
      expect(heard, [true]);
    }, timeout: const Timeout(Duration(seconds: 20)));
  });
}
