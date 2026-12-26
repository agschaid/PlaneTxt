import 'package:flutter/foundation.dart';

import 'package:planetxt/services/desktop_start_up_service.dart';
import 'package:planetxt/services/intent_handler_service.dart';

/// What this start-up was asked to do, as one value rather than as a per-platform
/// string read wherever it happens to arrive.
///
/// The asking comes from the Quick Settings tile now, and a launcher shortcut or a
/// command-line argument is meant to be another value of this enum rather than
/// another mechanism: the reading differs per platform, the spending is one place.
enum StartUpRequest {
  /// Open the folders within reach, rather than the day the app normally lands on.
  notesShortcuts,

  /// The notes, with the cursor already in the field that searches and creates.
  note,

  /// Today's quick add, open on the logs chapter.
  addLog,

  /// Today's quick add, open on the todos chapter.
  addTodo,

  /// The pile's own capture dialogue, open.
  addBacklog;

  /// A request read from a platform's words - an intent extra, an argument.
  /// Anything the app does not know is nobody having asked for anything, which
  /// is a null rather than an error: a stale launcher shortcut on a phone should
  /// not spoil the start-up it arrived with.
  static StartUpRequest? named(String? stored) {
    for (final request in StartUpRequest.values) {
      if (request.name == stored) return request;
    }
    return null;
  }
}

/// The one thing asked of this start-up, held until someone can act on it and
/// spent once.
///
/// Both halves matter. A request can arrive before the files can be read, so
/// spending it on arrival opens a screen over an empty app; and spending it again
/// on the next resume - a window refocused, the phone unlocked - is how a screen
/// the person left turns up a second time. So whoever asks does not say what to do
/// about it, and whoever can act spends it.
///
/// It listens to the platforms as well as asks them, because the asking that
/// matters most arrives while the app is already open: a tile tapped over a window
/// that is already there, a command typed on another desktop. See
/// [IntentHandlerService.answerStartUpAsks] and
/// [DesktopStartUpService.answerStartUpAsks].
class StartUpProvider extends ChangeNotifier {
  StartUpRequest? _request;
  bool _disposed = false;

  StartUpProvider() {
    IntentHandlerService.answerStartUpAsks(refresh);
    // The desktop's asking is listened for rather than fetched, so it needs nobody
    // to come round for it: a command typed while this app is open is heard at the
    // moment it is typed.
    DesktopStartUpService.answerStartUpAsks(this);
    // Whatever arrived on the way here: the tile was tapped, or a shortcut asked,
    // before this existed to be told.
    refresh();
  }

  StartUpRequest? get request => _request;

  /// Take note of a request that did not come over the rail from Android - from a
  /// desktop's command line, or from a test standing in for the tile. Both say the
  /// same word: `--add-log-ui` and a shortcut's `<extra>` are one asking at two
  /// doors, and which door it came by is nobody's business but the app's.
  ///
  /// A later asking replaces an earlier one nobody spent: the last thing asked is
  /// the thing a person meant.
  void ask(StartUpRequest request) {
    if (_request == request) return;
    _request = request;
    notifyListeners();
  }

  /// Ask Android again and keep what it answers.
  ///
  /// Safe to ask at any time and as often as anyone likes: Android gives a request
  /// to the first asking and to nobody after that.
  Future<void> refresh() async {
    final request = await IntentHandlerService.fetchStartUpRequest();
    // A telling from Android can be in the air when the app goes away, and a
    // notification issued to a disposed notifier is a crash, not a message.
    if (request == null || _request == request || _disposed) return;
    _request = request;
    notifyListeners();
  }

  /// Spend the asking: the one asking, or null where nobody asked.
  StartUpRequest? take() {
    final request = _request;
    _request = null;
    return request;
  }

  @override
  void dispose() {
    _disposed = true;
    IntentHandlerService.stopAnsweringStartUpAsks();
    DesktopStartUpService.stopAnsweringStartUpAsks();
    super.dispose();
  }
}
