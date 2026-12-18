import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/providers/daily_file_provider.dart';
import 'package:planetxt/providers/directory_provider.dart';
import 'package:planetxt/providers/note_file_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/file_store/saf_file_store.dart';
import 'package:planetxt/services/storage_service.dart';
import 'package:provider/provider.dart';

class StorageSection extends StatelessWidget {
  const StorageSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final hasCustom = themeProvider.customStoragePath != null ||
            themeProvider.storageTreeUri != null;
        return Column(
          children: [
            _storageTile(context, themeProvider, hasCustom),
            _dailiesTile(context, themeProvider, hasCustom),
            _backlogTile(context, themeProvider, hasCustom),
          ],
        );
      },
    );
  }

  Widget _storageTile(
      BuildContext context, ThemeProvider themeProvider, bool hasCustom) {
    return ListTile(
      leading: const Icon(Icons.folder),
      title: Text(context.l10n.storageLocationTitle),
      subtitle: Text(hasCustom
          ? themeProvider.getDisplayStoragePath()
          : context.l10n.storageDefaultDisplay),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasCustom)
            IconButton(
              onPressed: () => _resetStorageLocation(context, themeProvider),
              icon: const Icon(Icons.refresh),
              tooltip: context.l10n.storageResetTooltip,
            ),
          const Icon(Icons.arrow_forward_ios),
        ],
      ),
      onTap: () => _showStorageLocationDialog(context, themeProvider),
    );
  }

  /// The folder of the days' files, settable only once the storage folder
  /// itself is a custom one - the dailies live inside it, relative to it.
  Widget _dailiesTile(
      BuildContext context, ThemeProvider themeProvider, bool hasCustom) {
    final dailies = themeProvider.customDailiesPath;
    return ListTile(
      enabled: hasCustom,
      leading: const Icon(Icons.today),
      title: Text(context.l10n.storageDailiesTitle),
      subtitle: Text(dailies ??
          context.l10n
              .storageDailiesSubtitleDefault(StorageService.dailiesDirName)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dailies != null) const Icon(Icons.check, color: Colors.green),
          if (dailies != null)
            IconButton(
              onPressed: () => _resetDailiesFolder(context, themeProvider),
              icon: const Icon(Icons.refresh),
              tooltip: context.l10n.storageResetTooltip,
            ),
          const Icon(Icons.arrow_forward_ios),
        ],
      ),
      onTap: () => _showDailiesDialog(context, themeProvider),
    );
  }

  /// Type the dailies folder. As in the storage dialog, the switch runs
  /// with the section's context once the dialog closed.
  void _showDailiesDialog(
      BuildContext context, ThemeProvider themeProvider) {
    final l10n = context.l10n;
    final current = themeProvider.customDailiesPath ?? '';
    final controller = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.storageDailiesTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.storageDailiesHint,
                  style: Theme.of(dialogContext).textTheme.bodySmall),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.storageDailiesFieldLabel,
                  hintText: l10n.storageDailiesExample,
                  helperText: l10n
                      .storageDailiesHelper(StorageService.dailiesDirName),
                  border: const OutlineInputBorder(),
                ),
                style:
                    const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonCancel),
          ),
          if (current.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _resetDailiesFolder(context, themeProvider);
              },
              child: Text(l10n.storageDailiesDefaultButton),
            ),
          TextButton(
            onPressed: () => _saveDailiesFolder(context, dialogContext,
                themeProvider, controller.text),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }

  Future<void> _saveDailiesFolder(BuildContext context,
      BuildContext dialogContext, ThemeProvider themeProvider,
      String raw) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    String? folder;
    try {
      folder = StorageService.normalizeDailiesSubPath(raw);
    } on FormatException {
      // The folder says nothing of itself: leave the dialog open for a fix.
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.storageDailiesInvalid(raw.trim())),
        backgroundColor: errorColor,
      ));
      return;
    }
    Navigator.of(dialogContext).pop();
    if (folder == themeProvider.customDailiesPath) return;
    await themeProvider.setCustomDailiesPath(folder);
    if (!context.mounted) return;
    await reinitializeStorage(context);
    messenger.showSnackBar(SnackBar(
      content: Text(
          l10n.storageDailiesChanged(folder ?? StorageService.dailiesDirName)),
    ));
  }

  /// Move the days back into the default folder.
  Future<void> _resetDailiesFolder(
      BuildContext context, ThemeProvider themeProvider) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await themeProvider.setCustomDailiesPath(null);
    if (!context.mounted) return;
    await reinitializeStorage(context);
    messenger.showSnackBar(SnackBar(
      content:
          Text(l10n.storageDailiesResetDone(StorageService.dailiesDirName)),
    ));
  }

  // --- the file of what has no day yet ------------------------------------

  /// The pile's file. A path inside the storage root like the days' folder is,
  /// so it is settable once a storage folder is chosen - and there is a second
  /// reason to have chosen one: this is the file other programs write to, and
  /// an app's private folder of a phone keeps them out.
  ///
  /// A file the monitor does not pass is marked rather than refused, and the
  /// mark says what it costs. Choosing the place is often deliberate - a
  /// `notes/` folder a sync carries, an `Inbox.md` a script is pointed at -
  /// and a setting that argued back each time would be a setting that got
  /// worked around.
  Widget _backlogTile(
      BuildContext context, ThemeProvider themeProvider, bool hasCustom) {
    final l10n = context.l10n;
    final service = StorageService();
    final named = themeProvider.backlogFile;
    return ListTile(
      enabled: hasCustom,
      leading: const Icon(Icons.inbox_outlined),
      title: Text(l10n.storageBacklogTitle),
      subtitle: Text(named ??
          l10n.storageBacklogSubtitleDefault(service.backlogRelPath)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (named != null) const Icon(Icons.check, color: Colors.green),
          if (!service.backlogIsUnderWatch)
            Tooltip(
              message: l10n.storageBacklogUnwatched(service.backlogRelPath),
              child: const Icon(Icons.visibility_off_outlined),
            ),
          if (named != null)
            IconButton(
              onPressed: () => _resetBacklogFile(context, themeProvider),
              icon: const Icon(Icons.refresh),
              tooltip: l10n.storageResetTooltip,
            ),
          const Icon(Icons.arrow_forward_ios),
        ],
      ),
      onTap: () => _showBacklogDialog(context, themeProvider),
    );
  }

  /// Type the file the lines with no day wait in. The word goes to the
  /// folder's own config, as every word that describes the files does.
  void _showBacklogDialog(
      BuildContext context, ThemeProvider themeProvider) {
    final l10n = context.l10n;
    final current = themeProvider.backlogFile ?? '';
    final controller = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.storageBacklogTitle),
        content: SizedBox(
          width: double.maxFinite,
          // Read rather than crammed: a phone gives this dialog a few
          // lines, and the reason a place costs something is worth the
          // scroll it might need.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.storageBacklogHint,
                    style: Theme.of(dialogContext).textTheme.bodySmall),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.storageBacklogFieldLabel,
                    hintText: l10n.storageBacklogExample,
                    helperText: l10n
                        .storageBacklogHelper(StorageService().backlogRelPath),
                    border: const OutlineInputBorder(),
                  ),
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 12),
                ),
                // Said while the place is being typed rather than after the
                // save that chose it: a count that seems to lag its file is
                // believed to be broken, and this is the reason it can.
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, child) =>
                      _typedFileIsOutEarshot(value.text)
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.visibility_off_outlined,
                                      size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l10n.storageBacklogUnwatched(
                                          _typedOrCurrent(value.text)),
                                      style: Theme.of(dialogContext)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonCancel),
          ),
          if (current.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _resetBacklogFile(context, themeProvider);
              },
              child: Text(l10n.storageBacklogDefaultButton),
            ),
          TextButton(
            onPressed: () => _saveBacklogFile(
                context, dialogContext, themeProvider, controller.text),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }

  /// The file the field holds, as the pile's path, for the warning's words.
  /// Empty answers with the default, which is what an empty field means.
  static String _typedOrCurrent(String raw) {
    final typed = StorageService.normalizeBacklogFile(raw);
    return typed ?? StorageService().backlogRelPath;
  }

  /// Whether what is being typed would put the pile where the monitor's beat
  /// does not pass. A word the path rule refuses is not asked about: the save
  /// says what is wrong with it in plainer words.
  static bool _typedFileIsOutEarshot(String raw) {
    try {
      return !StorageService.isUnderWatch(_typedOrCurrent(raw),
          dailiesRel: StorageService().dailiesRelDir);
    } on FormatException {
      return false;
    }
  }

  Future<void> _saveBacklogFile(BuildContext context,
      BuildContext dialogContext, ThemeProvider themeProvider,
      String raw) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    String? file;
    try {
      file = StorageService.normalizeBacklogFile(raw);
    } on FormatException {
      // The word says nothing of itself: leave the dialog open for a fix.
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.storageBacklogInvalid(raw.trim())),
        backgroundColor: errorColor,
      ));
      return;
    }
    Navigator.of(dialogContext).pop();
    if (file == themeProvider.backlogFile) return;
    if (!await themeProvider.setBacklogFile(file)) {
      // This word lives in the folder and nowhere else, so a folder that
      // could not be written kept the pile where it was. Say that rather
      // than let a setting that went nowhere look like a pile that moved.
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.storageBacklogUnwritten),
        backgroundColor: errorColor,
      ));
      return;
    }
    if (!context.mounted) return;
    await reinitializeBacklog(context);
    messenger.showSnackBar(SnackBar(
      content: Text(l10n.storageBacklogChanged(
          file ?? StorageService().backlogRelPath)),
    ));
  }

  /// Put the pile back beside the days.
  Future<void> _resetBacklogFile(
      BuildContext context, ThemeProvider themeProvider) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    if (!await themeProvider.setBacklogFile(null)) {
      // Unsaying a word is as much a write as saying one, and the folder is
      // the only place the word was ever kept.
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.storageBacklogUnwritten),
        backgroundColor: errorColor,
      ));
      return;
    }
    if (!context.mounted) return;
    await reinitializeBacklog(context);
    messenger.showSnackBar(SnackBar(
      content: Text(
          l10n.storageBacklogResetDone(StorageService().backlogRelPath)),
    ));
  }

  void _showStorageLocationDialog(
      BuildContext context, ThemeProvider themeProvider) {
    final hasCustom = themeProvider.customStoragePath != null ||
        themeProvider.storageTreeUri != null;
    // Storage is switched with the section's context, after the dialog
    // closed: the dialog's own context unmounts during the switch.
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.storageChooseTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.storageChoosePrompt,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              Platform.isAndroid
                  ? l10n.storageChooseHintAndroid
                  : l10n.storageChooseHintOther,
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.folder_special),
              title: Text(l10n.storageDefaultTitle),
              subtitle: Text(defaultLocationDescription(l10n)),
              trailing: !hasCustom
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () async {
                Navigator.of(dialogContext).pop();
                await themeProvider.setStorageTree(null, null);
                if (!context.mounted) return;
                await reinitializeStorage(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_open),
              title: Text(l10n.storageCustomTitle),
              subtitle: Text(l10n.storageCustomSubtitle),
              trailing: hasCustom
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () {
                Navigator.of(dialogContext).pop();
                pickCustomFolder(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonCancel),
          ),
        ],
      ),
    );
  }

  /// What the default location means for the user's files.
  static String defaultLocationDescription(AppLocalizations l10n) =>
      Platform.isAndroid
          ? l10n.storageDefaultDescriptionAndroid
          : l10n.storageDefaultDescriptionOther;

  /// Let the user pick a storage folder and switch to it. [context] must
  /// outlive the picker - not a dialog's context. Returns whether the
  /// storage location changed.
  static Future<bool> pickCustomFolder(BuildContext context) async {
    final themeProvider = context.read<ThemeProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    final l10n = context.l10n;
    try {
      final String location;
      if (Platform.isAndroid) {
        // System folder picker; the returned document-tree URI carries a
        // persistable read/write grant - no storage permission involved.
        final treeUri = await SafFileStore.pickTree();
        if (treeUri == null) return false; // cancelled

        location = await SafFileStore.treeDisplayName(treeUri);
        await themeProvider.setStorageTree(treeUri, location);
      } else {
        // Desktop / iOS: raw filesystem path.
        final selected = await getDirectoryPath();
        if (selected == null) return false;
        try {
          final testFile = File('$selected/.test_write');
          await testFile.writeAsString('test');
          await testFile.delete();
        } catch (e) {
          messenger.showSnackBar(SnackBar(
            content: Text(l10n.storageCannotWrite(selected, '$e')),
            backgroundColor: errorColor,
            duration: const Duration(seconds: 5),
          ));
          return false;
        }
        location = selected;
        await themeProvider.setStoragePath(selected);
      }

      if (!context.mounted) return true;
      await reinitializeStorage(context);
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.storageChanged(location)),
        action: SnackBarAction(label: l10n.commonOk, onPressed: () {}),
      ));
      return true;
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.storagePickError('$e')),
        backgroundColor: errorColor,
      ));
      return false;
    }
  }

  void _resetStorageLocation(
      BuildContext context, ThemeProvider themeProvider) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.storageResetTitle),
        content: Text(l10n.storageResetConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final treeUri = themeProvider.storageTreeUri;
              await themeProvider.setStorageTree(null, null);
              // Release the now-unused grant (best effort).
              if (treeUri != null) {
                try {
                  await SafFileStore.releaseTree(treeUri);
                } catch (_) {}
              }
              if (!context.mounted) return;
              await reinitializeStorage(context);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.storageResetDone)),
                );
              }
            },
            child: Text(l10n.storageResetButton),
          ),
        ],
      ),
    );
  }

  /// The pile has another home: the storage service is asked again for its
  /// place, the monitor forgets the stamp of the file it was watching - so the
  /// new one is read rather than compared with the old - and the tab's count
  /// comes from the file the folder now names. The days and the notes did not
  /// move, which is the whole difference from [reinitializeStorage]: a small
  /// file of thoughts changing address is no reason to read the app's history
  /// again.
  static Future<void> reinitializeBacklog(BuildContext context) async {
    // Looked up before the first await, as there: [context] may unmount
    // while the storage is being asked again.
    final directoryProvider = context.read<DirectoryProvider>();
    final backlogProvider = context.read<BacklogProvider>();
    await directoryProvider.initializeDirectories(context);
    await FileMonitorService().reinitialize();
    unawaited(backlogProvider.refresh());
  }

  /// Switch every provider to the storage location now configured.
  static Future<void> reinitializeStorage(BuildContext context) async {
    // Looked up before the first await: [context] may unmount meanwhile,
    // and the reloads below must still run.
    final directoryProvider = context.read<DirectoryProvider>();
    final dailyProvider = context.read<DailyFileProvider>();
    final noteProvider = context.read<NoteFileProvider>();
    final backlogProvider = context.read<BacklogProvider>();
    await directoryProvider.initializeDirectories(context);
    // Re-attach the file monitor to the new root (watch vs polling may
    // differ between io and SAF roots).
    await FileMonitorService().reinitialize();
    // Force-reload from the new root; the in-memory and disk caches still
    // hold the previous folder's content. Runs in the background - the
    // "building cache" banner covers the wait.
    unawaited(dailyProvider.loadDailyFiles(forceReload: true));
    unawaited(noteProvider.loadNoteFiles(forceReload: true));
    // One small file, read rather than cached, so the dot on its tab speaks
    // of the new folder rather of the one that was just left behind.
    unawaited(backlogProvider.refresh());
  }
}
