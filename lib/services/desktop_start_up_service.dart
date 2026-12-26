import 'package:flutter/services.dart';

import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/utils/logger.dart';

/// The desktop's command line, and the window that carries it.
///
/// This is the desktop's [IntentHandlerService]: one asking, arriving by another
/// door. The reading is the runner's - `linux/runner/start_up_request.h` turns
/// `--add-log-ui` into the word `addLog` - and the meaning is the app's, which is
/// why only a word crosses and no verb is spelled twice.
///
/// One path, not two. A cold start and a second launch both end as the runner
/// telling this window what was asked: a cold start because the word was in the
/// arguments and had to wait for a Dart to speak to, a second launch because a
/// process that is not the one with the window has nothing else to do with it. So
/// there is one thing to listen for here, which answers both, rather than a
/// listening for one and a polling for the other - a poll being a question asked in
/// case an answer was missed.
///
/// Nothing here closes a window. The window an ask arrives in is the one the person
/// was already using, so the asking ends with the dialogue it opened and the day
/// stays on the screen. See the top of `linux/runner/my_application.cc`.
class DesktopStartUpService {
  /// The channel's name, shared with the runner by a test that reads both files.
  static const String channelName = 'fr.rvier.planetxt/desktop';
  static const MethodChannel _channel = MethodChannel(channelName);

  /// Listen for a desktop asking, and hand each one to [provider] to spend.
  ///
  /// Listened for rather than asked for, because the asking that matters arrives
  /// while the app is being used: a person on another desktop types a command and
  /// expects a field, not a restart.
  static void answerStartUpAsks(StartUpProvider provider) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'askStartUp') return;
      _hand(provider, call.arguments);
    });
    // And say, by asking, that this side is now listening. It matters for the very
    // first asking only: `planetxt --add-log-ui` has the word in its own arguments
    // before there is a Dart to hear it, and a telling that arrives before anybody
    // can hear it is a telling dropped - the channel does not queue. So the runner
    // keeps it until this question comes, and from here on it can say so instead.
    _channel
        .invokeMethod<Object?>('getStartUpAsk')
        .then((answer) => _hand(provider, answer))
        .onError((Object e, StackTrace _) {
      // No runner that speaks this channel: Android, web, a test. Nothing was
      // asked of this window by a command line.
      Log.d('🖥️ DesktopStartUpService: No desktop runner to ask: $e');
    });
  }

  /// Stop listening, for whoever started to.
  static void stopAnsweringStartUpAsks() =>
      _channel.setMethodCallHandler(null);

  /// One asking, from whichever of the two doors it came.
  static void _hand(StartUpProvider provider, Object? verb) {
    final request = StartUpRequest.named(verb as String?);
    if (request == null) {
      if (verb is String && verb.isNotEmpty) {
        // The runner checks the word against the same list before it sends it, so
        // reaching here means the two have come apart somewhere - worth more than a
        // debug line, because nothing else would explain why a flag does nothing.
        Log.e('🖥️ DesktopStartUpService: Asked for an unknown verb: $verb');
      }
      return;
    }
    Log.i('🖥️ DesktopStartUpService: The window was asked to ${request.name}');
    provider.ask(request);
  }
}
