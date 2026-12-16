import 'package:planetxt/services/file_store/file_store.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// Reading and writing what the storage folder says about itself.
///
/// The folder's words live in a config folder at its root -
/// [FolderConfig.dotDirName] for the reader that finds it first,
/// [FolderConfig.dirName] after - and are `conf.json` there plus the
/// daily template as prose at `templates/daily.md`. This service is
/// their only door through the [FileStore]. It is read generously - a
/// missing, unreadable or unparseable file simply says nothing, logged
/// for whoever looks - and written where the folder already keeps its
/// words, or into the plain-named folder when it must create one: a
/// setting locked behind a name no Android sync carries is no setting
/// worth writing.
class FolderConfigService {
  const FolderConfigService._();

  /// The config folder the store keeps, or null when there is none:
  /// the dotted name is tried first and answers alone - two half
  /// configs are one too many - and a folder counts as kept when it
  /// holds either of its files.
  static Future<String?> findDir(FileStore store) async {
    for (final dir in const [
      FolderConfig.dotDirName,
      FolderConfig.dirName,
    ]) {
      try {
        if (await store.exists('$dir/${FolderConfig.fileName}') ||
            await store.exists('$dir/${FolderConfig.templatePath}')) {
          return dir;
        }
      } catch (e) {
        Log.w('⚠️ FolderConfig: cannot look into $dir', error: e);
      }
    }
    return null;
  }

  /// What the folder says in `conf.json`, or null when there is nothing
  /// to say - no file, or one that cannot be read - and
  /// [FolderConfig.empty] when a file is there yet says nothing usable,
  /// a corrupt one included: it holds the folder to its defaults rather
  /// than letting each device fall back to a different local past.
  static Future<FolderConfig?> read(FileStore store, String dir) async {
    String? source;
    final path = '$dir/${FolderConfig.fileName}';
    try {
      source = await store.read(path);
    } catch (e) {
      Log.w('⚠️ FolderConfig: cannot read $path', error: e);
      return null;
    }
    if (source == null) return null;
    final config = FolderConfig.tryParse(source);
    if (config == null) {
      Log.w('⚠️ FolderConfig: $path is no JSON object - the folder is '
          'read as ever');
      return FolderConfig.empty;
    }
    return config;
  }

  /// The folder's daily template, or null when it keeps none. A text
  /// file ends in a newline; a template is what remains without it, so
  /// a round-trip neither grows nor shrinks the prose.
  static Future<String?> readTemplate(FileStore store, String dir) async {
    final path = '$dir/${FolderConfig.templatePath}';
    try {
      final text = await store.read(path);
      if (text == null) return null;
      return text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
    } catch (e) {
      Log.w('⚠️ FolderConfig: cannot read $path', error: e);
      return null;
    }
  }

  /// The patterns the folder asks its notes to be read for, or null
  /// when it asks for none. Read anew at every notes scan: like the
  /// rest of the folder's words, they travel, and a device must not
  /// answer from patterns some other device took back.
  static Future<List<String>?> includeReadOnly(FileStore store) async {
    final dir = await findDir(store);
    if (dir == null) return null;
    return (await read(store, dir))?.includeReadOnly;
  }

  /// Says [config] to the folder, over what it said before.
  static Future<void> write(
          FileStore store, String dir, FolderConfig config) =>
      store.write('$dir/${FolderConfig.fileName}', config.toJsonString());

  /// Writes the folder's template, or takes it back when [template] is
  /// null - the default then speaks, as if no file had been written.
  static Future<void> writeTemplate(
      FileStore store, String dir, String? template) async {
    final path = '$dir/${FolderConfig.templatePath}';
    try {
      if (template == null) {
        if (await store.exists(path)) await store.delete(path);
      } else {
        // One newline ends the file, over the template's own: prose
        // reads back whole, but a file still ends as text files do,
        // and the reading strips exactly that one back.
        await store.write(path, '$template\n');
      }
    } catch (e) {
      Log.w('⚠️ FolderConfig: cannot write the daily template', error: e);
    }
  }
}
