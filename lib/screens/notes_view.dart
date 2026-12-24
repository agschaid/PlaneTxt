import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/go_to_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/start_up_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/folder_notes_view.dart';
import 'package:planetxt/screens/plain_note_view.dart';
import 'package:planetxt/services/intent_handler_service.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:planetxt/utils/exceptions.dart';
import 'package:planetxt/utils/keyboard.dart';
import 'package:planetxt/utils/note_names.dart';
import 'package:planetxt/utils/search.dart';
import 'package:planetxt/widgets/note_editor.dart';
import 'package:planetxt/widgets/note_list_item.dart';
import 'package:planetxt/widgets/terminal_editor/terminal_editor.dart';
import 'package:planetxt/widgets/undo_snack_bar.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

class NotesView extends StatefulWidget {
  const NotesView({super.key});

  @override
  State<NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends State<NotesView> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  /// A prompt already at work: Enter pressed twice, or a row tapped while its
  /// own write is on its way, must not make two files or answer itself with a
  /// name already taken.
  bool _promptRunning = false;

  /// Folders shown unfolded; every folder starts folded.
  final Set<String> _openFolders = {};

  /// The field that searches and creates, which a start-up can ask for by name:
  /// this screen's one bit of what [GoToProvider] carries. See [_askedForField].
  final FocusNode _searchFocus = FocusNode();
  late final GoToProvider _goTo;

  @override
  void initState() {
    super.initState();
    // Asked rather than told: the tabs are all mounted at once, so the asking
    // arrives here whether or not this is the tab being looked at, and the tab
    // is moved by the screen that owns the bar before the asking is said.
    _goTo = context.read<GoToProvider>()..addListener(_askedForField);
  }

