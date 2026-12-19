/// Editing a file with the machine's own program, on a terminal drawn inside
/// the app, instead of with the app's editor.
///
/// The app becomes a terminal window: it feeds a program's output through a
/// screen model that understands escape sequences and sends the keyboard back
/// as bytes. Nothing here knows the grammar of the program — it hands over a
/// day, a note or the pile open, and the program writes the file when it is
/// told to, exactly as it would in a window of its own. The app hears about
/// that write the way it hears about any other external one, through the
/// folder's monitor, and its own editor is never open at the same time: one
/// writer of one file at a time.
///
/// What is run is a shell command of the person's choosing, with the file and
/// the line in its environment — see [terminalLaunch]. The implementation is
/// chosen by what the platform has: a pseudo-terminal needs `dart:io`, so a
/// web build compiles the stub beside this one and never sees the package that
/// speaks to the kernel.
library;

export 'terminal_editor_stub.dart'
    if (dart.library.io) 'terminal_editor_io.dart';
