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
/// same way they tell everything else, and a script that writes one line costs
/// it nothing.
///
/// Three things say the theme, and all three are needed: the file to look at,
/// the pattern its first line is matched against, and which theme a match
/// brings. Until the first two are there nothing is heard and the switch on
/// screen answers as it always did - half a rule is not a rule anyone guesses at.
///
/// ## What the file says
///
/// The answer has three states, because the third one is load-bearing. A file
/// that is there answers matched or not matched, and those two are the whole of
/// a theme: the match brings the trigger's theme and no match brings the other.
/// A file that is not there says nothing at all - which matters most the way
/// round nobody notices first. With the trigger on light, treating a missing
/// file as an answer would make it say dark, and a theme out of nothing there is
/// the thing this file was written to stop being possible.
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
/// *answer* moved: a script that writes the same word over itself on every
/// wallpaper change would otherwise rebuild every screen for a colour that did
/// not move.
class ThemeFileService {
  static final ThemeFileService _instance = ThemeFileService._internal();
  factory ThemeFileService() => _instance;
  ThemeFileService._internal();

  /// How often the file is asked. One second is nothing to a desktop - one
  /// `stat` - and short enough that running the theme script and seeing the
  /// window follow feel like one event rather than two.
  static const Duration _beat = Duration(seconds: 1);

  /// Whether hearing a file is allowed to keep a beat of its own: on, as it is
  /// wherever the app runs.
  ///
  /// Turned off by a test, whose clock is not a real clock: a periodic timer
  /// begun by a startup it cannot wait for outlives the test and is held against
  /// it as a failure, whatever the test was looking at. With beats off, the rule,
  /// the answer and the notice that the answer moved are all still there, and the
  /// answer is had by asking with [askNow] - which is what a test that wants an
  /// answer is doing in any case. The beat itself has tests of its own, which
  /// leave this alone and wait for the real thing.
  @visibleForTesting
  bool beatsAreWanted = true;

  /// Whether this client can hear a file at all: a desktop, where the embedder
  /// has no answer of its own. Android and iOS know what their desktop is doing
  /// and are left alone - their switch already works, and a setting that could
  /// only be wrong there is not offered there.
  static bool get available => !Platform.isAndroid && !Platform.isIOS;

  Timer? _timer;
  String? _path;
  String? _pattern;
  RegExp? _rule;
  void Function(bool? matched)? _onMoved;

  /// The stamp and size the answer was last read at, so a file nobody touched is
  /// not read again; null while no file stands at that name.
  DateTime? _stamp;
  int? _size;

  /// Whether the file has been looked at since the path or the pattern changed -
  /// which is how an absent file is known to be absent rather than merely
  /// unread so far.
  bool _unasked = true;
  bool? _matched;

  /// The file being heard, or null for none.
  String? get path => _path;

  /// What the file said when it was last read: whether its first line matched,
  /// or null for nothing said - no file at that name, a file that could not be
  /// read, or a rule that is not there to match with.
  bool? get matched => _matched;

  /// The expression a pattern's words make, or null where there are none or
  /// they do not compile. Null is no answer rather than an answer of no, which
  /// is what keeps a half-set rule from deciding a theme.
  ///
  /// A `(?i)` at the front is turned into the setting it means, because Dart's
  /// engine has no inline flags and `(?i)dark` is the first thing everyone
  /// writes when case should not matter. Anywhere else in the pattern it is not
  /// a flag and stays a broken pattern, which is what the field says.
  static RegExp? rule(String? words) {
    final said = words?.trim() ?? '';
    if (said.isEmpty) return null;
    final caseFree = said.startsWith('(?i)');
    try {
      return RegExp(caseFree ? said.substring(4) : said,
          caseSensitive: !caseFree);
    } on FormatException {
      // Said at debug and answered with silence: the settings dialog is where
      // a broken pattern is caught, while it is being typed, and a machine that
      // has one anyway should keep the person's own switch rather than fight it.
      Log.d('🌗 ThemeFileService: Not a regular expression: $said');
      return null;
    }
  }

