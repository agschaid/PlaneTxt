import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:planetxt/services/file_store/file_store.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:pty2/pty2.dart';
import 'package:xterm2/xterm.dart';

/// A machine that can start a process has a terminal to offer - but a phone
/// has no editor to hand a file to, whatever its folders look like to Dart. An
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

/// The page holding [path] open in the person's own editor.
Widget terminalEditorPage({required String path}) =>
    _TerminalEditorPage(path: path);

class _TerminalEditorPage extends StatefulWidget {
  final String path;

  const _TerminalEditorPage({required this.path});

  @override
  State<_TerminalEditorPage> createState() => _TerminalEditorPageState();
}

class _TerminalEditorPageState extends State<_TerminalEditorPage> {
  /// The screen the editor draws itself on: it knows nothing about the file,
  /// only what the editor's escape sequences say about the cells of a grid.
  final Terminal _terminal = Terminal(maxLines: 2000);

  PseudoTerminal? _pty;
  bool _quitHandled = false;

  /// Why no editor is running, for the rare case there is no editor to run.
  String? _failure;

  @override
  void initState() {
    super.initState();
    // Not from here: the editor lays itself out for the window it is shown in,
    // and the window is only as wide as it will be after the first frame.
    WidgetsBinding.instance.endOfFrame.then((_) {
      if (mounted) _start();
    });
  }

  void _start() {
    final program = Platform.environment['VISUAL'] ??
        Platform.environment['EDITOR'] ??
        'vim';

    final PseudoTerminal pty;
    try {
      pty = PseudoTerminal.start(
        program,
        editorArguments(program, widget.path, background: _backgroundName),
        // Raw mode: the keys go to the editor as they are typed, not buffered a
        // line at a time by the kernel, which is not a thing an editor accepts.
        raw: true,
        environment: {
          // Everything the app was started with, plus a terminal worth naming.
          // The package passes only a handful of variables through on its own,
          // and an editor that cannot see XDG_CONFIG_HOME is an editor without
          // the configuration its user spent years on.
          ...Platform.environment,
          'TERM': 'xterm-256color',
        },
      );
    } catch (e) {
      // An editor that is not installed is a sentence, not an exception
      // thrown past a page that was kind enough to open.
      setState(() => _failure = '$program did not start:\n$e');
      return;
    }

    // Four wires, which is the whole of being a terminal.
    pty.out.listen(_terminal.write);
    _terminal.onOutput = _ptyOut;
    _terminal.onResize = _ptyResize;
    pty.exitCode.then(_editorQuit);

    setState(() => _pty = pty);
  }

  void _ptyOut(String keys) => _pty?.write(keys);

  /// `dark` or `light`, from the page the terminal is drawn on: the answer vim
  /// would otherwise ask the terminal for. See [editorArguments].
  String get _backgroundName =>
      Theme.of(context).colorScheme.surface.computeLuminance() < 0.5
          ? 'dark'
          : 'light';

  /// The editor's own way out, asked of the editor: `:q` closes the file when
  /// nothing is at stake and refuses when something is, which is the editor's
  /// rule rather than one invented here. The `Esc` first is so that typing it
  /// in insert mode stays a keystroke and does not go into the text.
  void _askEditorToQuit() => _pty?.write('\x1b:q\r');

  void _ptyResize(int columns, int rows, int pixelWidth, int pixelHeight) {
    _pty?.resize(columns, rows,
        pixelWidth: pixelWidth, pixelHeight: pixelHeight);
  }

  /// The editor is gone: it wrote the file on its way out, if it wrote it at
  /// all. The page closes and whoever opened it reads the file again.
  void _editorQuit(int code) {
    if (_quitHandled || !mounted) return;
    _quitHandled = true;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _terminal.onOutput = null;
    _terminal.onResize = null;
    // Leaving by the back button rather than by `:q` leaves an editor running
    // behind a page that is gone.
    _pty?.kill();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      // The way out is the editor's own. A page that closes on an arrow kills
      // the editor with it, and a killed vim leaves its swap file behind to
      // tell the next session that someone is in the file - which is how one
      // quiet afternoon of looking at a day ends with E325 and a puzzle.
      // `Navigator.pop`, which is how this page closes when the editor exits
      // itself, is not stopped by this.
      canPop: _failure != null,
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
              // Debug-only wording: a spike is not translated.
              Text(
                'the spike: how do the keys feel?',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            if (_failure != null)
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                tooltip: 'Close',
              )
            else
              IconButton(
                onPressed: _askEditorToQuit,
                icon: const Icon(Icons.logout),
                // Debug-only wording: the spike is not translated.
                tooltip: 'Ask the editor to close; it refuses while there are '
                    'unsaved changes, which is its rule, not this app\'s',
              ),
          ],
        ),
        body: _failure != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_failure!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge),
                ),
              )
            : TerminalView(
                _terminal,
                autofocus: true,
                // A desktop window with an editor in it: the on-screen keyboard
                // has nothing to add and a lot of window to take.
                hardwareKeyboardOnly: true,
                theme: _wearing(theme),
                textStyle: const TerminalStyle(fontSize: 14),
              ),
      ),
    );
  }

  /// The app's own colours, so the editor looks like a page of the app and not
  /// like a window dropped onto it: what is being judged here is the keys, and
  /// a black rectangle would be judged instead.
  ///
  /// Only the canvas comes from the app. The sixteen colours a program may ask
  /// for stay the terminal package's, because an editor that colours its
  /// syntax has already chosen them, and the app's palette has no answer for
  /// them; a program drawing with true colour ignores these as well.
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

/// The editor's arguments: the file, its droppings elsewhere, and the colour
/// of the page it is being drawn on.
///
/// A swap file is a stranger in the folder of the days, which a person reads
/// and other programs write to, so vim and neovim are asked to keep them in
/// [swapDir] - the temporary directory unless somewhere else is named, which
/// the probe names so it can check the folder stayed clean.
///
/// [background] is said rather than asked, which is the difference between a
/// day that opens quietly and one that opens with E1568: a recent vim whose
/// `background` was never set queries the terminal for it, and says so in the
/// buffer when the answer is not there fast enough. The app knows the colour
/// of the page it has drawn the terminal on, so there is no reason to make the
/// editor guess. Every other program gets the file and nothing else, which is
/// the one convention a Unix editor cannot miss.
List<String> editorArguments(String program, String path,
    {String? swapDir, String? background}) {
  switch (p.basename(program)) {
    case 'vim' || 'nvim':
      var swap = swapDir ?? '${Directory.systemTemp.path}/planetxt-swap';
      if (!swap.endsWith(p.separator)) swap = '$swap${p.separator}';
      Directory(swap).createSync(recursive: true);
      return [
        // The trailing slash is what says "this folder, the editor's own name":
        // without it vim reads it as a name for the swap file itself.
        '--cmd', 'set directory^=$swap',
        if (background != null) ...['--cmd', 'set background=$background'],
        path,
      ];
    default:
      return [path];
  }
}
