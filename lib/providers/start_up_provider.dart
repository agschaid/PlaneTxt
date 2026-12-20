import 'package:flutter/foundation.dart';

/// What this start-up was asked to do, as one value rather than as a per-platform
/// string read wherever it happens to arrive.
///
/// The asking comes from the Quick Settings tile now, and a launcher shortcut or a
/// command-line argument is meant to be another value of this enum rather than
/// another mechanism: the reading differs per platform, the spending is one place.
enum StartUpRequest {
  /// Open the folders within reach, rather than the day the app normally lands on.
  notesShortcuts;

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

/// The one thing asked of this start-up, held until storage is open and spent
/// once.
///
/// Both halves matter. A request arrives before the files can be read, so
/// spending it on arrival opens a screen over an empty app; and spending it
/// again on the next resume - a window refocused, the phone unlocked - is how a
/// screen the person left turns up a second time. So whoever asks does not say
/// what to do about it, and whoever can act spends it.
class StartUpProvider extends ChangeNotifier {
  StartUpRequest? _request;

  StartUpRequest? get request => _request;

  /// Notes that [request] was asked. A later asking replaces an earlier one
  /// nobody spent: the last thing asked is the thing a person meant.
  void ask(StartUpRequest request) {
    if (_request == request) return;
    _request = request;
    notifyListeners();
  }

  /// Spend the asking: the one asking, or null where nobody asked.
  StartUpRequest? take() {
    final request = _request;
    _request = null;
    return request;
  }
}
