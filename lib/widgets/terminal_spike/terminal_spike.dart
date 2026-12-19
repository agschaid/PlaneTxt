/// A page that holds a file open in a real editor, on a pseudo-terminal,
/// inside the app.
///
/// A spike, not a feature: it exists to be run on a Linux desktop so the one
/// question anyone can answer about it gets answered - whether keys arrive as
/// keys. Nothing here is wired to the app's own editor, and nothing the spike
/// learns has to survive: the file it opens is an ordinary file of the folder,
/// and the app hears about its being written the way it hears about any other
/// external writer, through the folder's monitor.
///
/// The implementation is chosen by what the platform has: a pseudo-terminal
/// needs `dart:io`, so a web build gets the stub beside this one and the
/// package that speaks to the kernel is never compiled into it.
library;

export 'terminal_spike_stub.dart'
    if (dart.library.io) 'terminal_spike_io.dart';
