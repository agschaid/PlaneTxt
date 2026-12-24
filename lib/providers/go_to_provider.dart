import 'package:flutter/foundation.dart';

import 'package:planetxt/providers/start_up_provider.dart';

/// The one thing the app was asked to go and do, once it is on the screen that
/// can do it.
///
/// This is the second half of the rail, not a second rail: a start-up asking
/// arrives over Android and is held by [StartUpProvider] until the files have
/// been read, and [MainScreen] spends it there - it is the screen that owns the
/// tabs, so it is the screen that can put the person on one. What it cannot do
/// is the rest, because the rest belongs to a screen three levels below it:
/// which field takes the cursor, which dialogue a tab opens when it is asked to
/// capture a thing. So the asking is put here for that screen to spend, and one
/// asking is spent twice - once by the tab bar, once by the field.
///
/// Spend-once matters here as much as it does above: a start-up asked of a
/// resumed app is the same asking as the one that started it, and a quick-add
/// dialogue that turns up a second time after the person has dismissed it is
/// worse than a dialogue that never came.
///
/// The values are [StartUpRequest]'s rather than a list of their own: a verb
/// asked of a start-up and a verb asked inside the app are one verb, and two
/// enums would be two lists to keep agreeing.
class GoToProvider extends ChangeNotifier {
  StartUpRequest? _request;

  StartUpRequest? get request => _request;

  /// Ask the screen that owns [request] to do it.
  ///
  /// A later asking replaces an earlier one nobody acted on, as it does above:
  /// the last thing asked is the thing a person meant.
  void ask(StartUpRequest request) {
    if (_request == request) return;
    _request = request;
    notifyListeners();
  }

  /// Spend the asking if it is [request]'s to spend, and say whether it was.
  ///
  /// Every tab is mounted at once, so every tab hears every asking; this is what
  /// keeps an asking from being spent by the first screen to look at it rather
  /// than by the one it names.
  bool takes(StartUpRequest request) {
    if (_request != request) return false;
    _request = null;
    return true;
  }
}
