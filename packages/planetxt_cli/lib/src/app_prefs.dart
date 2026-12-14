import 'dart:convert';
import 'dart:io';

import 'config.dart';

/// The settings the desktop app stores for itself, read where the app
/// writes them: its own shared-settings file, under the app's name.
///
/// They are the cli's default config: whatever the app was told - where
/// the days live, how they are named, how their chapters are known - the
/// shell may act on without being told twice. What the app knows and the
/// cli has no use for (themes, widget colours, reminders) is left
/// exactly where it is.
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

  /// The settings the app stored, in the words the cli's own config
  /// speaks: keys as [CliConfig] names them, values as its config file
  /// would hold them. A stored value the cli cannot use is refused,
  /// naming the app's own key for it; a setting the app spells as an
  /// empty string says nothing and is left out.
  Map<String, Object?> asCliSettings() {
    final out = <String, Object?>{};
    String? text(String appKey, String cliKey) {
      final value = values[appKey];
      if (value == null) return null;
      if (value is! String) {
        throw CliFailure('the app setting "$appKey" is no text');
      }
      if (value.trim().isEmpty) return null;
      out[cliKey] = value;
      return value;
    }

    text('storage_path', 'root');
    final dailies = values['dailies_path'];
    if (dailies != null) {
      if (dailies is! String) {
        throw CliFailure('the app setting "dailies_path" is no text');
      }
      final folder = CliConfig.normaliseFolder(dailies,
          where: 'the app setting "dailies_path"');
      if (folder != null) out['dailiesFolder'] = folder;
    }
    text('daily_file_name_template', 'dailyFileNameTemplate');
    text('daily_template', 'dailyTemplate');
    text('todo_header_regex', 'todoHeaderRegex');
    text('event_header_regex', 'eventHeaderRegex');
    text('log_header_regex', 'logHeaderRegex');
    text('notes_header_regex', 'notesHeaderRegex');

    final only = values['notes_only_in_notes_chapter'];
    if (only != null) {
      if (only is! bool) {
        throw CliFailure('the app setting '
            '"notes_only_in_notes_chapter" is no true or false');
      }
      out['notesOnlyInNotesChapter'] = only;
    }
    return out;
  }
}
