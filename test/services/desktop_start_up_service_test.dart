// The desktop's asking: a flag becomes a word becomes a spent request.
//
// Two things are checked here that cannot be checked in C++. That the four flags
// name the four verbs the app actually answers - which is a reading of three files,
// because the same words are also Android's shortcut ids and the desktop menu's
// entries. And that a word arriving over the channel, by either door, lands where
// the person typing it meant.
//
// What is not checked here is any of the window business: whether a window comes to
// the desktop a person is standing on, or whether a second launch really is one
// process rather than two writers. That needs somebody's session bus, and
// `linux/runner/run_tests.sh` says so where the C++ half of it lives.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/services/desktop_start_up_service.dart';

/// The runner and its headers, read off the files that get built into the binary.
String get runner =>
    File('linux/runner/my_application.cc').readAsStringSync();
String get parserHeader =>
    File('linux/runner/start_up_request.h').readAsStringSync();
String get askHeader =>
    File('linux/runner/start_up_ask.h').readAsStringSync();
/// What a person reading the repository sees, which is where the bus's names have to
/// be right for somebody who has none of this code.
String get readme => File('README.md').readAsStringSync();

/// The flags the parser answers, and the verb each one means.
Map<String, String> get flagsToVerbs {
  final pairs = <String, String>{};
  for (final match in RegExp(r'"(--[a-z-]+)",\s*"([A-Za-z]+)"')
      .allMatches(parserHeader)) {
    pairs[match.group(1)!] = match.group(2)!;
  }
  return pairs;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DesktopStartUpService.channelName);
  const codec = StandardMethodCodec();

  late List<String?> askedOfRunner;

  /// Answer the way the runner does, and remember what it was asked. The cold-start
  /// answer is the reply to this side's own question, so it is in hand before
  /// anything else happens.
  void answering({String coldStartVerb = ''}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      askedOfRunner.add(call.method);
      return call.method == 'getStartUpAsk' ? coldStartVerb : null;
    });
  }

  /// Speak to the Dart side the way the C++ side does: a word, no ceremony.
  Future<void> push(String verb) => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .handlePlatformMessage(channel.name,
          codec.encodeMethodCall(MethodCall('askStartUp', verb)),
          (ByteData? _) {});

  setUp(() {
    askedOfRunner = <String?>[];
    answering();
  });
  tearDown(() {
    DesktopStartUpService.stopAnsweringStartUpAsks();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('the words agree', () {
    test('the four flags name verbs this app answers', () {
      expect(flagsToVerbs.keys, [
        '--note-ui',
        '--add-log-ui',
        '--add-todo-ui',
        '--add-backlog-ui',
      ]);
      for (final entry in flagsToVerbs.entries) {
        expect(StartUpRequest.named(entry.value), isNotNull,
            reason: '${entry.key} asks for something no request here is');
      }
    });

    test('the two sides name the channel and its messages the same', () {
      expect(runner, contains('"${DesktopStartUpService.channelName}"'));
      // Spelled in Dart as plain strings, so the C++ has to carry them too: a
      // message renamed on one side is a flag that does nothing, silently.
      for (final message in ['askStartUp', 'getStartUpAsk']) {
        expect(runner, contains('"$message"'),
            reason: 'the runner no longer speaks `$message`');
      }
    });

    test('the bus is answered at the name the README publishes', () {
      // The bus's names are the feature's public face: a keybinding launcher or a bar
      // plugin types them out by hand, with none of this code to compile against, so
      // they outlive any one spelling of them. `start_up_ask_test.cc` checks the
      // interface description against the macros that generated it, which on its own
      // proves nothing - rename `Ask` and the two agree with each other while
      // somebody's shortcut stops working. So the values are read out of the header
      // and looked for in the README, where they are plain prose with nothing to
      // regenerate them: the two can only be moved together deliberately.
      String macro(String name) => RegExp('#define $name "(.*?)"')
          .firstMatch(askHeader)!
          .group(1)!;
      final object = macro('PLANETXT_DBUS_PATH');
      final iface = macro('PLANETXT_DBUS_INTERFACE');
      final method = macro('PLANETXT_DBUS_METHOD');
      expect([object, iface, method], [
        '/org/planetxt/PlanetTxt',
        'org.planetxt.PlanetTxt',
        'Ask',
      ]);
      // The bus name is the application id, which CMake hands to the compiler: a name
      // the running instance holds because it is a unique application, not because
      // anything in this feature registered it.
      final appId = RegExp('APPLICATION_ID "(.*?)"')
          .firstMatch(File('linux/CMakeLists.txt').readAsStringSync())!
          .group(1)!;

      // The names as the README tells them, and the verb its example asks for.
      expect(readme, contains(object));
      expect(readme, contains('$iface.$method'));
      expect(readme, contains('--dest=$appId'));
      final asked = RegExp(r'string:(\w+)').firstMatch(readme)!.group(1)!;
      expect(StartUpRequest.named(asked), isNotNull,
          reason: 'the README invites a call to $asked, which nothing answers');
    });

    test('the desktop menu says what the launcher menu says', () {
      // Four verbs, two menus: a right-click on a taskbar icon and a long press on a
      // launcher one. The words are meant to be the same in both, in both languages,
      // which is the kind of promise that decays a label at a time - and a person who
      // uses both is exactly the person who would notice that the pile's button
      // changed its name on one of them.
      final menu = File('planetxt-portable.desktop').readAsStringSync();
      final shortcuts = File(
              'android/app/src/main/res/xml/shortcuts.xml')
          .readAsStringSync();
      final english =
          File('android/app/src/main/res/values/strings.xml').readAsStringSync();
      final french = File('android/app/src/main/res/values-fr/strings.xml')
          .readAsStringSync();

      /// What the launcher shows for [verb], looked up in [xml] by the string the
      /// shortcut itself names - so the two menus are compared by way of the phone's
      /// own file rather than by a list of names written down twice here.
      String phoneLabel(String xml, String verb) {
        final key = RegExp(
                '<shortcut[^>]*shortcutId="$verb"[^>]*shortcutShortLabel='
                '"@string/(\\w+)"',
                dotAll: true)
            .firstMatch(shortcuts)!
            .group(1)!;
        return RegExp('<string name="$key">(.*?)</string>')
            .firstMatch(xml)!
            .group(1)!;
      }

      // The file is a list of sections of `Key=Value` lines, so it is read that way:
      // an entry is the asking it carries and the names it carries, and nothing else.
      final entries = <String, Map<String, String>>{};
      for (final section in menu.split('[Desktop Action ').skip(1)) {
        final lines = section.trimRight().split('\n');
        entries[lines.first.trimRight()] = {
          for (final line in lines.skip(1))
            if (line.contains('='))
              line.substring(0, line.indexOf('=')):
                line.substring(line.indexOf('=') + 1),
        };
      }
      expect(entries, isNotEmpty);

      for (final entry in flagsToVerbs.entries) {
        // An entry is found by the flag it asks with rather than by its id: what ties
        // a verb to a label is the asking, not whatever the section is called.
        final said = entries.values.where(
            (e) => e['Exec'] == 'planetxt ${entry.key}').toList();
        expect(said, hasLength(1),
            reason: '${entry.key} is on either no menu entry or two');
        expect(said.single['Name'], phoneLabel(english, entry.value),
            reason: '${entry.key} says something new in English');
        expect(said.single['Name[fr]'], phoneLabel(french, entry.value),
            reason: '${entry.key} says something new in French');
      }
    });

    test('the desktop menu asks with the same flags', () {
      // The menu entries a desktop shows are the flags, so the file that draws the
      // menu is read back here: an entry pointing at a flag somebody renamed is a
      // line in a right-click menu that does nothing, for a reason nobody can find.
      final menu = File('planetxt-portable.desktop').readAsStringSync();
      final asked = RegExp(r'^Exec=planetxt (--[a-z-]+)$', multiLine: true)
          .allMatches(menu)
          .map((m) => m.group(1)!)
          .toList();
      expect(asked.toSet(), flagsToVerbs.keys.toSet());
    });

    test('the runner believes only the verbs the parser lists', () {
      // The D-Bus ask is checked against this list before it is believed, so the
      // words a keybinding can send are exactly the words a flag can.
      for (final verb in flagsToVerbs.values) {
        expect(parserHeader, contains('"$verb"'));
      }
      expect(runner, contains('planetxt_ask_verb'));
    });
  });

  group('a word arriving', () {
    test('each flag lands the asking it names', () async {
      for (final entry in flagsToVerbs.entries) {
        final provider = StartUpProvider();
        await push(entry.value);
        expect(await _settled(provider), StartUpRequest.named(entry.value),
            reason: '${entry.key} asks for something else');
        provider.dispose();
      }
    });

    test('a word that is not a verb lands nowhere', () async {
      final provider = StartUpProvider();
      await push('addPalmTop');
      expect(provider.request, isNull);
      provider.dispose();
    });

    test('nobody having asked is not an ask', () async {
      // The common case, and the reason the answer is a word that may be empty:
      // plain `planetxt` opens the app, and a provider that mistook silence for an
      // ask would open a dialogue on an ordinary start.
      final provider = StartUpProvider();
      await _settled(provider);
      expect(provider.request, isNull);
      provider.dispose();
    });

    test('a cold start is read from the runner, not waited for', () async {
      answering(coldStartVerb: 'addBacklog');
      final provider = StartUpProvider();
      expect(await _settled(provider), StartUpRequest.addBacklog);
      provider.dispose();
    });

    test('the runner is asked once, and only when this side starts up', () async {
      StartUpProvider().dispose();
      expect(askedOfRunner, ['getStartUpAsk']);
    });

    test('an ask heard later needs no asking of its own', () async {
      // The second launch is all listening: the app has been open for an hour and
      // nothing is going to come round and poll for what arrived.
      final provider = StartUpProvider();
      await _settled(provider);
      askedOfRunner.clear();
      await push('addTodo');
      expect(provider.request, StartUpRequest.addTodo);
      expect(askedOfRunner, isEmpty);
      provider.dispose();
    });

    test('a platform with no desktop runner asks for nothing', () async {
      // Android, web, and every test that never mentions this channel: there is no
      // runner to answer, so the question this side asks comes back as a missing
      // plugin. Nothing may come of that except a debug line - an app whose start
      // throws because a Linux-only channel has no Linux beneath it would be a
      // phone app broken by a desktop feature.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      final provider = StartUpProvider();
      await _settled(provider);
      expect(provider.request, isNull);
      provider.dispose();
    });
  });
}

/// The request a provider has come round to holding, once the runner has answered.
///
/// A few turns rather than one: the answer comes back over a platform channel, and
/// a channel hop is not a microtask.
Future<StartUpRequest?> _settled(StartUpProvider provider) async {
  for (var i = 0; i < 5 && provider.request == null; ++i) {
    await Future<void>.delayed(Duration.zero);
  }
  return provider.take();
}