  @override
  void dispose() {
    _goTo.removeListener(_askedForField);
    _searchFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Spend the asking, if it was for this screen's field.
  void _askedForField() {
    if (context.mounted && _goTo.takes(StartUpRequest.note)) {
      // The next frame, not this one: the tab was moved in the same breath the
      // asking was said, and a field behind a tab that is not showing yet has
      // nothing to draw a cursor in.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusSearch();
      });
    }
  }

  /// The cursor in the field, and the keyboard open over it.
  void _focusSearch() {
    _searchFocus.requestFocus();
    askForKeyboard();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<NoteFileProvider>(
      builder: (context, noteFileProvider, child) {
        final filteredNotes = _filterNotes(noteFileProvider.noteFiles);
        // The prompt's row leads the list rather than trailing it: it is what
        // Enter in the field above will do, and a person weighing that against a
        // row already showing should not have to scroll to find out which of the
        // two the key is armed with.
        final prompt = _promptFor(noteFileProvider);
        final entries = [
          if (prompt != null) prompt,
          ..._listEntries(filteredNotes),
        ];

        // The list and its button share a box rather than a column: an
        // in-flow button costs the list a strip of its own height at the
        // bottom, on every visit, while a floating one covers a row that can
        // be scrolled out from under it. See the padding on the list below.
        return Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    decoration: InputDecoration(
                      hintText: l10n.notesSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    // The field is a prompt as well as a filter, and this is the
                    // one gesture that says so: Enter does what the row leading
                    // the list says, which is open the note this text *is* or
                    // write the one it names. See [_promptFor].
                    onSubmitted: (_) => _runPrompt(),
                  ),
                ),

                // Notes list
                Expanded(
                  child: entries.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                              // The bottom is the button's height and its two
                          // margins: enough for the last row to be scrolled
                          // clear of it, which is what floating things ask.
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                          itemCount: entries.length,
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            if (entry is _Prompt) {
                              return _PromptRow(
                                prompt: entry,
                                onTap: _runPrompt,
                              );
                            }
                            if (entry is _FolderEntry) {
                              return _FolderHeader(
                                folder: entry.folder,
                                count: entry.count,
                                open: _openFolders.contains(entry.folder),
                                onTap: () => setState(() {
                                  if (!_openFolders.remove(entry.folder)) {
                                    _openFolders.add(entry.folder);
                                  }
                                }),
                                onLongPress: () => _readFolder(entry.folder),
                              );
                            }
                            final note = entry as NoteFile;
                            return NoteListItem(
                              note: note,
                              // In a search, folders are not grouped.
                              showFolder: _searchQuery.isNotEmpty,
                              onTap: () => _openNote(note),
                              onRename: () => _renameNote(note),
                              onDelete: () => _deleteNote(note),
                              onShare: () => _shareNote(note),
                              onArchive: () => _archiveNote(note),
                            );
                          },
                        ),
                ),
              ],
            ),

            // Add note. Floating rather than a row of its own, so the list has
            // the height back. It hangs over the last row's own menu, which is
            // the one thing a floating button costs; the list's bottom padding
            // is what lets that row be scrolled out from under it.
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton(
                // Named rather than left the default, because the pile floats an
                // equal button and the two are mounted in the same screen: see
                // there for what two buttons of one tag do to a page transition.
                heroTag: 'notes-add',
                onPressed: _addNote,
                tooltip: l10n.notesAddButton, // the icon's only name
                child: const Icon(Icons.add),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final l10n = context.l10n;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.note_add,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty ? l10n.notesEmpty : l10n.notesNoneFound,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isEmpty
                ? l10n.notesEmptyHint
                : l10n.notesNoneFoundHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
          ),
        ],
      ),
    );
  }

  /// The list's rows: the notes at the top level, then each folder's
  /// header followed by its notes when unfolded. A search lists the
  /// matching notes flat.
  List<Object> _listEntries(List<NoteFile> notes) {
    if (_searchQuery.isNotEmpty) return notes;
    final root = <NoteFile>[];
    final byFolder = <String, List<NoteFile>>{};
    for (final note in notes) {
      if (note.folderPath.isEmpty) {
        root.add(note);
      } else {
        byFolder.putIfAbsent(note.folderPath, () => []).add(note);
      }
    }
    final folders = byFolder.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return [
      ...root,
      for (final folder in folders) ...[
        _FolderEntry(folder, byFolder[folder]!.length),
        if (_openFolders.contains(folder)) ...byFolder[folder]!,
      ],
    ];
  }

  List<NoteFile> _filterNotes(List<NoteFile> notes) {
    if (_searchQuery.isEmpty) return notes;

    return notes.where((note) {
      // The words a note is called - its name and its file's stem, which is
      // what the search screen hits by too - or a line of its text. Asking the
      // stem as well is what keeps this field from offering to create a note
      // that another of its screens can find.
      return noteIsCalledBy(note, _searchQuery) ||
          foldForSearch(note.content).contains(foldForSearch(_searchQuery));
    }).toList();
  }

  Future<void> _addNote() async {
    final created = await showDialog<NoteFile>(
      context: context,
      builder: (context) => _AddNoteDialog(),
    );
    if (created != null && mounted) _openNote(created);
  }

  Future<void> _openNote(NoteFile note) => openNoteEditor(context, note);

  /// Read the whole of [folder] on a screen of its own, where nothing writes.
  ///
  /// This is the folder the Quick Settings tile will be configured with, opened
  /// the way the tile will open it - which is why it is the *folder's* screen
  /// and not this list with one folder unfolded: the tile arrives from outside
  /// the app's own tabs, and the screen it lands on cannot be one of them.
  ///
  /// The long press is the handle until the tile exists.
  Future<void> _readFolder(String folder) {
    return Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => FolderNotesView(folder: folder),
    ));
  }

  /// What the field's Enter would do, which the row leading the list says in
  /// words: [PromptPath] opens when a note *is* what was typed, and writes when
  /// the text only names a note that is not there yet. `null` - and so no row -
  /// when the field is empty, or holds a leaf nothing can be named from.
  ///
  /// The path is spelled with what the last scan heard the folder say: a
  /// preview belongs beside notes of that same scan; the act itself reads the
  /// words again, as anything about to write must.
  _Prompt? _promptFor(NoteFileProvider provider) {
    final text = _searchQuery.trim();
    if (text.isEmpty) return null;
    final path = promptPath(text, provider.naming);
    final matches = notesNamedExactly(provider.noteFiles,
        words: _promptWords(text, path),
        path: path != null && path.namesFolder ? path.relativePath : null);
    if (matches.isNotEmpty) return _Prompt.open(matches.first);
    return path == null ? null : _Prompt.create(path);
  }

  /// The words a typed line asks a note to answer to: the leaf as it was typed,
  /// and as the folder's words would write it. Both, because a folder that reads
  /// an underscore shows *winter plans* and holds `winter_plans`, and the word a
  /// person has in their head is whichever one a shell or a sync tool last
  /// showed them.
  List<String> _promptWords(String text, PromptPath? path) => [
        text.split(RegExp(r'[/\\]')).last.trim(),
        if (path != null) path.name,
      ];

  /// The prompt: Enter in the field, or a tap of the row that says what Enter
  /// means. One gesture, the note opened that answers to the words, the note
  /// written first that does not - neoVim's `:e` with its file name taken from
  /// a search box instead of a command line.
  Future<void> _runPrompt() async {
    if (_promptRunning) return;
    final text = _searchQuery.trim();
    if (text.isEmpty) return;
    _promptRunning = true;
    // The snack bar and its words are taken from here, before anything is
    // awaited: by the time the note is written and read again this screen may
    // be behind an editor, and [context] with it.
    final provider = context.read<NoteFileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final path = promptPath(text, await provider.noteNaming());
      final matches = notesNamedExactly(provider.noteFiles,
          words: _promptWords(text, path),
          path: path != null && path.namesFolder ? path.relativePath : null);
      if (matches.isNotEmpty) {
        _clearSearch();
        await _openNote(matches.first);
        return;
      }
      // A leaf that names nothing - symbols, an extension of another program's
      // - leaves a search and nothing else to do with it.
      if (path == null) return;

      final NoteFile created;
      try {
        created = await provider.createNoteFile(path.relativePath);
      } on FileAlreadyExistsException {
        // The list did not know it and the folder does: another device, or a
        // sync tool that filled the pile while the app slept. What is there
        // stays; the note the list cannot show is no note to open.
        messenger.showSnackBar(
            SnackBar(content: Text(l10n.notesAlreadyExists)));
        return;
      }
      _clearSearch();
      // Said when the note is closed again, which is the moment a person knows
      // whether the file they made was wanted: where it went is worth reading
      // once the writing is done, and the Undo is no use behind an editor.
      await _openNote(created);
      messenger.showSnackBar(undoSnackBar(
        message: l10n.notesPromptCreated(created.relativePath),
        undoLabel: l10n.commonUndo,
        onPressed: () => _undoCreatedNote(created),
      ));
    } finally {
      _promptRunning = false;
    }
  }

  /// The Undo of a prompt's create. An empty note comes back out of the folder,
  /// which is the mistaken Enter unmade; a note with anything in it is a note
  /// that was wanted, and stays whatever the snack bar offering to remove it
  /// said. Folders grown along the way are left standing: an empty folder is
  /// nothing's mistake to undo, and deleting a directory on a dare is not this
  /// app's habit.
  Future<void> _undoCreatedNote(NoteFile created) async {
    final provider = context.read<NoteFileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final NoteFile? fresh;
    try {
      fresh = await provider.reloadNote(created.relativePath);
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.notesUnreadable(created.displayName))));
      return;
    }
    if (fresh == null) return; // gone already, which is the answer asked for
    if (fresh.content.trim().isNotEmpty) {
      messenger.showSnackBar(SnackBar(
          content: Text(l10n.notesPromptNotEmpty(fresh.displayName))));
      return;
    }
    try {
      await provider.deleteNoteFile(fresh);
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.notesDeleteFailed(e.toString()))));
    }
  }

  /// The field emptied, which is what Enter means: a search left is a list
  /// showing one note, and a note just written or read is worth finding in the
  /// list as it stands, where the newest of it sorts to the top.
  void _clearSearch() {
    _searchController.clear();
    if (mounted) setState(() => _searchQuery = '');
  }

  Future<void> _shareNote(NoteFile note) => shareNote(context, note);

  /// Move the note to the archives folder, with an undo.
  Future<void> _archiveNote(NoteFile note) async {
    final provider = context.read<NoteFileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final archivedPath = await provider.archiveNoteFile(note);
      messenger.showSnackBar(undoSnackBar(
        message: l10n.notesMovedTo(note.displayName, archivedPath),
        undoLabel: l10n.commonUndo,
        onPressed: () => provider
            .unarchiveNoteFile(archivedPath, note)
            .catchError((Object e) => messenger.showSnackBar(SnackBar(
                content: Text(l10n.notesRestoreFailed(e.toString()))))),
      ));
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.notesArchiveFailed(e.toString()))));
    }
  }

  void _renameNote(NoteFile note) {
    showDialog(
      context: context,
      builder: (context) => _RenameNoteDialog(note: note),
    );
  }

  void _deleteNote(NoteFile note) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.notesDeleteTitle),
        content: Text(context.l10n.notesDeleteConfirm(note.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.commonCancel),
          ),
          TextButton(
            onPressed: () {
              context.read<NoteFileProvider>().deleteNoteFile(note);
              Navigator.of(context).pop();
            },
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}

