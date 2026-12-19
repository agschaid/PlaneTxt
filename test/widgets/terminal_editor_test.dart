/// The terminal editor's arrangements, which hold without a terminal: which
/// files a program can be handed, what it is told about the file, and what the
/// settings remember.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/widgets/terminal_editor/terminal_editor_io.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A folder reached through a grant rather than a path, which is what Android
/// hands the app for a tree the person picked: real files, no path to name.
class _BehindAGrant extends Fake implements FileStore {}

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('planetxt-terminal');
    SharedPreferences.setMockInitialValues({});
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  group('handing a file to a program', () {
    test('the folder of the filesystem answers with its own path', () {
      StorageService().useStoreForTesting(IoFileStore(root), root);
      expect(terminalPathOf('dailies/20261219.md'),
          '${root.path}/dailies/20261219.md');
    });

    test('a document tree has no path to hand over', () {
      StorageService().useStoreForTesting(_BehindAGrant(), root);
      expect(terminalPathOf('dailies/20261219.md'), isNull,
          reason: 'an editor is given a path and nothing else');
    });
  });

  group('what the program is told', () {
    test('the file and the line arrive in its environment', () {
      final launch = TerminalLaunch('my-editor',
          file: '${root.path}/dailies/20261219.md',
          line: 42,
          background: 'light',
          swapDir: '${root.path}/swap');
      expect(launch.environment['PLANETXT_FILE'],
          '${root.path}/dailies/20261219.md');
      expect(launch.environment['PLANETXT_LINE'], '42');
      expect(launch.environment['PLANETXT_BACKGROUND'], 'light');
      // A folder the command can write in, with the slash that says "the
      // folder, your own name inside it".
      expect(launch.environment['PLANETXT_SWAPDIR'], '${root.path}/swap/');
      expect(Directory('${root.path}/swap').existsSync(), isTrue);
    });

    test('a file opened at its top is still told a line', () {
      // The contract is that the variable is always there: a command that has
      // to cope with its absence is a command that fails in a strange way.
      final launch = TerminalLaunch('my-editor',
          file: '${root.path}/note.md', swapDir: '${root.path}/swap');
      expect(launch.environment['PLANETXT_LINE'], '0');
    });

    test('a program is told not to ask about its terminal', () {
      // Measured twice, and got wrong in between: an editor asks about its
      // terminal during startup, before its command line has run, so no command
      // - however it is written - can stop the asking, and a terminal drawn
      // inside an app answers too late to be an answer. Which is why the
      // answers are in the environment rather than left to be probed for.
      final launch = TerminalLaunch('my-editor',
          file: '${root.path}/note.md', swapDir: '${root.path}/swap');
      expect(launch.environment['NVIM_NOTTYFAST'], '1',
          reason: "neovim's documented switch for a terminal that answers late");
      expect(launch.environment['COLORTERM'], 'truecolor',
          reason: 'what the same startup queries exist to find out');
      // The colour of the page is still said, because the editor needs it for
      // its own colours: the app knows it and the program cannot see it.
      expect(launch.environment['PLANETXT_BACKGROUND'], 'dark');
    });

    test('a terminal is named, and the machine is passed through', () {
      // An editor that cannot see XDG_CONFIG_HOME is an editor without the
      // configuration its owner spent years on.
      final launch = TerminalLaunch('my-editor',
          file: '${root.path}/note.md', swapDir: '${root.path}/swap');
      expect(launch.environment['TERM'], 'xterm-256color');
      expect(launch.environment['PATH'], Platform.environment['PATH']);
    });

    test('the command is run by a shell, so its dollars are filled in', () {
      final launch = TerminalLaunch(r'vim "$PLANETXT_FILE"',
          file: '/tmp/x.md', swapDir: '${root.path}/swap');
      expect(launch.program, '/bin/sh');
      expect(launch.arguments, ['-c', r'vim "$PLANETXT_FILE"']);
    });

    test('the command the app suggests configures nothing about the editor',
        () {
      // The app's editor wears the app's theme, and it is tempting to want the
      // same of the one on the terminal - which is exactly what `-u NONE` does,
      // and exactly what takes away the colourscheme someone spent an evening on
      // and the mappings they cannot type without. An editor they did not
      // configure is not the editor they came here for.
      final command = AppConstants.defaultTerminalCommand;
      for (final stripping in ['-u NONE', '--clean', '--nose', '-es']) {
        expect(command, isNot(contains(stripping)),
            reason: '$stripping starts the editor without its owner');
      }
    });

    test('the command the app suggests names the file and the line', () {
      // Written by hand into a constant, and worth reading once here: a typo in
      // a dollar sign would open every file at its top and blame the editor.
      final command = AppConstants.defaultTerminalCommand;
      expect(command, contains(r'"$PLANETXT_FILE"'));
      expect(command, contains(r'"+$PLANETXT_LINE"'));
      expect(command, contains(r'$PLANETXT_BACKGROUND'));
      expect(command, contains(r'$PLANETXT_SWAPDIR'));
    });
  });

  group('the settings', () {
    Future<ThemeProvider> settings(
        [Map<String, Object> values = const {}]) async {
      SharedPreferences.setMockInitialValues(values);
      SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
      return ThemeProvider();
    }

    test('a file opens in the app\'s own editor until asked otherwise',
        () async {
      final provider = await settings();
      expect(provider.editInTerminal, isFalse);
    });

    test('the asking is remembered, for the next start of the app', () async {
      final provider = await settings();
      await provider.setEditInTerminal(true);
      expect(SharedPrefsService.instance
          .getBool(AppConstants.editInTerminalKey), //
          isTrue);

      final again = await settings({AppConstants.editInTerminalKey: true});
      expect(again.editInTerminal, isTrue);
    });

    test('an empty command keeps the one the app suggests', () async {
      // Clearing the field is clearing a mistake, not asking for an app that
      // opens nothing.
      final provider = await settings();
      await provider.setTerminalCommand('   ');
      expect(provider.terminalCommand, AppConstants.defaultTerminalCommand);
    });

    test('a command the app suggested, stored by leaving the field, is not '
        'treated as a choice', () async {
      // The field writes what it holds when it is left, so everybody who opened
      // the settings has the then-current suggestion stored - including the one
      // that opened the editor without its owner's configuration.
      final again = await settings({
        AppConstants.terminalCommandKey:
            AppConstants.retiredTerminalCommands.single,
      });
      expect(again.terminalCommand, AppConstants.defaultTerminalCommand);
    });

    test('a command of someone\'s own is kept as they wrote it', () async {
      final provider = await settings();
      await provider.setTerminalCommand(r'emacs -nw "$PLANETXT_FILE"');
      final again = await settings({
        AppConstants.terminalCommandKey: 'emacs -nw "\$PLANETXT_FILE"',
      });
      expect(again.terminalCommand, 'emacs -nw "\$PLANETXT_FILE"');
    });

    test('the letters are remembered, and the family may be left empty',
        () async {
      final provider = await settings();
      expect(provider.terminalFontFamily, isEmpty);
      expect(provider.terminalFontSize,
          AppConstants.defaultTerminalFontSize);

      await provider.setTerminalFontFamily('JetBrains Mono');
      await provider.setTerminalFontSize(17);
      expect(SharedPrefsService.instance
              .getString(AppConstants.terminalFontFamilyKey), //
          'JetBrains Mono');

      final again = await settings({
        AppConstants.terminalFontFamilyKey: 'JetBrains Mono',
        AppConstants.terminalFontSizeKey: 17.0,
      });
      expect(again.terminalFontFamily, 'JetBrains Mono');
      expect(again.terminalFontSize, 17);
    });
  });
}
