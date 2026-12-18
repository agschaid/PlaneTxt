import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:planetxt/utils/logger.dart';

/// Light or dark, heard from a file the person's own tooling writes.
///
/// Android and iOS answer `ThemeMode.system` themselves. The desktop embedders
/// do not: the Linux one asks neither GTK, nor a portal, nor a KConfig, so a
/// desktop settles on light and stays there while the desktop goes dark. A
/// person who changes their theme from their own script can tell the app the
/// same way they tell everything else, and a script that writes one word costs
/// it nothing.
///
/// Only the desktop hears a file, and only while the setting names one; where
/// none is named this service does nothing at all and the platform's own answer
/// stands.
///
/// ## Why its own beat, and not the storage folder's monitor
///
/// `FileMonitorService` works inside the storage root, through a file store
/// that cannot reach past it, and this file lives wherever the person puts it.
/// Worse, that monitor runs on native events for the days' folder, so on a
/// desktop - where events are available - it has no beat at all: a file outside
/// the folder it watches would be looked at once, at startup, and never again.
/// So this is a beat of its own, of one second, asking for one file by name.
///
/// Asking is a `stat`, which is what makes a second cheap. The words inside are
/// read only when that stamp moved, and the listener hears only when the
/// *answer* moved: a script that writes `dark` over `dark` on every wallpaper
/// change would otherwise rebuild every screen for a colour that did not move.
class ThemeFileService {
  static final ThemeFileService _instance = ThemeFileService._internal();
  factory ThemeFileService() => _instance;
  ThemeFileService._internal();

  /// How often the file is asked. One second is nothing to a desktop - one
  /// `stat` - and short enough that running the theme script and seeing the
  /// window follow feel like one event rather than two.
  static const Duration _beat = Duration(seconds: 1);

  /// The word that means dark. Nothing else does, which is the whole of the
  /// rule: an unreadable file, an empty one, or no file at that name is not an
  /// order to go dark, and a dark theme out of garbage would be a theme nobody
  /// asked for with no way to see why.
  static const String darkWord = 'dark';

  /// Whether this client can hear a file at all: a desktop, where the embedder
  /// has no answer of its own. Android and iOS know what their desktop is doing
  /// and are left alone - their switch already works, and a setting that can
  /// only be wrong there is not offered there.
  static bool get available => !Platform.isAndroid && !Platform.isIOS;

  Timer? _timer;
  String? _path;
  void Function(bool dark)? _onMoved;

  /// The stamp and size the word was last read at, so a file nobody touched is
  /// not read again; null while no file stands at that name.
  DateTime? _stamp;
  int? _size;

  /// Whether the file has been looked at since the path changed - which is how
  /// an absent file is known to be absent rather than merely unread so far.
  bool _unasked = true;
  bool _dark = false;

  /// The file being heard, or null for none.
  String? get path => _path;

  /// What the file said when it was last read. A file that is not there says
  /// light, which is what a desktop answers anyway.
  bool get isDark => _dark;

  /// What the first line of [text] means: [darkWord], with the spaces a hand
  /// leaves and the newline a shell's `>` leaves taken off it, and lower-cased
  /// so that `Dark` from a script means what it says. Only the first line is
  /// asked, so a script that appends a log of its own under the word is still
  /// saying that word.
  static bool darkIn(String text) {
    final first = text.split('\n').first.trim().toLowerCase();
    // A byte-order mark is not whitespace to Dart, though a person who saved
    // the file from an editor means it as nothing at all.
    return first.replaceAll('\uFEFF', '') == darkWord;
  }

  /// The file the words in the setting name: a leading `~` or `$HOME` stands
  /// for the home folder, because a path field that makes a person spell the
  /// home folder out is a trap, and anything still relative is taken from there
  /// too. Empty, or absent, names no file at all.
  static String? namedFile(String? words) {
    final typed = words?.trim() ?? '';
    if (typed.isEmpty) return null;
    final home = _home;
    var path = typed;
    if (path == '~' || path == r'$HOME') {
      path = home;
    } else if (path.startsWith('~/')) {
      path = home + path.substring(1);
    } else if (path.startsWith(r'$HOME/')) {
      path = home + path.substring(5);
    } else if (!_looksAbsolute(path)) {
      path = '$home/$path';
    }
    return path;
  }