/// Share [note]'s text with another app - or to the clipboard where the
/// platform has no share sheet.
Future<void> shareNote(BuildContext context, NoteFile note) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  try {
    if (Platform.isAndroid) {
      await IntentHandlerService.shareText(note.content,
          subject: note.displayName);
    } else {
      await Clipboard.setData(ClipboardData(text: note.content));
      messenger.showSnackBar(SnackBar(
          content: Text(l10n.notesCopiedToClipboard(note.displayName))));
    }
  } catch (e) {
    messenger.showSnackBar(
        SnackBar(content: Text(l10n.notesShareFailed(e.toString()))));
  }
}

/// Open [note] in the editor - or, for a read-only plain text file, in
/// [PlainNoteView] - from what is on disk. [context] must stay
/// mounted while the note is read (a screen, not a dialog).
///
/// The future is the closing as much as the opening: it is done when the note
/// put down again, which is what a caller wanting to say something about the note
/// once it has been read - the prompt's *created, undo?* - has to wait for.
///
Future<void> openNoteEditor(BuildContext context, NoteFile note) async {
  // Captured up front: the editor saves once more while it is being
  // disposed, when the route's own context can no longer look it up.
  final provider = context.read<NoteFileProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final errorColor = Theme.of(context).colorScheme.error;
  final l10n = context.l10n;

  // Edit what is on disk, not the list's copy: it can be older.
  final NoteFile? fresh;
  try {
    fresh = await provider.reloadNote(note.relativePath);
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text(l10n.notesUnreadable(note.displayName)),
      backgroundColor: errorColor,
    ));
    return;
  }
  if (fresh == null) {
    messenger.showSnackBar(SnackBar(
      content: Text(l10n.notesNoLongerExists(note.displayName)),
    ));
    return;
  }
  if (!context.mounted) return;
  final opened = fresh;

  if (opened.plain) {
    // A text file the folder asked for: read as it stands, never edited,
    // so no editor - and no markdown rendering - opens on it.
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => PlainNoteView(
        note: opened,
        onShare: () => shareNote(context, opened),
      ),
    ));
    return;
  }

  Future<void> save(String content, ExpectedContent expected) =>
      provider.saveNoteFile(opened.relativePath, content,
          expected: expected);

  // Where the preference asks for the machine's own program and this file has a
  // path to hand over with, the note opens there and the app's editor below
  // never happens: one writer of one file at a time, which is also what keeps a
  // program's write from being answered by a conflict. Where only the path
  // exists, the app's editor opens with a way out in its app bar.
  final nav = Navigator.of(context);
  final notePath = terminalPathOf(StorageService.notePath(opened.relativePath));
  if (notePath != null && context.read<ThemeProvider>().editInTerminal) {
    await nav.push(MaterialPageRoute(
        builder: (_) => terminalEditorPage(path: notePath)));
    await provider.reloadNote(opened.relativePath);
    return;
  }

  await nav.push(
    MaterialPageRoute(
      // Rebuilt with the note's latest known content, so the editor can
      // reload after an external change.
      builder: (context) => Selector<NoteFileProvider, String?>(
        selector: (_, p) => p.noteByPath(opened.relativePath)?.content,
        builder: (context, diskContent, _) => NoteEditor(
          note: opened,
          diskContent: diskContent,
          onSave: save,
          onAutoSave: save,
          onSaveCopy: (content) => provider.saveConflictCopy(
            folder: opened.folderPath,
            baseName: opened.fileName,
            content: content,
          ),
          onOpenInTerminal: notePath == null
              ? null
              : () async {
                  // The text field flushes what it holds before the program is
                  // started, and this editor goes with it: see the seam in
                  // [MarkdownEditor].
                  await nav.pushReplacement(MaterialPageRoute(
                      builder: (_) =>
                          terminalEditorPage(path: notePath)));
                  // The program wrote the file on its way out, if it wrote it:
                  // read it again rather than wait for the folder's monitor.
                  await provider.reloadNote(opened.relativePath);
                },
        ),
      ),
    ),
  );
}

