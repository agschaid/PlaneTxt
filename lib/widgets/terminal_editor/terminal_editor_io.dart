import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:pty2/pty2.dart';
import 'package:provider/provider.dart';
import 'package:xterm2/xterm.dart';

/// A machine that can start a process has a terminal to offer - but a phone has
/// no editor to hand a file to, whatever its folders look like to Dart. An
/// iPhone has no answer either, and is named beside Android so that adding a
/// platform here is a decision rather than an accident.
bool get terminalEditorAvailable => !Platform.isAndroid && !Platform.isIOS;

/// The folder of [store] as a path a program can be pointed at, or null where
/// there is none: Android's document tree is reached through a grant rather
/// than a path, and a file behind a URI is not a file an editor can open.
///
/// Nothing is answerable about a folder the app has not opened yet (`null`),
/// and this says nothing about whether an editor exists to be pointed: that is
/// [terminalEditorAvailable], and a caller needs both.
String? terminalRootOf(FileStore? store) =>
    store is IoFileStore ? store.root.path : null;

/// Whether this machine could run a program on one of the app's files at all: a
/// terminal to run it in, and a folder that is a folder.
///
/// Asked before anything is written to disk for a program that will never be
/// run. The switch that *wants* one is a separate question, because a want is
/// not a can: see [terminalPathOf] and the preference beside it.
bool get terminalEditorPossible =>
    terminalEditorAvailable && terminalRootOf(StorageService().store) != null;

/// The path [relPath] of the app's folders has for a program of the machine, or
/// null for "this file cannot be handed to one".
///
/// Two things have to be true: this machine can run a program at all
/// ([terminalEditorPossible]), and the file is one that can be pointed at -
/// which the Android document tree and a browser's storage cannot, having no
/// paths to name. Whether the person *wants* a program rather than the app's
/// editor is the preference's answer and stays with the caller: the same path
/// is the way in when it is asked for and the way out, offered beside the
/// app's editor, when it is not.
///
/// The question is answered in one place because three screens have to ask it
/// the same way: a day, a note and the pile open are each opened by someone who
/// might have wanted a program instead of the app's editor.
String? terminalPathOf(String relPath) {
  final root = terminalRootOf(StorageService().store);
  if (!terminalEditorPossible || root == null) return null;
  return p.join(root, relPath);
}

/// A program started on a pseudo-terminal: what to run, and what it is told
/// about the file on its way in.
class TerminalLaunch {
  /// The command line, as its author wrote it.
  final String command;

  /// The program to start and the arguments to start it with: a shell, and the
  /// command inside it. A command is worth running through a shell because
  /// that is where `$PLANETXT_FILE` gets filled in, quoting and all, and a
  /// person can write the line they would write in a terminal of their own.
  final String program;
  final List<String> arguments;
  final Map<String, String> environment;

  TerminalLaunch._(
      {required this.command,
      required this.program,
      required this.arguments,
      required this.environment});

  /// The command [command] opened on the file [file], with the environment the
  /// command is told the file with:
  ///
  ///  - `PLANETXT_FILE` - the file, by a path that means something to the
  ///    machine rather than to the app's folders;
  ///  - `PLANETXT_LINE` - the line to open on, `0` when nothing was asked for,
  ///    which every editor read as the top of the file;
  ///  - `PLANETXT_BACKGROUND` - `dark` or `light`, the colour of the page the
  ///    terminal is drawn on, which an editor needs for the colours of its
  ///    interface and its syntax;
  ///  - `PLANETXT_SWAPDIR` - a folder for the droppings a program leaves next
  ///    to an open file, which have no business in the folder of the days.
  ///
  /// Two other things are said here rather than left to be found out, and they
  /// are in the environment and not in the command for one reason: a program
  /// asks about its terminal during startup, before any command line has run,
  /// and a terminal drawn inside an app answers too late for a question asked
  /// that early. See [TerminalLaunch.notAsked].
  ///
  /// Nothing of the file's name is added to the command: where it goes is the
  /// command's business, and a person who wants two files in one window has
  /// the shell to say so with.
  factory TerminalLaunch(String command,
      {required String file,
      int? line,
      String background = 'dark',
      String? swapDir}) {
    final swap = swapDir ?? '${Directory.systemTemp.path}/planetxt-swap';
    // Made now, because a command that names a folder which is not there
    // either fails or makes it somewhere else, and the second is worse.
    Directory(swap).createSync(recursive: true);
    return TerminalLaunch._(
      command: command,
      program: '/bin/sh',
      arguments: ['-c', command],
      environment: {
        // Everything the app was started with, plus a terminal worth naming:
        // the package passes only a handful of variables through on its own,
        // and a program that cannot see XDG_CONFIG_HOME is a program without
        // the configuration its owner spent years on.
        ...Platform.environment,
        'TERM': 'xterm-256color',
        ...notAsked,
        'PLANETXT_FILE': file,
        'PLANETXT_LINE': '${line ?? 0}',
        'PLANETXT_BACKGROUND': background,
        // The trailing slash says "this folder, your own name for it", which
        // is how vim's `directory^=` reads it; without one, it is taken for a
        // name of the file itself.
        'PLANETXT_SWAPDIR': swap.endsWith(p.separator) ? swap : '$swap/',
      },
    );
  }