  /// Whether [text]'s first line holds [rule]: the spaces a hand leaves and the
  /// newline a shell's `>` taken off it, and its case exactly as written.
  ///
  /// The case is left alone on purpose. Folding the line to lower case before
  /// asking a person's own expression would make `^Dark$` a pattern that can
  /// never match anything, and `(?i)` is what that expression already has for it.
  static bool firstLineMatches(String text, RegExp? pattern) {
    if (pattern == null) return false;
    final first = text.split('\n').first.trim();
    return pattern.hasMatch(first);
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
  Future<void> prime({String? words, String? pattern}) async {
    if (!_mindWhat(file: namedFile(words), pattern: pattern)) return;
    _matched = await _read();
    _unasked = false;
  }

  /// Keeps hearing the named file on a beat, telling [onMoved] every time the
  /// answer moves - to matched, to not matched, or to nothing said at all.
  /// Nothing is said about the answer [prime] already gave, so a listener hears
  /// only changes.
  ///
  /// The first reading is awaited when none has happened, which is what lets a
  /// caller that never primed - a settings edit, a test - be true on return.
  Future<void> keepHearing({
    required void Function(bool? matched) onMoved,
    String? words,
    String? pattern,
  }) async {
    _onMoved = onMoved;
    _mindWhat(file: namedFile(words), pattern: pattern);
    _timer?.cancel();
    if (_path == null) {
      _matched = null;
      _unasked = false;
      return;
    }
    // The beat is restarted whether or not anything moved: a caller coming back
    // with the same words - the trigger changed, which the service is not told
    // about - still needs a beat, since the one it had was just cancelled.
    if (_unasked) {
      _matched = await _read();
      _unasked = false;
    }
    if (beatsAreWanted) _timer = Timer.periodic(_beat, (_) => _askAgain());
  }

  /// Stops hearing the file and forgets what it said: where no rule is named
  /// there is no answer from one, and the switch on screen is what answers then.
  void stop() {
    stopTheBeat();
    _onMoved = null;
    _mindWhat(file: null, pattern: null);
    _matched = null;
    // The answer is gone, so so is the right to skip the first reading: a rule
    // named again after a stop is asked about from the beginning rather than
    // trusted to an answer this call just threw away.
    _unasked = true;
  }

  /// Cancels the beat and keeps everything else, including the answer. For a
  /// test, whose fake clock is holding the timer: what is being looked at is the
  /// rule and its answer, not the clock, and a test that leaves a beat running
  /// is a test that fails for a timer it never asked about.
  @visibleForTesting
  void stopTheBeat() {
    _timer?.cancel();
    _timer = null;
  }

  /// Takes the file and the pattern to hear, saying whether either moved - and
  /// clearing the stamp when it did, since the answer of a file is only ever as
  /// good as the rule it was read under.
  bool _mindWhat({String? file, String? pattern}) {
    final moved = file != _path || pattern != _pattern;
    _path = file;
    _pattern = pattern;
    _rule = rule(pattern);
    if (moved) {
      _stamp = null;
      _size = null;
      _unasked = true;
    }
    return moved;
  }

  /// The first line of [file] as it stands this moment, trimmed, and null where
  /// there is nothing to try - no file standing at that name, or none readable.
  ///
  /// For the pattern field to try itself against: what a person is choosing a
  /// pattern for is whether the window goes dark, and that cannot be seen in the
  /// pattern alone. Asked of the file the field holds rather than borrowed from
  /// the beat, because the field is where a file is being *chosen* - the beat is
  /// hearing some other name until the rule is saved, and a preview of the wrong
  /// file is worse than none.
  ///
  /// Read on the spot rather than awaited, and at most a page of it: a preview
  /// that arrives a frame after the field is a flicker rather than an answer, one
  /// line is what is being asked about and not the file, and a settings dialog
  /// that waited on a mount nobody can reach would look like a hung app. This is
  /// not the beat, which stays a `stat` and an async read once a second forever;
  /// this is a person typing a name into a box.
  static String? firstLine(String? file) {
    final name = file;
    if (name == null) return null;
    RandomAccessFile? handle;
    try {
      handle = File(name).openSync();
      final said = utf8.decode(handle.readSync(pageOfWords), allowMalformed: true);
      return said.split('\n').first.trim();
    } catch (e) {
      // Nothing to try, said at debug: the dialog is where a person is choosing
      // this name and will see for themselves whether a line appears.
      Log.d('🌗 ThemeFileService: The line could not be tried: $name', error: e);
      return null;
    } finally {
      handle?.closeSync();
    }
  }

  /// How much of a file [firstLine] looks at: a theme script's line, with room
  /// to spare, rather than a file somebody meant for something else.
  @visibleForTesting
  static const int pageOfWords = 4096;

  /// Why the file is not deciding the theme, for the settings row to say rather
  /// than leave a person to work it out. Null while the file has the theme, and
  /// while a rule written a moment ago has not been read yet - a rule waiting on
  /// its first reading is not a rule with a hole in it, and a warning that
  /// appears for a few milliseconds after every Save is a warning nobody believes.
  ThemeFileSilence? get silentAbout {
    if (_matched != null) return null;
    // The rule is named first: with nothing to match against, a file that is not
    // there either is a person who has only got as far as the first field.
    if (_rule == null) return ThemeFileSilence.noPattern;
    // Then only what is known: the stamp is empty both for a file that is not
    // there and for one nobody has looked at yet, and the second is not a hole
    // in anybody's rule.
    return (!_unasked && _path != null && _stamp == null)
        ? ThemeFileSilence.noFile
        : null;
  }

  /// Asks once, now, rather than when the beat next comes round - for a test,
  /// which has no business waiting a second per assertion.
  @visibleForTesting
  Future<void> askNow() => _askAgain();

  Future<void> _askAgain() async {
    if (_path == null) return;
    final stat = await _stat();
    final moved = stat == null
        ? _stamp != null
        : _stamp == null ||
            !_stamp!.isAtSameMomentAs(stat.modified) ||
            _size != stat.size;
    if (!moved) return;
    final matched = await _read(stat);
    if (matched == _matched) return;
    _matched = matched;
    Log.i('🌗 ThemeFileService: The file now says '
        '${matched == null ? 'nothing' : (matched ? 'match' : 'no match')}');
    _onMoved?.call(matched);
  }

  Future<FileStat?> _stat() async {
    final file = _path;
    if (file == null) return null;
    try {
      final stat = await File(file).stat();
      // Asking about a name that is not there is an answer rather than a
      // failure - the answer being that this machine has no theme script.
      return stat.type == FileSystemEntityType.notFound ? null : stat;
    } catch (e) {
      // A name that cannot be asked about - a permission it does not have - is
      // no opinion either. Said at debug, once a beat, which is where a person
      // looking for it will be.
      Log.d('🌗 ThemeFileService: The file could not be asked about: $file',
          error: e);
      return null;
    }
  }

  /// The answer, from a stamp already taken where one is at hand. Null is the
  /// file having nothing to say: not there, not readable, or no rule to read it
  /// under - none of which is an answer a theme should be built on.
  Future<bool?> _read([FileStat? known]) async {
    final stat = known ?? await _stat();
    final file = _path;
    if (stat == null || file == null) {
      _stamp = null;
      _size = null;
      return null;
    }
    if (_rule == null) {
      // There, and nothing to ask it. The stamp is kept, so a file is not read
      // again every second while the pattern is still missing.
      _stamp = stat.modified;
      _size = stat.size;
      return null;
    }
    _stamp = stat.modified;
    _size = stat.size;
    try {
      // Bytes rather than text, decoded tolerantly: a file caught half-written
      // is a line that does not match, which is an answer of its own, rather
      // than an exception in the middle of the beat.
      final bytes = await File(file).readAsBytes();
      return firstLineMatches(utf8.decode(bytes, allowMalformed: true), _rule);
    } catch (e) {
      Log.d('🌗 ThemeFileService: The file could not be read: $file', error: e);
      return null;
    }
  }
}

/// Why a named theme file is not deciding the theme, which the settings row
/// says out loud: a rule that decides nothing because a field is empty is far
/// too quiet to find, and a person who has filled one field of two will not
/// guess which one the app is waiting for.
enum ThemeFileSilence {
  /// Nothing to match with: the pattern is empty, or it does not compile.
  noPattern,

  /// Nothing stands at the name the person gave, so there is no line to match.
  noFile,
}
