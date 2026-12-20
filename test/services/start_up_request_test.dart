import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/services/intent_handler_service.dart';
import 'package:provider/provider.dart';

/// The rail a tap in the shade travels on, tested from the Dart end: the wire
/// name, the word that arrives over it, and the spending of it once.
///
/// The channel is named here as the string Kotlin answers, not as the service's
/// private constant, because that is the agreement between the two halves: rename
/// one and this test is the thing that says so.
void main() {
  const channel = MethodChannel('fr.rvier.planetxt/intent');

  TestWidgetsFlutterBinding.ensureInitialized();

  /// Answers [first], and nothing after it - which is what Android does with a
  /// request: it hands it over and forgets it.
  void answerOnce(String? first) {
    var asked = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'getStartUpRequest') return null;
      return asked++ == 0 ? first : null;
    });
  }

  tearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, null));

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
      expect(provider.request, isNull);
      expect(provider.take(), isNull);

      provider.ask(StartUpRequest.notesShortcuts);
      expect(provider.take(), StartUpRequest.notesShortcuts);
      // The screen the person left does not turn up again when the window is
      // refocused.
      expect(provider.take(), isNull);
      provider.dispose();
    });

    test('a later asking replaces one nobody spent', () {
      final provider = StartUpProvider();
      provider.ask(StartUpRequest.notesShortcuts);
      provider.ask(StartUpRequest.notesShortcuts);
      expect(provider.take(), StartUpRequest.notesShortcuts);
      provider.dispose();
    });
  });

  group('from Android to the provider', () {
    testWidgets('a request arriving over the channel lands on the provider',
        (tester) async {
      answerOnce('notesShortcuts');
      final provider = StartUpProvider();
      addTearDown(provider.dispose);

      BuildContext? where;
      await tester.pumpWidget(ChangeNotifierProvider<StartUpProvider>.value(
        value: provider,
        child: Builder(
          builder: (built) {
            where = built;
            return const SizedBox.shrink();
          },
        ),
      ));

      await IntentHandlerService.readStartUpRequest(where!);
      expect(provider.request, StartUpRequest.notesShortcuts);
    });

    testWidgets('asking twice does not ask for the same screen twice',
        (tester) async {
      // The resume path asks again, and the person taps the tile once. Android
      // spent the word as it answered the first time, so the second asking is
      // nobody having asked - which is the whole reason a quick-add-like screen
      // does not turn up again when the window is refocused.
      answerOnce('notesShortcuts');
      final provider = StartUpProvider();
      addTearDown(provider.dispose);

      BuildContext? where;
      await tester.pumpWidget(ChangeNotifierProvider<StartUpProvider>.value(
        value: provider,
        child: Builder(
          builder: (built) {
            where = built;
            return const SizedBox.shrink();
          },
        ),
      ));

      await IntentHandlerService.readStartUpRequest(where!);
      expect(provider.take(), StartUpRequest.notesShortcuts);

      await IntentHandlerService.readStartUpRequest(where!);
      expect(provider.request, isNull);
    });

    testWidgets(
        'a platform with no Android behind the channel is a quiet start',
        (tester) async {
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

      BuildContext? where;
      await tester.pumpWidget(ChangeNotifierProvider<StartUpProvider>.value(
        value: provider,
        child: Builder(
          builder: (built) {
            where = built;
            return const SizedBox.shrink();
          },
        ),
      ));

      await IntentHandlerService.readStartUpRequest(where!);
      expect(provider.request, isNull);
    });
  });
}