  /// What to say so that a program does not have to ask, measured from what
  /// this app's terminal cannot do: answer a question asked in the first
  /// milliseconds of its life.
  ///
  ///  - `NVIM_NOTTYFAST` is Neovim's own switch for a terminal that will not
  ///    answer in time, and the only one: its startup queries happen before
  ///    `--cmd`, so no command line, however written, can stop them. Leaving it
  ///    alone means a complaint in the buffer where the day is - measured, and
  ///    twice, since the first fix for it was to tell the editor the colour of
  ///    the page, which sets the colour and stops nothing.
  ///  - `COLORTERM` is the same problem's bill: that question is also how an
  ///    editor learns the terminal paints in true colour, so the answer is
  ///    given here rather than probed for. Which is true, not hopeful: this
  ///    terminal parses the 24-bit sequences.
  ///
  /// A program that reads neither - and most do not - is none the wiser.
  static const Map<String, String> notAsked = {
    'NVIM_NOTTYFAST': '1',
    'COLORTERM': 'truecolor',
  };
}

/// The page holding [path] open in a program of the person's own.
Widget terminalEditorPage({required String path, int? line}) =>
    _TerminalEditorPage(path: path, line: line);

class _TerminalEditorPage extends StatefulWidget {
  final String path;

  /// The line to open on, or null for the top of the file.
  final int? line;

  const _TerminalEditorPage({required this.path, this.line});

  @override
  State<_TerminalEditorPage> createState() => _TerminalEditorPageState();
}

class _TerminalEditorPageState extends State<_TerminalEditorPage> {
  /// The screen the program draws itself on: it knows nothing about the file,
  /// only what the program's escape sequences say about the cells of a grid.
  final Terminal _terminal = Terminal(maxLines: 2000);

  PseudoTerminal? _pty;
  bool _quitHandled = false;
  DateTime _started = DateTime.now();

  /// Why no program is running, or why it stopped being worth waiting for.
  String? _failure;

  @override
  void initState() {
    super.initState();
    // Not from here: a program lays itself out for the window it is shown in,
    // and the window is only as wide as it will be after the first frame.
    WidgetsBinding.instance.endOfFrame.then((_) {
      if (mounted) _start();
    });
  }

  void _start() {
    final l10n = context.l10n;
    final theme = context.read<ThemeProvider>();
    final command = theme.terminalCommand;
    if (command.trim().isEmpty) {
      setState(() => _failure = l10n.terminalNoCommand);
      return;
    }

    final launch = TerminalLaunch(command,
        file: widget.path, line: widget.line, background: _backgroundName);
    final PseudoTerminal pty;
    try {
      pty = PseudoTerminal.start(
        launch.program,
        launch.arguments,
        // Raw mode: the keys go to the program as they are typed, not buffered
        // a line at a time by the kernel, which no editor accepts.
        raw: true,
        environment: launch.environment,
      );
    } catch (e) {
      // A program that will not start is a sentence, not an exception thrown
      // past a page that was kind enough to open.
      setState(() => _failure = l10n.terminalDidNotStart(command, '$e'));
      return;
    }

    // Four wires, which is the whole of being a terminal.
    pty.out.listen(_terminal.write);
    _terminal.onOutput = _ptyOut;
    _terminal.onResize = _ptyResize;
    _started = DateTime.now();
    pty.exitCode.then(_programQuit);

    setState(() => _pty = pty);
  }

  void _ptyOut(String keys) => _pty?.write(keys);

  /// `dark` or `light`, from the page the terminal is drawn on. See
  /// [TerminalLaunch].
  String get _backgroundName =>
      Theme.of(context).colorScheme.surface.computeLuminance() < 0.5
          ? 'dark'
          : 'light';

  /// The program's own way out, asked of it: vim answers `:q` by closing the
  /// file when nothing is at stake and refusing when something is, which is
  /// its rule about losing work rather than one invented here. The `Esc` first
  /// is so that typing it while writing stays a keystroke and does not go into
  /// the text.
  ///
  /// A command that is not an editor has no use for it, and the page still
  /// closes when such a program exits.
  void _askToQuit() => _pty?.write('\x1b:q\r');

  void _ptyResize(int columns, int rows, int pixelWidth, int pixelHeight) {
    _pty?.resize(columns, rows,
        pixelWidth: pixelWidth, pixelHeight: pixelHeight);
  }