/// A folder row in the notes list.
class _FolderEntry {
  final String folder;
  final int count;
  const _FolderEntry(this.folder, this.count);
}

class _FolderHeader extends StatelessWidget {
  final String folder;
  final int count;
  final bool open;
  final VoidCallback onTap;

  /// Read the folder whole, on the screen the tile opens. See
  /// [_NotesViewState._readFolder].
  final VoidCallback onLongPress;

  const _FolderHeader({
    required this.folder,
    required this.count,
    required this.open,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(open ? Icons.folder_open : Icons.folder,
          color: theme.colorScheme.primary),
      title: Text(folder, style: theme.textTheme.titleSmall),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$count', style: theme.textTheme.bodySmall),
          Icon(open ? Icons.expand_less : Icons.expand_more),
        ],
      ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

/// What Enter in the notes' search field would do, and so what the row leading
/// the list says: [opens] the note that already answers to the words, or writes
/// the one at [path] that does not.
///
/// The answer is on screen in words because one keystroke is being asked to open
/// a note and to make a file, and a person who presses Enter to see whether
/// anything matches is entitled to know which of the two they are pressing.
class _Prompt {
  final NoteFile? opens;
  final PromptPath? path;

  const _Prompt.open(NoteFile this.opens) : path = null;
  const _Prompt.create(PromptPath this.path) : opens = null;
}

/// The row that says it. Tapping it is the same act as Enter, which is the
/// point: the finger and the mouse get the prompt too, and neither of them has
/// a key to press.
class _PromptRow extends StatelessWidget {
  final _Prompt prompt;
  final VoidCallback onTap;

  const _PromptRow({required this.prompt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final opens = prompt.opens;
    // A path on both sides of the verb, because a path is what was typed: the
    // row says *create ideas/winter.md* rather than promising a word and
    // delivering one spelled as the folder's words happen to spell it.
    final label = opens != null
        ? l10n.notesPromptOpen(_listedName(opens))
        : l10n.notesPromptCreate(prompt.path!.relativePath);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(
        opens != null ? Icons.open_in_new : Icons.note_add_outlined,
        color: theme.colorScheme.primary,
      ),
      title: Text(label,
          style: theme.textTheme.titleSmall
              ?.copyWith(color: theme.colorScheme.primary)),
      onTap: onTap,
    );
  }
}

/// A note as the prompt names it: its path with the `.md` the app adds anyway
/// taken back off, and the extension a read-only text file is looked up by left
/// on.
String _listedName(NoteFile note) => note.plain
    ? note.relativePath
    : withoutMarkdownExtension(note.relativePath);

class _AddNoteDialog extends StatefulWidget {
  @override
  State<_AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends State<_AddNoteDialog> {
  final _nameController = TextEditingController();
  final _folderController = TextEditingController();
  String? _error;
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _folderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.notesAddTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: l10n.notesNameLabel,
              hintText: l10n.notesNameHint,
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _folderController,
            decoration: InputDecoration(
              labelText: l10n.notesFolderLabel,
              hintText: l10n.notesFolderHint,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: _creating ? null : _createNote,
          child: Text(l10n.notesCreate),
        ),
      ],
    );
  }

