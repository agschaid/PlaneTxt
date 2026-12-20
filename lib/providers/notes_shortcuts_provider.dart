import 'package:flutter/foundation.dart';

import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// The folders a person chose to have within reach, as the tile's screen sees
/// them and as Settings writes them.
///
/// Chosen once in Settings, read everywhere: the screen the Quick Settings tile
/// opens is this list, and the asking that chose it is a tick box per folder that
/// exists. The order is the order the names sort into rather than one to keep up,
/// because the list is short by design - the folders reached for without thinking
/// - and a list of five is looked at, not scrolled.
class NotesShortcutsProvider extends ChangeNotifier {
  List<String> _folders;

  NotesShortcutsProvider()
      : _folders = List.of(SharedPrefsService.instance
                .getStringList(AppConstants.notesShortcutsKey) ??
            const []);

  /// The chosen folder paths, relative to the notes folder, as
  /// [NoteFile.folderPath] spells them.
  List<String> get folders => List.unmodifiable(_folders);

  bool contains(String folder) => _folders.contains(folder);

  /// Ticks [folder] on or off and remembers the list.
  ///
  /// Kept sorted because the list is only ever shown sorted: storing what is
  /// displayed is one less thing that can disagree with the screen.
  Future<void> setFolder(String folder, {required bool on}) async {
    final next = {..._folders};
    if (!on) {
      if (!next.remove(folder)) return;
    } else if (!next.add(folder)) {
      return;
    }
    _folders = next.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    notifyListeners();
    await SharedPrefsService.instance
        .setStringList(AppConstants.notesShortcutsKey, _folders);
  }
}
