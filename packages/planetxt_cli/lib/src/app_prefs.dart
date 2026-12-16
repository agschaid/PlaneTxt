import 'dart:convert';
import 'dart:io';

import 'config.dart';

/// The settings the desktop app stores for itself, read where the app
/// writes them: its own shared-settings file, under the app's name.
///
/// The cli looks one thing up here: which root folder the app was told
/// to keep its days in. Where the days live *within* that folder, how
/// they are named and how their chapters are known are no longer read
/// from here either - the folder says all of that itself, in the
/// `conf.json` of its config folder ([FolderConfig]), so that every
/// reader of the files hears the same. What the app knows and the cli
/// has no use for (themes, widget colours, reminders) is left exactly
/// where it is.
class AppPrefs {
  /// The stored values, named as the app names them: the `flutter.`
  /// prefix the settings plugin adds is already stripped.
  final Map<String, Object?> values;

  /// Where they were read from, for the mouth of any complaint.
  final String path;

  AppPrefs(this.values, this.path);

  /// The name the app stores its settings under.
  static const appId = 'fr.rvier.planetxt';

  /// Where the commands look the app's settings up. Tests say with it
  /// what this machine holds, or that it holds nothing.
  static AppPrefs? Function() reader = read;

  /// The app's settings of this machine; null where the app stored
  /// nothing the cli can look at: no file, or a platform it does not
  /// know.
  static AppPrefs? read() {
    final env = Platform.environment;
    final home = env['HOME'] ?? '';
    if (Platform.isWindows) {
      final appData = env['APPDATA'] ?? '';
      return appData.isEmpty
          ? null
          : readFile('$appData\\$appId\\shared_preferences.json');
    }
    if (Platform.isMacOS) {
      return home.isEmpty
          ? null
          : readPlistFile('$home/Library/Preferences/$appId.plist');
    }
    // Linux, and nowhere else: Android's settings are no files the cli
    // could reach, and the cli does not run there anyway.
    final data = env['XDG_DATA_HOME'] ?? '';
    final base = data.isEmpty ? '$home/.local/share' : data;
    return readFile('$base/$appId/shared_preferences.json');
  }

  /// A settings file as the plugin writes it on Linux and Windows:
  /// Linux wraps every value in `{"value": …, "type": "…"}`, Windows
  /// lets it stand plain. An absent or unreadable file holds nothing;
  /// one that is no JSON at all is named as such.
  static AppPrefs? readFile(String path) {
    final file = File(path);
    if (!file.existsSync()) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(file.readAsStringSync());
    } on FormatException catch (e) {
      throw CliFailure(
          'the app settings ${file.path} are no JSON: ${e.message}');
    } on FileSystemException {
      return null;
    }
    if (decoded is! Map) return null;
    final values = <String, Object?>{};
    final wrapped = decoded['keys'];
    final source =
        wrapped is Map ? wrapped.cast<Object?, Object?>() : decoded;
    for (final entry in source.entries) {
      final key = _plainKey(entry.key);
      if (key == null) continue;
      final holder = entry.value;
      if (wrapped is Map) {
        if (holder is Map && holder.containsKey('value')) {
          values[key] = holder['value'];
        }
      } else {
        values[key] = holder;
      }
    }
    return AppPrefs(values, file.path);
  }

  /// The macOS settings file: an XML property list. Strings, numbers
  /// and truths are read; anything stranger (lists, dates) is left
  /// alone, and a binary plist simply holds nothing for the cli.
  static AppPrefs? readPlistFile(String path) {
    final file = File(path);
    if (!file.existsSync()) return null;
    final String text;
    try {
      text = file.readAsStringSync();
    } on FileSystemException {
      return null;
    }
    if (!text.contains('<plist')) return null;
    final values = <String, Object?>{};
    final pair = RegExp(
      r'<key>(.*?)</key>\s*(<true/>|<false/>'
      r'|<string>(.*?)</string>'
      r'|<integer>(-?\d+)</integer>'
      r'|<real>([-+0-9.eE]+)</real>)',
      dotAll: true,
    );
    for (final match in pair.allMatches(text)) {
      final key = _plainKey(_unescape(match.group(1) ?? ''));
      if (key == null) continue;
      final value = match.group(3);
      if (match.group(2) == '<true/>') {
        values[key] = true;
      } else if (match.group(2) == '<false/>') {
        values[key] = false;
      } else if (value != null) {
        values[key] = _unescape(value);
      } else if (match.group(4) != null) {
        values[key] = int.parse(match.group(4)!);
      } else {
        values[key] = double.parse(match.group(5)!);
      }
    }
    return AppPrefs(values, file.path);
  }

  /// The app's key for [key], without the plugin's `flutter.` prefix;
  /// null for anything that is not a plain string key.
  static String? _plainKey(Object? key) {
    if (key is! String) return null;
    return key.startsWith('flutter.') ? key.substring(8) : key;
  }

  /// The XML entities a plist string may hold spelled back out.
  static String _unescape(String text) => text
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');

  /// The one word the cli still looks up in the app's settings: the
  /// storage root the app was told to work in, in the words the cli's
  /// own config speaks. A stored root the cli cannot use is refused,
  /// naming the app's key for it; an empty string says nothing.
  Map<String, Object?> asCliSettings() {
    final root = values['storage_path'];
    if (root == null) return const {};
    if (root is! String) {
      throw CliFailure('the app setting "storage_path" is no text');
    }
    if (root.trim().isEmpty) return const {};
    return {'root': root};
  }
}