  Future<void> _createNote() async {
    final provider = context.read<NoteFileProvider>();
    // The folder's own words spell what is being named, and a file is named
    // once: the words are read before anything is written, so a note typed into
    // a folder that keeps its spaces on disk - and the folder typed with it,
    // being created by the same act - come out with them.
    final naming = await provider.noteNaming();
    // A `.md` typed into a name field is the extension the app adds anyway: the
    // note asked for is *todo*, not the *todomd* a name-cleaning that drops dots
    // would make of it. The same gate the prompt's leaf goes through.
    final name = sanitizeNoteName(
        withoutMarkdownExtension(_nameController.text.trim()), naming);
    if (name.isEmpty) return;

    final folder = sanitizeNoteFolder(_folderController.text, naming);
    final relativePath = folder.isEmpty ? '$name.md' : '$folder/$name.md';

    if (!mounted) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final created = await provider.createNoteFile(relativePath);
      if (mounted) Navigator.of(context).pop(created);
    } on FileAlreadyExistsException {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = context.l10n.notesAlreadyExists;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = context.l10n.notesCreateFailed(e.toString());
      });
    }
  }
}

class _RenameNoteDialog extends StatefulWidget {
  final NoteFile note;

  const _RenameNoteDialog({required this.note});

  @override
  State<_RenameNoteDialog> createState() => _RenameNoteDialogState();
}

