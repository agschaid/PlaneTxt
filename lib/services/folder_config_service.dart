import 'package:planetxt/services/file_store/file_store.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// Reading and writing what the storage folder says about itself.
///
/// The folder's words are [FolderConfig.fileName] at its root and the
/// daily template as prose at [FolderConfig.templateFileName]; this
/// service is their only door through the [FileStore]. It is read
/// generously - a missing, unreadable or unparseable file simply says
/// nothing, logged for whoever looks - and written completely: a settings
/// edit hands over the whole folder's words, so one write leaves the file
/// saying everything the app now means.
class FolderConfigService {
  const FolderConfigService._();

  /// What the folder says, or null when there is nothing to say - no
  /// file, or one that cannot be read - and [FolderConfig.empty] when a
  /// file is there yet says nothing usable, a corrupt one included: it
  /// holds the folder to its defaults rather than letting each device
  /// fall back to a different local past.
  static Future<FolderConfig?> read(FileStore store) async {
    String? source;
    try {
      source = await store.read(FolderConfig.fileName);
    } catch (e) {
      Log.w('⚠️ FolderConfig: cannot read ${FolderConfig.fileName}',
          error: e);
      return null;
    }
    if (source == null) return null;
    final config = FolderConfig.tryParse(source);
    if (config == null) {
      Log.w('⚠️ FolderConfig: ${FolderConfig.fileName} is no JSON '
          'object - the folder is read as ever');
      return FolderConfig.empty;
    }
    return config;
  }

  /// The folder's daily template, or null when it keeps none. A text
  /// file ends in a newline; a template is what remains without it, so
  /// a round-trip neither grows nor shrinks the prose.
  static Future<String?> readTemplate(FileStore store) async {
    try {
      final text = await store.read(FolderConfig.templateFileName);
      if (text == null) return null;
      return text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
    } catch (e) {
      Log.w('⚠️ FolderConfig: cannot read '
          '${FolderConfig.templateFileName}',
          error: e);
      return null;
    }
  }

  /// Says [config] to the folder, over what it said before.
  static Future<void> write(FileStore store, FolderConfig config) =>
      store.write(FolderConfig.fileName, config.toJsonString());

  /// Writes the folder's template, or takes it back when [template] is
  /// null - the default then speaks, as if no file had been written.
  static Future<void> writeTemplate(FileStore store, String? template) async {
    try {
      if (template == null) {
        if (await store.exists(FolderConfig.templateFileName)) {
          await store.delete(FolderConfig.templateFileName);
        }
      } else {
        // One newline ends the file, over the template's own: prose
        // reads back whole, but a file still ends as text files do,
        // and the reading strips exactly that one back.
        await store.write(FolderConfig.templateFileName, '$template\n');
      }
    } catch (e) {
      Log.w('⚠️ FolderConfig: cannot write the daily template', error: e);
    }
  }
}
