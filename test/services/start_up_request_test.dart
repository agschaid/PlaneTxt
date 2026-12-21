import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/services/intent_handler_service.dart';

/// The rail a tap in the shade travels on, tested from the Dart end: the wire
/// name, the word that arrives over it, and the spending of it once.
///
/// The channel is named here as the string Kotlin answers, not as the service's
/// private constant, because that is the agreement between the two halves: rename
/// one and this test is the thing that says so.
void main() {
  const channel = MethodChannel('fr.rvier.planetxt/intent');
  const codec = StandardMethodCodec();

  TestWidgetsFlutterBinding.ensureInitialized();

  /// What Android is holding for Dart: a word until someone asks for it, and
  /// nothing after that, because a request is spent as it is answered.
  String? held;
  var asked = 0;

  setUp(() {
    held = null;
    asked = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'getStartUpRequest') return null;
      asked++;
      final answer = held;
      held = null;
      return answer;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    IntentHandlerService.stopAnsweringStartUpAsks();
  });

  /// What Android does when the tile is tapped: says a request has arrived,
  /// without saying what it is.
  Future<void> tapTheTile() async {
    held = 'notesShortcuts';
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
            channel.name, codec.encodeMethodCall(const MethodCall('startUpAsked')),
            (reply) {});
    // The telling carries no word of its own, so hearing it means going and
    // asking - which is a round trip, not something the telling completes.
    await pumpEventQueue();
  }

  group('what a start-up was asked to do', () {
    test('a word the app knows is the asking, and any other is nobody asking',
        () {
      expect(StartUpRequest.named('notesShortcuts'),
          StartUpRequest.notesShortcuts);
      // A launcher shortcut left over from an older build, or a word typed into
      // the wrong field: a start-up should not be spoiled by it.
      expect(StartUpRequest.named('aFolderFromBefore'), isNull);
      expect(StartUpRequest.named(''), isNull);
      expect(StartUpRequest.named(null), isNull);
    });

    test('the asking is spent by taking it, so a resume cannot spend it twice',
        () {
      final provider = StartUpProvider();
      expect(provider.take(), isNull);

      provider.ask(StartUpRequest.notesShortcuts);
      expect(provider.take(), StartUpRequest.notesShortcuts);
      // The screen the person left does not turn up again when the window is
      // refocused.
      expect(provider.take(), isNull);
      provider.dispose();
    });
  });

  group('from Android to the provider', () {
    test('what arrived before anyone was listening is picked up on being asked',
        () async {
      held = 'notesShortcuts';
      final provider = StartUpProvider();
      addTearDown(provider.dispose);
      await pumpEventQueue();

      // Standing up is itself an asking: the tile was tapped before this existed
      // to be told.
      expect(provider.request, StartUpRequest.notesShortcuts);
      expect(asked, 1);
    });

    test('a tap that finds the app open arrives without waiting for a resume',
        () async {
      // The case the app cannot see for itself: MainActivity is already running
      // and in front of the person, who pulls the shade down over it and taps.
      // Nothing about that is bound to look like a resume, so if Dart only ever
      // asks, the tap opens nothing at all.
      final provider = StartUpProvider();
      addTearDown(provider.dispose);
      await pumpEventQueue();
      expect(provider.request, isNull);

      await tapTheTile();

      expect(provider.request, StartUpRequest.notesShortcuts);
      expect(provider.take(), StartUpRequest.notesShortcuts);
    });

    test('one tap is one asking, however often anyone asks afterwards', () async {
      final provider = StartUpProvider();
      addTearDown(provider.dispose);
      await pumpEventQueue();

      var notices = 0;
      provider.addListener(() => notices++);

      await tapTheTile();
      await provider.refresh();
      await provider.refresh();

      // The standing-up asking, the one the telling sent it off to make, and the
      // two asked by hand. Asking is free; what matters is that only one of them
      // was answered.
      expect(asked, 4);
      // One arrival, not one per asking: a screen the person already left does not
      // turn up again on the next resume.
      expect(notices, 1);
      expect(provider.take(), StartUpRequest.notesShortcuts);
      expect(provider.take(), isNull);
    });

    test('a platform with no Android behind the channel is a quiet start',
        () async {
      // What a platform with no `MainActivity` answering this channel does: the
      // call comes back with nothing on the other end. That is the same answer as
      // nobody having asked, and must not travel further than a log line - a
      // start-up on desktop or web is not an error to show anyone.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        throw MissingPluginException('no Android here');
      });

      final provider = StartUpProvider();
      addTearDown(provider.dispose);
      await pumpEventQueue();
      expect(provider.request, isNull);

      // And a telling over that channel is no worse: nobody asked, nobody listens.
      await provider.refresh();
      expect(provider.request, isNull);
    });
  });
}