class _RenameNoteDialogState extends State<_RenameNoteDialog> {
  late TextEditingController _nameController;
  String? _error;

  @override
  void initState() {
    super.initState();
    // A text file is named by the whole name on disk, extension included -
    // that is the name its own program and the folder's patterns look it up
    // by - while a note of the app's own is asked for by its *name*, the word
    // the list shows: what is typed is crossed back to a file as the folder
    // asks, so the field and the row say one thing rather than two.
    _nameController = TextEditingController(
        text: widget.note.plain
            ? widget.note.fileName
            : widget.note.displayName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.notesRenameTitle),
      content: TextField(
        controller: _nameController,
        onChanged: (_) {
          // A name tried once and refused is forgotten the moment it is edited.
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          labelText: l10n.notesNameLabel,
          helperText: widget.note.plain ? l10n.notesRenameFileHint : null,
          helperMaxLines: 3,
          errorText: _error,
          errorMaxLines: 3,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: _renameNote,
          child: Text(l10n.commonRename),
        ),
      ],
    );
  }

  void _renameNote() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty || newName == widget.note.displayName) return;

    // A text file the app only reads is named within its own kind: a `.md`
    // would hand it to the strict Markdown reader, and to the editor, which
    // read-only rules out. The reason belongs under the field, where the name
    // was typed, rather than in a snack bar three seconds later.
    if (widget.note.plain && newName.endsWith('.md')) {
      setState(() => _error = context.l10n.notesRenameNeedsOwnExtension);
      return;
    }

    final noteFileProvider =
        Provider.of<NoteFileProvider>(context, listen: false);
    final l10n = context.l10n;
    final renamed =
        await noteFileProvider.renameNoteFile(widget.note, newName);

    if (!mounted) return;

    if (renamed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.notesRenameFailed),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    Navigator.of(context).pop();
    // A name that crossed back to the file it stood on moved nothing, and the
    // person is not told a thing happened that did not.
    if (renamed.relativePath == widget.note.relativePath) return;
    // Named away from every pattern the folder asks for, a text file stays on
    // disk and leaves the list: renamed is the truth, and so is where it went.
    final offList =
        renamed.plain && !noteFileProvider.folderAsksFor(renamed.relativePath);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(offList
            ? l10n.notesRenamedOffList(renamed.displayName)
            : l10n.notesRenamed(renamed.displayName)),
      ),
    );
  }
}