  /// An absolute path on either a Unix or a Windows desktop; a drive letter is
  /// asked for because a bare `C:` is as much a home-relative mess as `theme`.
  static bool _looksAbsolute(String path) =>
      path.startsWith('/') || RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path);

  /// The home folder, for a field where a person writes `~/theme`.
  ///
  /// The environment rather than `path_provider`, because that answers with the
  /// documents folder on some platforms - which is not what anyone means by
  /// `~` - and the environment has the plain fact on every desktop. Where the
  /// machine will not say, the current folder stands, which keeps a relative
  /// path resolving somewhere rather than throwing.
  static String get _home {
    final said = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        '';
    final home = said.endsWith('/') ? said.substring(0, said.length - 1) : said;
    return home.isEmpty ? Directory.current.path : home;
  }

  /// Reads the file once and keeps the answer, without watching it. Awaited
  /// before the first frame, so that a dark desktop does not open light and
  /// correct itself a moment later: what a person sees in a fresh window is
  /// exactly what this feature is for.
  Future<void> prime(String? words) async {
    final file = namedFile(words);
    if (file == _path && !_unasked) return;
    _setPath(file);
    _dark = await _read();
    _unasked = false;
  }

  /// Keeps hearing the named file on a beat, telling [onMoved] every time the
  /// answer moves from light to dark or back. Nothing is said about the answer
  /// [prime] already gave, so a listener hears only changes.
  ///
  /// The first reading is awaited when none has happened, which is what lets a
  /// caller that never primed - a settings edit, a test - be true on return.
  Future<void> keepHearing(
      {required void Function(bool dark) onMoved, String? words}) async {
    _onMoved = onMoved;
    final file = namedFile(words);
    if (file != _path) _setPath(file);
    _timer?.cancel();
    if (_path == null) {
      _dark = false;
      _unasked = false;
      return;
    }
    if (_unasked) {
      _dark = await _read();
      _unasked = false;
    }
    _timer = Timer.periodic(_beat, (_) => _askAgain());
  }

  /// Stops hearing the file, keeping the last answer: a window that stops
  /// watching should not flicker into a theme of nobody's choosing.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _onMoved = null;
    _setPath(null);
    _dark = false;
  }

  void _setPath(String? file) {
    _path = file;
    _stamp = null;
    _size = null;
    _unasked = true;
  }

  /// Asks once, now, rather than when the beat next comes round - for a test,
  /// which has no business waiting a second per assertion.
  @visibleForTesting
  Future<void> askNow() => _askAgain();

  Future<void> _askAgain() async {
    final stat = await _stat();
    final moved = stat == null
        ? _stamp != null
        : _stamp == null ||
            !_stamp!.isAtSameMomentAs(stat.modified) ||
            _size != stat.size;
    if (!moved) return;
    final dark = await _read(stat);
    if (dark == _dark) return;
    _dark = dark;
    Log.i('🌗 ThemeFileService: The file now says ${dark ? 'dark' : 'light'}');
    _onMoved?.call(dark);
  }

  Future<FileStat?> _stat() async {
    final file = _path;
    if (file == null) return null;
    try {
      final stat = await File(file).stat();
      // Asking about a name that is not there is an answer rather than a
      // failure: a file that is gone is the ordinary state of a machine with no
      // theme script, and it says light.
      return stat.type == FileSystemEntityType.notFound ? null : stat;
    } catch (e) {
      // A name that cannot be asked about - a permission it does not have, a
      // folder where a file was meant - is no opinion either. Said at debug,
      // once a beat, which is where a person looking for it will be.
      Log.d('🌗 ThemeFileService: The file could not be asked about: $file',
          error: e);
      return null;
    }
  }

  /// The word inside, from a stamp already taken where one is at hand.
  Future<bool> _read([FileStat? known]) async {
    final stat = known ?? await _stat();
    final file = _path;
    if (stat == null || file == null) {
      _stamp = null;
      _size = null;
      return false;
    }
    _stamp = stat.modified;
    _size = stat.size;
    try {
      // Bytes rather than text, decoded tolerantly: a file caught half-written
      // is a word that does not match, which means light, rather than an
      // exception in the middle of the beat.
      final bytes = await File(file).readAsBytes();
      return darkIn(utf8.decode(bytes, allowMalformed: true));
    } catch (e) {
      Log.d('🌗 ThemeFileService: The file could not be read: $file', error: e);
      return false;
    }
  }
}
