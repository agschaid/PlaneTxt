import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/notes_shortcuts_provider.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late Directory notes;
  late NoteFileProvider provider;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('planetxt_shortcuts_cache_');
    final root = Directory('${tempDir.path}/Org')..createSync();
    notes = Directory('${root.path}/notes')..createSync();
    Directory('${notes.path}/Fantome').createSync();
    File('${notes.path}/Courses.md').writeAsStringSync('lait');
    StorageService().useStoreForTesting(
        IoFileStore(root), Directory('${tempDir.path}/private')..createSync());
    SharedPreferences.setMockInitialValues({
      AppConstants.notesShortcutsKey: ['Fantome']
    });
    SharedPrefsService.useForTesting(await SharedPreferences.getInstance());
    provider = NoteFileProvider();
    await provider.loadNoteFiles();
  });

  tearDown(() {
    provider.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// What the app has learned to be a folder: the folders of the notes it lists.
  Set<String> listed() =>
      provider.noteFiles.map((note) => note.folderPath).toSet();

  test('a folder holding nothing is not listed, because nothing is in it', () {
    // The listing walks notes. `Fantome` exists on disk and holds none, so the
    // app has never been told about it by anything it reads.
    expect(listed(), isNot(contains('Fantome')));
  });

  test('a folder chosen before it emptied stays chosen after', () async {
    // Chosen on an earlier start, since emptied: the choice is the person's,
    // and the listing has no vote on it. This is the reason the chosen list is
    // its own setting rather than a view of what happens to be listed.
    final shortcuts = NotesShortcutsProvider();
    expect(shortcuts.folders, ['Fantome']);
    expect(listed(), isNot(contains('Fantome')));
    expect(shortcuts.contains('Fantome'), isTrue);
  });
}