  /// The program is gone: it wrote the file on its way out, if it wrote it at
  /// all. The page closes and whoever opened it reads the file again.
  ///
  /// One exception: a program that died at once has usually died saying why,
  /// and the sentence is on the screen. Staying put keeps it readable instead
  /// of carrying it away with the page.
  void _programQuit(int code) {
    if (_quitHandled || !mounted) return;
    _quitHandled = true;
    if (DateTime.now().difference(_started) < const Duration(seconds: 2)) {
      setState(() => _failure = context.l10n.terminalEndedEarly);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _terminal.onOutput = null;
    _terminal.onResize = null;
    // Leaving by the arrow rather than by the program's own way out would
    // leave a program running behind a page that is gone.
    _pty?.kill();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // The program is dead, or never started: leaving is safe, and there is
    // nothing left to kill. Until then the way out is the program's own - see
    // [_askToQuit] - because a page that closes on an arrow kills the program
    // with it, and a killed vim leaves its swap file behind to tell the next
    // session that someone is in the file. `Navigator.pop`, which is how this
    // page closes when the program exits itself, is not stopped by this.
    final settled = _failure != null;
    return PopScope(
      canPop: settled,
      child: Scaffold(
        appBar: AppBar(
          // No implied arrow: it would be a dead thing here, for the reason
          // above.
          automaticallyImplyLeading: false,
          title: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.basename(widget.path)),
              Text(l10n.terminalEditorSubtitle,
                  style: theme.textTheme.bodySmall),
            ],
          ),
          actions: [
            if (settled)
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                tooltip: l10n.terminalClose,
              )
            else
              IconButton(
                onPressed: _askToQuit,
                icon: const Icon(Icons.logout),
                tooltip: l10n.terminalQuitTooltip,
              ),
          ],
        ),
        body: Column(
          children: [
            if (_failure != null)
              MaterialBanner(
                leading: const Icon(Icons.error_outline),
                content: Text(_failure!),
                actions: const [],
              ),
            Expanded(
              child: Container(
                // A terminal is read from edge to edge; the margin the app's
                // own pages keep would only make the program's lines wrap
                // somewhere the program did not choose.
                color: theme.colorScheme.surface,
                child: TerminalView(
                  _terminal,
                  autofocus: true,
                  // A desktop window with an editor in it: the on-screen
                  // keyboard has nothing to add and a lot of window to take.
                  hardwareKeyboardOnly: true,
                  theme: _wearing(theme),
                  textStyle: _letters(context.read<ThemeProvider>()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The letters the person asked for. They are read once, when the page is
  /// built, so a change in the settings reaches the next file opened rather
  /// than re-laying-out one half-edited.
  TerminalStyle _letters(ThemeProvider settings) =>
      // The family the person named, or the package's own monospace when they
      // named none - and its own list of fallbacks either way, which is what
      // draws the box lines of a status line and the letters no programming
      // font carries. Asking for the family from a plain TextStyle is how both
      // defaults are kept without copying the list from the package.
      TerminalStyle.fromTextStyle(TextStyle(
        fontFamily: settings.terminalFontFamily.isEmpty
            ? null
            : settings.terminalFontFamily,
        fontSize: settings.terminalFontSize,
      ));

  /// The app's own colours, so the program looks like a page of the app and not
  /// like a window dropped onto it.
  ///
  /// Only the canvas comes from the app. The sixteen colours a program may ask
  /// for stay the terminal package's, because an editor that colours its syntax
  /// has already chosen them, and the app's palette has no answer for them; a
  /// program drawing with true colour ignores these as well.
  TerminalTheme _wearing(ThemeData app) {
    final scheme = app.colorScheme;
    final ansi = TerminalThemes.defaultTheme;
    return TerminalTheme(
      cursor: scheme.primary,
      selection: scheme.primary.withAlpha(0x66),
      foreground: scheme.onSurface,
      background: scheme.surface,
      black: ansi.black,
      red: ansi.red,
      green: ansi.green,
      yellow: ansi.yellow,
      blue: ansi.blue,
      magenta: ansi.magenta,
      cyan: ansi.cyan,
      white: ansi.white,
      brightBlack: ansi.brightBlack,
      brightRed: ansi.brightRed,
      brightGreen: ansi.brightGreen,
      brightYellow: ansi.brightYellow,
      brightBlue: ansi.brightBlue,
      brightMagenta: ansi.brightMagenta,
      brightCyan: ansi.brightCyan,
      brightWhite: ansi.brightWhite,
      searchHitBackground: ansi.searchHitBackground,
      searchHitBackgroundCurrent: ansi.searchHitBackgroundCurrent,
      searchHitForeground: ansi.searchHitForeground,
    );
  }
}
