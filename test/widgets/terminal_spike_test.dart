/// The two halves of the terminal spike that hold true without a terminal:
/// which folders a program can be pointed at, and what the switch remembers.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/file_store/file_store.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
// The io side directly: this is about what a real machine does, and the stub
// beside it has nothing to answer.
import 'package:planetxt/widgets/terminal_spike/terminal_spike_io.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A folder reached through a grant rather than a path, which is what Android
/// hands the app for a tree the person picked: real files, no path to name.
class _BehindAGrant extends Fake implements FileStore {}

void main() {
  group('pointing a program at the folder', () {
    test('a folder of the filesystem answers with its own path', () {
      final store = IoFileStore(Directory('/tmp/opencode/spike/dailies'));
      expect(terminalRootOf(store), '/tmp/opencode/spike/dailies');
    });

    test('a document tree has no path to hand over', () {
      expect(terminalRootOf(_BehindAGrant()), isNull,
          reason: 'an editor is given a path and nothing else');
    });

    test('a folder the app has not opened answers nothing', () {
      expect(terminalRootOf(null), isNull);
    });
  });

  group('what the editor is told', () {
    test('the colour of the page is said, not left to be asked', () {
      // A vim whose 'background' was never set queries the terminal for it and
      // writes E1568 into the buffer when the answer is not there in time, so
      // the app says what its own page is coloured as.
      expect(
          editorArguments('vim', '/dailies/20261219.md', background: 'dark'),
          containsAllInOrder(['--cmd', 'set background=dark']));
    });

    test('nothing is said when the colour is not known', () {
      final arguments = editorArguments('vim', '/dailies/20261219.md');
      expect(arguments, isNot(contains('set background=dark')));
      expect(arguments.last, '/dailies/20261219.md');
    });

    test('an editor that is not vim gets the file and nothing else', () {
      // The one convention every editor on a Unix knows; the rest of these
      // arguments are conversations with vim.
      expect(editorArguments('emacs', '/dailies/20261219.md'),
        ['/dailies/20261219.md']);
    });
  });

  group('the switch that replaces the app\'s editor', () {
    Future<ThemeProvider> settings(
        [Map<String, Object> values = const {}]) async {
      SharedPreferences.setMockInitialValues(values);
      SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
      return ThemeProvider();
    }

    test('a day opens in the app\'s own editor until asked otherwise',
        () async {
      final provider = await settings();
      expect(provider.editDayInTerminal, isFalse);
    });

    test('the asking is remembered, for the next start of the app', () async {
      final provider = await settings();
      await provider.setEditDayInTerminal(true);
      expect(SharedPrefsService.instance
          .getBool(AppConstants.editDayInTerminalKey), //
          isTrue);

      final again = await settings({
        AppConstants.editDayInTerminalKey: true,
      });
      expect(again.editDayInTerminal, isTrue);
    });
  });
}
