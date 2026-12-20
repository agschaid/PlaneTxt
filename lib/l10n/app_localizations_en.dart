// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonRename => 'Rename';

  @override
  String get commonShare => 'Share';

  @override
  String get commonArchive => 'Archive';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonDismiss => 'Dismiss';

  @override
  String get commonOk => 'OK';

  @override
  String get commonClose => 'Close';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonError => 'Error';

  @override
  String get prefsDebugToolsShown => 'Debug tools shown at the bottom';

  @override
  String get prefsDebugToolsHidden => 'Debug tools hidden';

  @override
  String get prefsSectionAppearance => 'Appearance';

  @override
  String get prefsSectionReminders => 'Reminders';

  @override
  String get prefsSectionStorage => 'Storage';

  @override
  String get prefsSectionDailyFiles => 'Daily Files';

  @override
  String get prefsSectionHeaders => 'Header Preferences';

  @override
  String get prefsSectionContent => 'Content';

  @override
  String get prefsSectionWidgetHealth => 'Widget Health';

  @override
  String get prefsSectionAbout => 'About';

  @override
  String get prefsWidgetDarkTheme => 'Widget Dark Theme';

  @override
  String get prefsWidgetDarkThemeSubtitle =>
      'Use dark theme for home screen widget';

  @override
  String get prefsWidgetTransparency => 'Widget Transparency';

  @override
  String prefsWidgetOpacity(int percent) {
    return '$percent% opaque';
  }

  @override
  String prefsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get prefsWidgetTextSize => 'Widget Text Size';

  @override
  String get prefsDailyTemplateTitle => 'Daily File Template';

  @override
  String get prefsDailyTemplateNone => 'No template set';

  @override
  String get prefsDailyTemplateSet => 'Template configured';

  @override
  String get prefsDailyTemplateDescription =>
      'Set a template that will be used when creating new daily files. You can use Markdown syntax.';

  @override
  String get prefsDailyFileNameTitle => 'Daily File Name';

  @override
  String get prefsDailyFileNameDescription =>
      'Name the file of each day. Use YYYY for the year, MM for the month and DD for the day; anything else is kept as written. A / files the day into folders, like YYYY/MM/DD.';

  @override
  String get prefsDailyFileNameLabel => 'Name Template';

  @override
  String prefsDailyFileNameToday(String fileName) {
    return 'Today: $fileName';
  }

  @override
  String get prefsDailyFileNameNote =>
      'The days that already have a file keep it: only the days written from now on take the new name.';

  @override
  String get prefsVersion => 'Version';

  @override
  String get prefsVersionUnknown => 'Unknown';

  @override
  String get prefsAboutTitle => 'About PlaneTxt';

  @override
  String get prefsAboutSubtitle =>
      'A future proof opinionated software to manage your life in plaintext';

  @override
  String get prefsAboutDescription =>
      'A future proof opinionated software written with Flutter to manage your life in plaintext: todo, agenda, journal and notes.';

  @override
  String get prefsAboutApproach =>
      'By using a more structured yet flexible approach with dailies Markdown files instead of a calendar.txt and todo.txt, PlaneTxt provides a more efficient, scalable, and user-friendly experience.';

  @override
  String get themeModeTitle => 'Theme Mode';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get themeModeDialogTitle => 'Choose Theme';

  @override
  String get themeModeSystemDescription => 'Follow system setting';

  @override
  String get themeModeLightDescription => 'Always use light theme';

  @override
  String get themeModeDarkDescription => 'Always use dark theme';

  @override
  String themeModeFromFile(String mode) {
    return '$mode, decided by a file';
  }

  @override
  String get themeFileTitle => 'Theme File';

  @override
  String get themeFileUnset => 'No file';

  @override
  String get themeRuleDialogTitle => 'Light or Dark From a File';

  @override
  String get themeRuleExplanation =>
      'A computer of this kind cannot hear that the desktop went dark. Name the file your own script writes, say which theme a match brings, and give the pattern the file\'s first line must match. With no file at that name, or no pattern that compiles, the file says nothing and the choice above keeps answering.';

  @override
  String themeFileReads(String path) {
    return 'Reads $path';
  }

  @override
  String get themeFileClear => 'Use no file';

  @override
  String get themeFileWaitsPattern =>
      'The file decides nothing until a pattern is set';

  @override
  String themeFileWaitsFile(String path) {
    return 'Nothing to read: no file at $path';
  }

  @override
  String get themeTriggerTitle => 'Theme Trigger';

  @override
  String get themeTriggerDark => 'Dark';

  @override
  String get themeTriggerDarkDescription =>
      'A first line that matches makes the theme dark, everything else makes it light';

  @override
  String get themeTriggerLight => 'Light';

  @override
  String get themeTriggerLightDescription =>
      'A first line that matches makes the theme light, everything else makes it dark';

  @override
  String get themeRegexTitle => 'Theme Pattern';

  @override
  String get themeRegexDialogTitle => 'Pattern the First Line Must Match';

  @override
  String get themeRegexExplanation =>
      'A regular expression tried against the file\'s first line, with the spaces and the newline a script leaves taken off it, and its case kept - write (?i) at the front when the case should not matter. Until a pattern that compiles is written here, the file decides nothing.';

  @override
  String get themeRegexNotSound => 'Not a valid regular expression';

  @override
  String get themeRegexWouldDark =>
      'Right now, this pattern makes the app dark';

  @override
  String get themeRegexWouldLight =>
      'Right now, this pattern makes the app light';

  @override
  String get themeColorTitle => 'Color Theme';

  @override
  String get themeColorDialogTitle => 'Choose Color Theme';

  @override
  String get themeDescriptionGruvbox => 'Retro groove color scheme';

  @override
  String get themeDescriptionNord => 'Arctic, north-bluish color palette';

  @override
  String get themeDescriptionAdwaita => 'GNOME default theme';

  @override
  String get themeDescriptionMonokai => 'Classic monokai color scheme';

  @override
  String get themeDescriptionEverforest =>
      'Comfortable and pleasant color scheme';

  @override
  String get themeDescriptionSolarized =>
      '\"Precision colors for machines and people\": the published palette, in both its themes';

  @override
  String get headersTodoTitle => 'Todo Header Pattern';

  @override
  String get headersTodoDescription =>
      'Set a regex pattern to match the header where todos should be inserted.';

  @override
  String get headersTodoExample =>
      'Matches \"# Todos\", \"# ✅ Todos\", \"# Tasks\", etc.';

  @override
  String get headersEventTitle => 'Event Header Pattern';

  @override
  String get headersEventDescription =>
      'Set a regex pattern to match the header where events should be inserted.';

  @override
  String get headersEventExample =>
      'Matches \"# Events\", \"# 📅 Events\", \"# Today\'s Events\", etc.';

  @override
  String get headersLogTitle => 'Log Header Pattern';

  @override
  String get headersLogDescription =>
      'Set a regex pattern to match the header where log entries should be inserted.';

  @override
  String get headersLogExample =>
      'Matches \"# Logs\", \"# 📝 Logs\", \"# Journal\", etc.';

  @override
  String get headersNotesTitle => 'Notes Header Pattern';

  @override
  String get headersNotesDescription =>
      'Set a regex pattern to match the chapter where the notes of a day are kept.';

  @override
  String get headersNotesExample =>
      'Matches \"# Notes\", \"# 🗒️ Notes\", \"# Ideas\", etc.';

  @override
  String get headersNoPattern => 'No pattern set';

  @override
  String headersPattern(String regex) {
    return 'Pattern: $regex';
  }

  @override
  String get headersExamplePatterns => 'Example patterns:';

  @override
  String get headersRegexLabel => 'Regex Pattern';

  @override
  String get headersRegexHelper => 'Use regex syntax. ^ matches start of line.';

  @override
  String get headersSaved => 'Pattern saved successfully';

  @override
  String headersInvalid(String error) {
    return 'Invalid regex pattern: $error';
  }

  @override
  String chapterAtLine(String chapter, int line) {
    return '$chapter · line $line';
  }

  @override
  String chapterNoHeader(String chapter) {
    return '$chapter · no header';
  }

  @override
  String get chaptersFix => 'Fix headers';

  @override
  String chaptersFixed(String chapters) {
    return 'Headers were added to the day: $chapters';
  }

  @override
  String get shapeSound =>
      'These settings add up: a day that lost one of the four chapters is grown its header.';

  @override
  String shapeVerdictAbsent(String chapter) {
    return '$chapter: the template holds no header the pattern finds, so a day that lost it cannot be grown one.';
  }

  @override
  String shapeVerdictWrongLevel(String chapter, int line, String header) {
    return '$chapter: line $line of the template, $header, is a chapter under another chapter, which is not where a day holds its chapters.';
  }

  @override
  String shapeVerdictShared(
      String chapter, int line, String header, String other) {
    return '$chapter: line $line of the template, $header, answers to $other first, so it would be grown for that chapter and leave this one missing.';
  }

  @override
  String shapeVerdictAmbiguous(String chapter, int line, String header) {
    return '$chapter: two chapters of the template answer to this pattern; only line $line, $header, is grown.';
  }

  @override
  String shapeVerdictBroken(String chapter) {
    return '$chapter: this pattern is no expression at all, so nothing counts as this chapter and nothing can be grown for it.';
  }

  @override
  String get contentNotesInChapterTitle =>
      'Limit unmarked notes to the Notes chapter';

  @override
  String get contentNotesInChapterSubtitle =>
      'A line without & is a note only under the Notes chapter and its sub-chapters. Elsewhere it is prose, which the day shows nowhere but the editor.';

  @override
  String get remindersTitle => 'Event reminders';

  @override
  String get remindersOff => 'Off';

  @override
  String get remindersAtStart => 'When the event starts';

  @override
  String get remindersOneHourBefore => '1 hour before';

  @override
  String remindersMinutesBefore(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes before',
      one: '1 minute before',
    );
    return '$_temp0';
  }

  @override
  String get allDayRemindersTitle => 'All day events';

  @override
  String get allDayRemindersNone => 'None';

  @override
  String allDayRemindersEveryDay(String time) {
    return 'Every day at $time';
  }

  @override
  String get storageLocationTitle => 'Storage Location';

  @override
  String get storageDefaultDisplay => 'Default (App Documents/Org)';

  @override
  String get storageResetTooltip => 'Reset to default';

  @override
  String get storageChooseTitle => 'Choose Storage Location';

  @override
  String get storageChoosePrompt =>
      'Select where you want to store your PlaneTxt files:';

  @override
  String get storageChooseHintAndroid =>
      'Pick a folder synced by Syncthing, Dropbox, etc. to access your files from other devices. No special permission is required.';

  @override
  String get storageChooseHintOther =>
      'Pick any folder to share your files with other tools.';

  @override
  String get storageDefaultTitle => 'Default Location';

  @override
  String get storageDefaultDescriptionAndroid =>
      'Private to PlaneTxt: sync apps cannot see it, and uninstalling the app deletes it';

  @override
  String get storageDefaultDescriptionOther =>
      'The Org folder in your Documents';

  @override
  String get storageCustomTitle => 'Custom Folder';

  @override
  String get storageCustomSubtitle => 'Choose a folder (e.g. a synced one)';

  @override
  String storageCannotWrite(String path, String error) {
    return 'Cannot write to $path: $error\nThe storage location was not changed.';
  }

  @override
  String storageChanged(String location) {
    return 'Storage location changed to: $location';
  }

  @override
  String storagePickError(String error) {
    return 'Error selecting folder: $error';
  }

  @override
  String get storageResetTitle => 'Reset Storage Location';

  @override
  String get storageResetConfirm =>
      'Are you sure you want to reset the storage location to the default folder?';

  @override
  String get storageResetButton => 'Reset';

  @override
  String get storageResetDone => 'Storage location reset to default';

  @override
  String get storageDailiesTitle => 'Custom Dailies Folder';

  @override
  String storageDailiesSubtitleDefault(String folder) {
    return 'Default: $folder folder in the storage folder';
  }

  @override
  String get storageDailiesHint =>
      'Folder for the day files, relative to the storage folder. It may sit inside the notes folder: your days then show up as notes too.';

  @override
  String get storageDailiesFieldLabel => 'Relative folder';

  @override
  String get storageDailiesExample => 'notes/Dailies';

  @override
  String storageDailiesHelper(String folder) {
    return 'Leave empty to use the default $folder folder';
  }

  @override
  String storageDailiesInvalid(String path) {
    return '“$path” is not a folder inside the storage folder';
  }

  @override
  String storageDailiesChanged(String folder) {
    return 'Dailies folder changed to: $folder';
  }

  @override
  String storageDailiesResetDone(String folder) {
    return 'Days live in the default $folder folder again';
  }

  @override
  String get storageDailiesDefaultButton => 'Use default';

  @override
  String get storageBacklogTitle => 'Backlog File';

  @override
  String storageBacklogSubtitleDefault(String path) {
    return 'With the days: $path';
  }

  @override
  String get storageBacklogHint =>
      'The file the lines with no day wait in, relative to the storage folder. Other programs write to it too.';

  @override
  String get storageBacklogFieldLabel => 'Relative file';

  @override
  String get storageBacklogExample => 'Inbox.md';

  @override
  String storageBacklogHelper(String path) {
    return 'Leave empty to keep it with the days, in $path';
  }

  @override
  String storageBacklogUnwatched(String path) {
    return '$path is outside the days\' folder, which is what the app watches: a line another program writes there is seen when the app next looks, not at once.';
  }

  @override
  String storageBacklogInvalid(String path) {
    return '“$path” is not a file inside the storage folder';
  }

  @override
  String get storageBacklogUnwritten =>
      'The folder\'s config could not be written, so the backlog stays where it was';

  @override
  String storageBacklogChanged(String path) {
    return 'The backlog now waits in: $path';
  }

  @override
  String storageBacklogResetDone(String path) {
    return 'The backlog is back with the days, in $path';
  }

  @override
  String get storageBacklogDefaultButton => 'Use the days\' folder';

  @override
  String get notesSearchHint => 'Search, or type a name and press Enter';

  @override
  String get notesAddButton => 'Add Note';

  @override
  String get notesEmpty => 'No notes yet';

  @override
  String get notesNoneFound => 'No notes found';

  @override
  String get notesEmptyHint => 'Tap the + button to create your first note';

  @override
  String get notesNoneFoundHint => 'Try a different search term';

  @override
  String notesPromptCreate(String path) {
    return 'Create $path';
  }

  @override
  String notesPromptOpen(String name) {
    return 'Open $name';
  }

  @override
  String notesPromptCreated(String path) {
    return 'Created $path';
  }

  @override
  String notesPromptNotEmpty(String name) {
    return '\"$name\" has something in it, so it stays';
  }

  @override
  String notesCopiedToClipboard(String name) {
    return '\"$name\" copied to the clipboard';
  }

  @override
  String notesShareFailed(String error) {
    return 'Could not share: $error';
  }

  @override
  String notesMovedTo(String name, String path) {
    return '\"$name\" moved to $path';
  }

  @override
  String notesRestoreFailed(String error) {
    return 'Could not restore: $error';
  }

  @override
  String notesArchiveFailed(String error) {
    return 'Could not archive: $error';
  }

  @override
  String get notesDeleteTitle => 'Delete Note';

  @override
  String notesDeleteConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String notesDeleteFailed(String error) {
    return 'Could not delete: $error';
  }

  @override
  String notesUnreadable(String name) {
    return '\"$name\" could not be read (is it valid UTF-8 text?). It was left untouched.';
  }

  @override
  String get notesPlainReadonly =>
      'A text file from the notes folder: the app reads it and searches it, never edits it.';

  @override
  String notesNoLongerExists(String name) {
    return '\"$name\" no longer exists';
  }

  @override
  String get notesAddTitle => 'Add Note';

  @override
  String get notesNameLabel => 'Note Name';

  @override
  String get notesNameHint => 'Enter note name';

  @override
  String get notesFolderLabel => 'Folder (optional)';

  @override
  String get notesFolderHint => 'e.g., Work, Personal';

  @override
  String get notesCreate => 'Create';

  @override
  String get notesAlreadyExists => 'A note with this name already exists';

  @override
  String notesCreateFailed(String error) {
    return 'Could not create the note: $error';
  }

  @override
  String get notesRenameTitle => 'Rename Note';

  @override
  String notesRenamed(String name) {
    return 'Note renamed to \"$name\"';
  }

  @override
  String get notesRenameFailed =>
      'Failed to rename note. A file with that name may already exist.';

  @override
  String get notesRenameFileHint =>
      'Its name on disk, extension included: the app renames the file and never writes in it.';

  @override
  String get notesRenameNeedsOwnExtension =>
      'A read-only text file keeps an extension of its own: it cannot become a note here.';

  @override
  String notesRenamedOffList(String name) {
    return '\"$name\" is renamed - a name the folder\'s settings do not ask for, so it stays on disk and leaves this list.';
  }

  @override
  String get noteItemEmpty => 'Empty note';

  @override
  String get editorNoteHint =>
      'Write your note here...\n\nYou can use Markdown syntax:\n# Header\n**bold** *italic*\n- bullet list\n1. numbered list\n- [ ] todo item';

  @override
  String get editorNoteSaved => 'Note saved';

  @override
  String editorDailyTitle(String date) {
    return 'Daily Notes - $date';
  }

  @override
  String get editorDailyHint =>
      'Write your daily notes here...\n\nYou can use Markdown syntax:\n# Header\n- @09:30 event\n- [ ] todo item\n**bold** *italic*\n- bullet list\n1. numbered list';

  @override
  String get editorDailySaved => 'Daily notes saved';

  @override
  String editorAutosaveFailed(String error) {
    return 'Autosave failed: $error';
  }

  @override
  String editorSaveFailed(String error) {
    return 'Save failed: $error';
  }

  @override
  String editorSaveCopyFailed(String error) {
    return 'Could not save your version: $error';
  }

  @override
  String get editorBold => 'Bold';

  @override
  String get editorItalic => 'Italic';

  @override
  String get editorHeader => 'Header';

  @override
  String get editorBulletList => 'Bullet List';

  @override
  String get editorNumberedList => 'Numbered List';

  @override
  String get editorToggleTodo => 'Toggle Todo';

  @override
  String get editorTodoItem => 'Todo Item';

  @override
  String get editorInsertTime => 'Insert Time';

  @override
  String get editorCode => 'Code';

  @override
  String get editorContentSaved => 'Content saved';

  @override
  String get editorSelectTime => 'Select time:';

  @override
  String editorTimePreview(String inserted) {
    return 'Preview: $inserted';
  }

  @override
  String get editorInsert => 'Insert';

  @override
  String get editorConflictTitle => 'File changed outside PlaneTxt';

  @override
  String get editorConflictDeleted =>
      'Another app or a sync tool deleted this file while you were editing it.';

  @override
  String get editorConflictChanged =>
      'Another app or a sync tool changed this file while you were editing it.';

  @override
  String get editorConflictKeepBothHint =>
      '\"Keep both\" saves your version as a separate note.';

  @override
  String get editorConflictDiscardMine => 'Discard mine';

  @override
  String get editorConflictLoadTheirs => 'Load theirs';

  @override
  String get editorConflictKeepBoth => 'Keep both';

  @override
  String get editorConflictRecreateWithMine => 'Recreate with mine';

  @override
  String get editorConflictKeepMine => 'Keep mine';

  @override
  String get searchHint => 'Search days, the backlog and notes';

  @override
  String get searchPrompt => 'Type to search';

  @override
  String get searchNoResults => 'No results';

  @override
  String markdownOpenFailed(String link) {
    return 'Could not open $link';
  }

  @override
  String get conflictTitle => 'Sync conflicts';

  @override
  String get conflictNoneLeft => 'No conflicting versions left.';

  @override
  String conflictHeader(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count files changed in two places at once. Open one to compare both versions and keep what you need.',
      one:
          'One file changed in two places at once. Open it to compare both versions and keep what you need.',
    );
    return '$_temp0';
  }

  @override
  String conflictUnreadable(String error) {
    return 'This copy can\'t be read: $error';
  }

  @override
  String get conflictCurrentGone =>
      'The file this copy was made from is gone. Keep the copy to put it back, or drop it.';

  @override
  String get conflictSameText =>
      'Both versions hold the same text, so the copy can be dropped.';

  @override
  String get conflictDiffLegend =>
      'Lines only in the copy are marked +, lines only in the current file are marked -.';

  @override
  String get conflictCurrentFile => 'Current file';

  @override
  String get conflictCopy => 'Copy';

  @override
  String get conflictKeepBoth => 'Keep both';

  @override
  String get conflictDropCopy => 'Drop the copy';

  @override
  String get conflictKeepCurrent => 'Keep the current file';

  @override
  String get conflictKeepCopy => 'Keep the copy';

  @override
  String get conflictCopyDeleted => 'Copy deleted';

  @override
  String conflictCopyKeptAs(String path) {
    return 'Copy kept as $path';
  }

  @override
  String conflictCannotResolve(String error) {
    return 'The conflict can\'t be resolved: $error';
  }

  @override
  String get mainNavCalendar => 'Calendar';

  @override
  String get mainNavNotes => 'Notes';

  @override
  String get mainNavSettings => 'Settings';

  @override
  String get mainStorageChoiceTitle => 'Where should your files live?';

  @override
  String get mainStorageChoiceBody =>
      'PlaneTxt keeps your days and notes as plain Markdown files.\n\nPick a folder shared by a sync app (Syncthing, Dropbox, ...) to reach them from your other devices. By default they stay private to PlaneTxt: sync apps cannot see them, and uninstalling the app deletes them.\n\nYou can change this later in Settings.';

  @override
  String get mainKeepDefault => 'Keep default';

  @override
  String get mainChooseFolder => 'Choose a folder';

  @override
  String get mainStorageLost =>
      'Your storage folder can\'t be reached (deleted, moved, or access revoked). Until you select it again, changes are saved to the app\'s private folder and won\'t sync.';

  @override
  String get mainLater => 'Later';

  @override
  String get mainSelectFolder => 'Select folder';

  @override
  String mainConflictCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files have two conflicting versions.',
      one: 'A file has two conflicting versions.',
    );
    return '$_temp0';
  }

  @override
  String get mainResolve => 'Resolve';

  @override
  String get mainBuildingCache => 'Building cache...';

  @override
  String mainBuildingCacheProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Building cache... $done/$total files',
      one: 'Building cache... $done/$total file',
    );
    return '$_temp0';
  }

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarSearchTooltip => 'Search days and notes';

  @override
  String get calendarQuickAddTooltip => 'Quick add event or todo';

  @override
  String get calendarEditTooltip => 'Edit daily notes';

  @override
  String get calendarMoreTooltip => 'More';

  @override
  String get calendarCarryOverMenu => 'Carry over undone todos';

  @override
  String get calendarWeekReviewMenu => 'Week review';

  @override
  String calendarUndoneOn(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count todos left undone on $day',
      one: '1 todo left undone on $day',
    );
    return '$_temp0';
  }

  @override
  String get calendarCarryOver => 'Carry over';

  @override
  String get calendarNothingToday => 'Nothing planned yet today';

  @override
  String get calendarNothingThisDay => 'Nothing for this day';

  @override
  String get calendarStartDay => 'Start the day';

  @override
  String get calendarWriteDay => 'Write this day';

  @override
  String get calendarQuickAdd => 'Quick add';

  @override
  String calendarSaveFailed(String error) {
    return 'Could not save: $error';
  }

  @override
  String get calendarReadFailed =>
      'This day\'s file could not be read (is it valid UTF-8 text?). It was left untouched.';

  @override
  String get calendarNoUndoneTodos => 'No undone todos found in previous days';

  @override
  String calendarTodosMoved(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved $count todos to $date',
      one: 'Moved 1 todo to $date',
    );
    return '$_temp0';
  }

  @override
  String calendarTodosCopied(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copied $count todos to $date',
      one: 'Copied 1 todo to $date',
    );
    return '$_temp0';
  }

  @override
  String calendarTodosHidden(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copied $count todos to $date and set them aside in their days',
      one: 'Copied 1 todo to $date and set it aside in its day',
    );
    return '$_temp0';
  }

  @override
  String get quickAddTitle => 'Quick Add';

  @override
  String quickAddAddingTo(String date) {
    return 'Adding to $date';
  }

  @override
  String get quickAddEvent => 'Event';

  @override
  String get quickAddAllDay => 'All day';

  @override
  String get quickAddLogWithHour => 'With the hour it happened at';

  @override
  String get quickAddTodo => 'Todo';

  @override
  String get quickAddLog => 'Log';

  @override
  String get quickAddNote => 'Note';

  @override
  String get quickAddTitleHint => 'Enter title...';

  @override
  String get quickAddAddEvent => 'Add Event';

  @override
  String get quickAddAddTodo => 'Add Todo';

  @override
  String get quickAddAddLog => 'Add Log';

  @override
  String get quickAddSaveNote => 'Save Note';

  @override
  String get quickAddTitleRequired => 'Please enter a title';

  @override
  String get quickAddEventAdded => 'Event added';

  @override
  String get quickAddTodoAdded => 'Todo added';

  @override
  String get quickAddLogAdded => 'Log added';

  @override
  String get quickAddNoteSaved => 'Note saved';

  @override
  String get refillTitle => 'Carry over undone todos';

  @override
  String get refillMove => 'Move';

  @override
  String get refillCopy => 'Copy';

  @override
  String get refillMoveHelp =>
      'They leave their day and appear on the selected one.';

  @override
  String get refillCopyHelp =>
      'They stay in their day and also appear on the selected one.';

  @override
  String get refillSelectAll => 'Select All';

  @override
  String get refillSelectNone => 'Select None';

  @override
  String get refillMoveHere => 'Move here';

  @override
  String get refillCopyHere => 'Copy here';

  @override
  String get refillCopyAndHide => 'Copy and hide';

  @override
  String get refillCopyAndHideHelp =>
      'They appear on the selected one, and are put aside in their day, which keeps them to read and shows them nowhere.';

  @override
  String get refillCopyAndHideHere => 'Copy and hide here';

  @override
  String get weekStartTitle => 'Week Starts On';

  @override
  String weekStartByLanguage(String day) {
    return '$day, where the language says';
  }

  @override
  String get weekStartDialogTitle => 'Week Starts On';

  @override
  String get weekStartExplanation =>
      'The month grid, the week review and the date pickers all begin a week on this day.';

  @override
  String get weekStartLanguageChoice => 'Where the language says';

  @override
  String get weekStartLanguageDescription =>
      'French begins the week on Monday and American English on Sunday. The calendar follows the language of the app.';

  @override
  String get weekReviewTitle => 'Week review';

  @override
  String get weekReviewPreviousWeek => 'Previous week';

  @override
  String get weekReviewNextWeek => 'Next week';

  @override
  String weekReviewRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String weekReviewSummary(int doneCount, int openCount, int eventCount) {
    String _temp0 = intl.Intl.pluralLogic(
      eventCount,
      locale: localeName,
      other: '$eventCount events',
      one: '1 event',
    );
    return '$doneCount done, $openCount still open, $_temp0';
  }

  @override
  String get weekReviewCarriedOver => 'Carried over';

  @override
  String weekReviewOnDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'on $count days',
      one: 'on 1 day',
    );
    return '$_temp0';
  }

  @override
  String get weekReviewStillOpen => 'Still open';

  @override
  String get weekReviewDone => 'Done';

  @override
  String get weekReviewEvents => 'Events';

  @override
  String get dayEvents => 'Events';

  @override
  String get dayTasks => 'Tasks';

  @override
  String get dayLogs => 'Logs';

  @override
  String get dayNotes => 'Notes';

  @override
  String get dayEditInFile => 'Edit in the file';

  @override
  String get todoHide => 'Hide';

  @override
  String get todoPostpone => 'Postpone';

  @override
  String get todoMenuDone => 'A todo the day is done with stays where it is.';

  @override
  String get todoPostponeHelp => 'Which day should take it?';

  @override
  String get todoHidden => 'Todo set aside in its day';

  @override
  String todoPostponed(String date) {
    return 'Postponed to $date';
  }

  @override
  String todoStillInDay(String date) {
    return 'Postponed to $date, but its day was not written and shows it still';
  }

  @override
  String get todoNoLongerThere => 'That todo is no longer in the day';

  @override
  String get errorInitFailed =>
      'Failed to initialize the application. Please restart app.';

  @override
  String get errorFileOperation =>
      'Failed to perform file operation. Please check your storage permissions.';

  @override
  String get errorDirectory =>
      'Failed to access directory. Please check your storage permissions.';

  @override
  String get errorPermissionDenied =>
      'Permission denied. Please grant necessary permissions.';

  @override
  String get errorParse =>
      'Failed to parse content. The file format may be invalid.';

  @override
  String get errorValidation =>
      'Invalid input. Please check your data and try again.';

  @override
  String get errorNetwork =>
      'Network error. Please check your internet connection.';

  @override
  String get errorWidget => 'Widget operation failed. Please try again.';

  @override
  String get errorNotification =>
      'Failed to send notification. Please check your notification settings.';

  @override
  String get errorGeneric => 'An error occurred. Please try again.';

  @override
  String get errorScreenTitle => 'Oops! Something went wrong';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Please restart the app.';

  @override
  String get errorTemplateEmpty => 'The template cannot be empty.';

  @override
  String get errorTemplatePathSeparator =>
      'The template cannot hold a backslash \\ character.';

  @override
  String get errorTemplateFolderName =>
      'Every folder between the / of the template needs a plain name.';

  @override
  String get errorTemplateIllegalCharacters =>
      'The template cannot hold : * ? \" < > | characters.';

  @override
  String get errorTemplateLeadingDot => 'The template cannot start with a dot.';

  @override
  String errorTemplateMissing(String placeholder) {
    return 'The template must hold $placeholder.';
  }

  @override
  String errorTemplateRepeated(String placeholder) {
    return 'The template must hold $placeholder only once.';
  }

  @override
  String shareSaveError(String error) {
    return 'Could not save: $error';
  }

  @override
  String get icsFileEmpty => 'File is empty or could not be read';

  @override
  String icsReadError(String error) {
    return 'Error reading file: $error';
  }

  @override
  String get icsNotACalendar =>
      'This is not a calendar file (.ics): nothing was imported';

  @override
  String get icsNoEvents => 'No events found in calendar file';

  @override
  String icsProcessError(String error) {
    return 'Error processing calendar: $error';
  }

  @override
  String get icsAddTitle => 'Add Calendar Events';

  @override
  String icsFoundEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Found $count events to add:',
      one: 'Found 1 event to add:',
    );
    return '$_temp0';
  }

  @override
  String get icsAddButton => 'Add Events';

  @override
  String get icsAlreadyThere => 'These events are already in PlaneTxt';

  @override
  String icsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count events',
      one: 'Added 1 event',
    );
    return '$_temp0';
  }

  @override
  String icsAddedSomeSkipped(int added, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: 'Added $added events',
      one: 'Added 1 event',
    );
    return '$_temp0, $skipped already there';
  }

  @override
  String icsAddError(String error) {
    return 'Error adding events: $error';
  }

  @override
  String get notificationChannelName => 'Event Reminders';

  @override
  String get notificationChannelDescription =>
      'Notifications for upcoming events in PlaneTxt';

  @override
  String get notificationOpenAction => 'Open notification';

  @override
  String get homeWidgetNoContentToday => 'No content for today';

  @override
  String get homeWidgetEvents => 'Events';

  @override
  String get homeWidgetTasks => 'Tasks';

  @override
  String get homeWidgetNoEventsOrTasks => 'No events or tasks for today';

  @override
  String get homeWidgetNoRecentNotes => 'No recent notes';

  @override
  String get mainNavBacklog => 'Backlog';

  @override
  String backlogIdeaCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ideas to process',
      one: '1 idea to process',
      zero: 'No idea to process',
    );
    return '$_temp0';
  }

  @override
  String get backlogIdeaCountTooltip =>
      'What the red dot counts: lines nobody has turned into anything yet';

  @override
  String get backlogSectionTodos => 'Todos with no day';

  @override
  String get backlogAddButton => 'Write an idea';

  @override
  String get backlogAddTitle => 'Something with no day yet';

  @override
  String get backlogAddHint => 'Write it down';

  @override
  String get backlogAddEmpty => 'Nothing was typed';

  @override
  String get backlogAddDone => 'Written down as an idea';

  @override
  String get backlogEditFile => 'Edit the file';

  @override
  String get backlogFileHint =>
      'A plain Markdown file, which another program can write to as well';

  @override
  String get backlogEmpty => 'Nothing to process';

  @override
  String get backlogEmptyHint =>
      'Any line that is no header and no todo is an idea, and shows here: one written below, or one another program pipes into the file.';

  @override
  String get backlogNoStorage =>
      'There is no storage folder for a pile to live in';

  @override
  String get backlogUnreadable => 'The backlog could not be read';

  @override
  String get backlogRefused =>
      'The file changed elsewhere, so nothing was written. It is shown as it stands.';

  @override
  String get backlogMarkTodo => 'Make it a todo';

  @override
  String get backlogMarkedByAnother =>
      'Another program marked this line: a note, a log or an event';

  @override
  String get backlogLineMenu => 'What to do with this line';

  @override
  String bodyMoreLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines written under it',
      one: '1 line written under it',
    );
    return '$_temp0';
  }

  @override
  String get backlogFindLine => 'Find it in the file';

  @override
  String get backlogDelete => 'Take it out';

  @override
  String backlogDeleted(String text) {
    return 'Out of the file: $text';
  }

  @override
  String get backlogSchedule => 'Give it a day';

  @override
  String get backlogScheduleDone => 'It is already ticked off';

  @override
  String get backlogScheduleNothing => 'That line is nothing a day could hold';

  @override
  String backlogScheduled(String date) {
    return 'Sent to $date';
  }

  @override
  String backlogScheduledInBoth(String date) {
    return 'Sent to $date, but the backlog was not written and holds it still';
  }

  @override
  String backlogWriteFailed(String error) {
    return 'The backlog could not be written: $error';
  }

  @override
  String get backlogEditorHint =>
      'One line per thought. A header is structure, `- [ ]` is a todo with no day, and anything else is an idea.';

  @override
  String get backlogEditorSaved => 'Backlog saved';

  @override
  String get terminalEditorSubtitle =>
      'The program writes the file when you tell it to, and the app reads it back.';

  @override
  String get terminalQuitTooltip =>
      'Ask the program to close; it refuses while something is unsaved, which is its rule and not this app\'s';

  @override
  String get terminalClose => 'Close';

  @override
  String get terminalNoCommand =>
      'There is no command to run. Name one in the settings.';

  @override
  String terminalDidNotStart(String command, String error) {
    return '$command did not start: $error';
  }

  @override
  String get terminalEndedEarly =>
      'The command ended as soon as it had started. What it said is on the screen.';

  @override
  String get terminalNotHere => 'This build of the app cannot open a program.';

  @override
  String get terminalOpenTooltip => 'Open in a terminal editor';

  @override
  String get prefsSectionTerminal => 'A terminal editor';

  @override
  String get terminalEnableTitle => 'Edit text in a terminal editor';

  @override
  String get terminalEnableSubtitle =>
      'A day, a note or the pile open in the program you name, on a terminal drawn inside the app. The program writes the file when told to, and the app reads it back. Where the app\'s editor repairs a day\'s headers, this one writes what it is given.';

  @override
  String get terminalCommandTitle => 'The command that opens a file';

  @override
  String get terminalCommandExplanation =>
      'It runs in a shell, so write it as you would type it. PLANETXT_FILE is the file and PLANETXT_LINE the line to open on, 0 when nothing was asked for; PLANETXT_BACKGROUND is dark or light, the colour of the page, and PLANETXT_SWAPDIR a folder for the droppings a program leaves beside an open file.';

  @override
  String get terminalFontTitle => 'The terminal\'s letters';

  @override
  String get terminalFontFamilyHint =>
      'Font family, empty for the system\'s monospace';

  @override
  String get terminalFontSizeLabel => 'Size of the letters';

  @override
  String get terminalFontNote =>
      'A file already open keeps the letters it opened with.';

  @override
  String get terminalCommandReset => 'Back to the command the app suggests';
}
