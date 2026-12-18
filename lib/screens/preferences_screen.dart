import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/directory_provider.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/screens/preferences/content_section.dart';
import 'package:planetxt/screens/preferences/debug_section.dart';
import 'package:planetxt/screens/preferences/header_patterns_section.dart';
import 'package:planetxt/screens/preferences/reminders_section.dart';
import 'package:planetxt/screens/preferences/storage_section.dart';
import 'package:planetxt/services/theme_file_service.dart';
import 'package:planetxt/widgets/chapter_strip.dart';
import 'package:planetxt/widgets/theme_selector.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:provider/provider.dart';

/// Puts a template problem from the core into the language of [l10n].
String? templateProblemText(AppLocalizations l10n, TemplateProblem? problem) {
  if (problem == null) return null;
  return switch (problem.code) {
    TemplateProblemCode.empty => l10n.errorTemplateEmpty,
    TemplateProblemCode.pathSeparator => l10n.errorTemplatePathSeparator,
    TemplateProblemCode.folderName => l10n.errorTemplateFolderName,
    TemplateProblemCode.illegalCharacters =>
      l10n.errorTemplateIllegalCharacters,
    TemplateProblemCode.leadingDot => l10n.errorTemplateLeadingDot,
    TemplateProblemCode.missingPlaceholder =>
      l10n.errorTemplateMissing(problem.placeholder),
    TemplateProblemCode.repeatedPlaceholder =>
      l10n.errorTemplateRepeated(problem.placeholder),
  };
}

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  /// Diagnostics and notification tests, revealed by a long press on the
  /// version: they mean nothing to most users, and some write test data.
  bool _showDebugTools = false;

  void _toggleDebugTools() {
    setState(() => _showDebugTools = !_showDebugTools);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(_showDebugTools
          ? context.l10n.prefsDebugToolsShown
          : context.l10n.prefsDebugToolsHidden),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: ListView(
        children: [
          _buildSection(context, title: l10n.prefsSectionAppearance, children: [
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                // The mode the window actually wears, which is the file's
                // answer while one is named - and the row is put out of action
                // in the same breath, so a switch that is overruled is seen to
                // be overruled rather than found to be lying later.
                final byFile = themeProvider.themeDecidesFromFile;
                final mode = _getThemeModeText(
                    l10n, themeProvider.effectiveThemeMode);
                return ListTile(
                  leading: const Icon(Icons.brightness_6),
                  title: Text(l10n.themeModeTitle),
                  subtitle: Text(byFile
                      ? l10n.themeModeFromFile(mode)
                      : mode),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: byFile
                      ? null
                      : () => _showThemeDialog(context, themeProvider),
                );
              },
            ),
            // A desktop's embedder hears nothing of its own: neither GTK, nor a
            // portal, nor a KConfig is asked, so a Linux box keeps the light
            // theme while the desktop around it went dark an hour ago. Someone
            // who changes that theme from their own script can say the same
            // thing to the app in a word, and name the file the script writes.
            // Android and iOS hear their own and are not asked.
            if (ThemeFileService.available)
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, child) {
                  return ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(l10n.themeFileTitle),
                    subtitle: Text(themeProvider.themeModeFile.isEmpty
                        ? l10n.themeFileUnset
                        : themeProvider.themeModeFile),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () => _showThemeFileDialog(context, themeProvider),
                  );
                },
              ),
            const ThemeSelector(),
            // The home screen widget only exists on Android.
            if (Platform.isAndroid)
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, child) {
                  return SwitchListTile(
                    secondary: const Icon(Icons.widgets),
                    title: Text(l10n.prefsWidgetDarkTheme),
                    subtitle: Text(l10n.prefsWidgetDarkThemeSubtitle),
                    value: themeProvider.widgetDarkTheme,
                    onChanged: (value) => themeProvider.setWidgetTheme(value),
                  );
                },
              ),
            if (Platform.isAndroid)
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, child) {
                  return ListTile(
                    leading: const Icon(Icons.opacity),
                    title: Text(l10n.prefsWidgetTransparency),
                    subtitle: Text(l10n.prefsWidgetOpacity(
                        (themeProvider.widgetTransparency * 100).round())),
                    trailing: SizedBox(
                      width: 200,
                      child: Slider(
                        value: themeProvider.widgetTransparency,
                        min: 0.1,
                        max: 1.0,
                        divisions: 9,
                        label: l10n.prefsPercent(
                            (themeProvider.widgetTransparency * 100).round()),
                        onChanged: (value) =>
                            themeProvider.setWidgetTransparency(value),
                      ),
                    ),
                  );
                },
              ),
            if (Platform.isAndroid)
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, child) {
                  final size = themeProvider.widgetTextSize;
                  return ListTile(
                    leading: const Icon(Icons.format_size),
                    title: Text(l10n.prefsWidgetTextSize),
                    subtitle: Text('${size.round()} sp'),
                    trailing: SizedBox(
                      width: 200,
                      child: Slider(
                        value: size,
                        min: 10,
                        max: 24,
                        divisions: 7,
                        label: '${size.round()}',
                        onChanged: themeProvider.setWidgetTextSize,
                      ),
                    ),
                  );
                },
              ),
          ]),
          const Divider(),
          _buildSection(context, title: l10n.prefsSectionReminders, children: [
            const RemindersTile(),
            const AllDayRemindersTile(),
          ]),
          const Divider(),
          _buildSection(context, title: l10n.prefsSectionStorage, children: [
            const StorageSection(),
          ]),
          const Divider(),
          _buildSection(context, title: l10n.prefsSectionDailyFiles, children: [
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                return ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(l10n.prefsDailyTemplateTitle),
                  subtitle: Text(themeProvider.dailyTemplate.isEmpty
                      ? l10n.prefsDailyTemplateNone
                      : l10n.prefsDailyTemplateSet),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => _showTemplateDialog(context, themeProvider),
                );
              },
            ),
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                return ListTile(
                  leading: const Icon(Icons.drive_file_rename_outline),
                  title: Text(l10n.prefsDailyFileNameTitle),
                  subtitle: Text(DailyFileNaming.current.fileName(_today())),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => _showFileNameDialog(context, themeProvider),
                );
              },
            ),
          ]),
          const Divider(),
          _buildSection(context, title: l10n.prefsSectionHeaders, children: [
            Consumer<ThemeProvider>(
              builder: (context, tp, _) => HeaderPatternTile(
                icon: Icons.checklist,
                title: l10n.headersTodoTitle,
                regex: tp.todoHeaderRegex,
                onTap: () => showHeaderRegexDialog(context, tp,
                    chapter: DayChapter.todos,
                    title: l10n.headersTodoTitle,
                    currentRegex: tp.todoHeaderRegex,
                    description: l10n.headersTodoDescription,
                    example: AppConstants.defaultTodoHeaderRegex,
                    exampleDescription: l10n.headersTodoExample,
                    onSave: tp.setTodoHeaderRegex),
              ),
            ),
            Consumer<ThemeProvider>(
              builder: (context, tp, _) => HeaderPatternTile(
                icon: Icons.event,
                title: l10n.headersEventTitle,
                regex: tp.eventHeaderRegex,
                onTap: () => showHeaderRegexDialog(context, tp,
                    chapter: DayChapter.events,
                    title: l10n.headersEventTitle,
                    currentRegex: tp.eventHeaderRegex,
                    description: l10n.headersEventDescription,
                    example: AppConstants.defaultEventHeaderRegex,
                    exampleDescription: l10n.headersEventExample,
                    onSave: tp.setEventHeaderRegex),
              ),
            ),
            Consumer<ThemeProvider>(
              builder: (context, tp, _) => HeaderPatternTile(
                icon: Icons.edit_note,
                title: l10n.headersLogTitle,
                regex: tp.logHeaderRegex,
                onTap: () => showHeaderRegexDialog(context, tp,
                    chapter: DayChapter.logs,
                    title: l10n.headersLogTitle,
                    currentRegex: tp.logHeaderRegex,
                    description: l10n.headersLogDescription,
                    example: AppConstants.defaultLogHeaderRegex,
                    exampleDescription: l10n.headersLogExample,
                    onSave: tp.setLogHeaderRegex),
              ),
            ),
            Consumer<ThemeProvider>(
              builder: (context, tp, _) => HeaderPatternTile(
                icon: Icons.sticky_note_2_outlined,
                title: l10n.headersNotesTitle,
                regex: tp.notesHeaderRegex,
                onTap: () => showHeaderRegexDialog(context, tp,
                    chapter: DayChapter.notes,
                    title: l10n.headersNotesTitle,
                    currentRegex: tp.notesHeaderRegex,
                    description: l10n.headersNotesDescription,
                    example: AppConstants.defaultNotesHeaderRegex,
                    exampleDescription: l10n.headersNotesExample,
                    onSave: tp.setNotesHeaderRegex),
              ),
            ),
          ]),
          const Divider(),
          _buildSection(context, title: l10n.prefsSectionContent, children: [
            const NotesChapterTile(),
          ]),
          const Divider(),
          if (Platform.isAndroid) ...[
            _buildSection(context,
                title: l10n.prefsSectionWidgetHealth,
                children: const [WidgetHealthTile()]),
            const Divider(),
          ],
          _buildSection(context, title: l10n.prefsSectionAbout, children: [
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snapshot) {
                final version =
                    snapshot.data?.version ?? l10n.prefsVersionUnknown;
                final buildNumber = snapshot.data?.buildNumber ?? '';
                final versionString =
                    buildNumber.isNotEmpty ? '$version+$buildNumber' : version;
                return ListTile(
                  leading: const Icon(Icons.info),
                  title: Text(l10n.prefsVersion),
                  subtitle: Text(versionString),
                  onLongPress: _toggleDebugTools,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.description),
              title: Text(l10n.prefsAboutTitle),
              subtitle: Text(l10n.prefsAboutSubtitle),
              onTap: () => _showAboutDialog(context),
            ),
          ]),
          if (_showDebugTools) ...[
            const Divider(),
            _buildSection(context, title: 'Debug Info', children: [
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, child) {
                  return ListTile(
                    leading: const Icon(Icons.settings),
                    title: const Text('Configured Storage Path'),
                    subtitle: Text(themeProvider.getDisplayStoragePath()),
                    isThreeLine: true,
                  );
                },
              ),
              Consumer<DirectoryProvider>(
                builder: (context, directoryProvider, child) {
                  return ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('Actual Storage Path'),
                    subtitle: Text(directoryProvider.getCurrentStoragePath()),
                    isThreeLine: true,
                  );
                },
              ),
            ]),
            const Divider(),
            _buildSection(context, title: 'Debug', children: [
              const DebugToolsTiles(),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context,
      {required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
        ),
        ...children,
      ],
    );
  }

  String _getThemeModeText(AppLocalizations l10n, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return l10n.themeModeSystem;
      case ThemeMode.light:
        return l10n.themeModeLight;
      case ThemeMode.dark:
        return l10n.themeModeDark;
    }
  }

  void _showThemeDialog(BuildContext context, ThemeProvider themeProvider) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.themeModeDialogTitle),
        content: RadioGroup<ThemeMode>(
          groupValue: themeProvider.themeMode,
          onChanged: (value) {
            if (value == null) return;
            themeProvider.setThemeMode(value);
            Navigator.of(context).pop();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in {
                ThemeMode.system: (
                  l10n.themeModeSystem,
                  l10n.themeModeSystemDescription
                ),
                ThemeMode.light: (
                  l10n.themeModeLight,
                  l10n.themeModeLightDescription
                ),
                ThemeMode.dark: (
                  l10n.themeModeDark,
                  l10n.themeModeDarkDescription
                ),
              }.entries)
                ListTile(
                  title: Text(entry.value.$1),
                  subtitle: Text(entry.value.$2),
                  leading: Radio<ThemeMode>(value: entry.key),
                  onTap: () {
                    themeProvider.setThemeMode(entry.key);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showThemeFileDialog(
      BuildContext context, ThemeProvider themeProvider) {
    final l10n = context.l10n;
    final controller =
        TextEditingController(text: themeProvider.themeModeFile);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.themeFileDialogTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.themeFileExplanation,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: '~/.theme',
                    border: OutlineInputBorder(),
                  ),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
                // Where the app will really look, said while the path is being
                // typed: a `~` that means the home folder and a `~` that means
                // nothing look the same in the field, and a theme that never
                // arrives is otherwise guessed at from the field alone.
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, child) {
                    final looks = ThemeFileService.namedFile(value.text);
                    return looks == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              l10n.themeFileReads(looks),
                              style: const TextStyle(
                                  fontFamily: 'monospace', fontSize: 12),
                            ),
                          );
                  },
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
          if (themeProvider.themeModeFile.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                themeProvider.setThemeModeFile('');
              },
              child: Text(l10n.themeFileClear),
            ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              themeProvider.setThemeModeFile(controller.text);
            },
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _showTemplateDialog(BuildContext context, ThemeProvider themeProvider) {
    final controller = TextEditingController(text: themeProvider.dailyTemplate);
    final l10n = context.l10n;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.prefsDailyTemplateTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.prefsDailyTemplateDescription,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    hintText: '# 📅 Events\n# ✅ Todos\n# 📝 Logs\n# 🗒️ Notes\n',
                    border: OutlineInputBorder(),
                  ),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
                // A template is read two ways - as the fresh day it writes and
                // as the chapters a lost one is grown from - and only the
                // patterns say which lines are which. So they are asked here,
                // of the text as it is being typed.
                AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) => ShapeCheckSummary(
                    shape: themeProvider.shapeWith(template: controller.text),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () {
              themeProvider.setDailyTemplate(controller.text);
              Navigator.of(context).pop();
            },
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _showFileNameDialog(BuildContext context, ThemeProvider themeProvider) {
    showDialog(
      context: context,
      builder: (context) => _DailyFileNameDialog(themeProvider: themeProvider),
    );
  }

  Future<void> _showAboutDialog(BuildContext context) async {
    final packageInfo = await PackageInfo.fromPlatform();
    final version = packageInfo.version;
    final buildNumber = packageInfo.buildNumber;
    final versionString =
        buildNumber.isNotEmpty ? '$version+$buildNumber' : version;

    if (!context.mounted) return;
    final l10n = context.l10n;

    showAboutDialog(
      context: context,
      applicationName: 'PlaneTxt',
      applicationVersion: versionString,
      applicationIcon: const Icon(Icons.calendar_today, size: 48),
      children: [
        Text(l10n.prefsAboutDescription),
        const SizedBox(height: 16),
        Text(l10n.prefsAboutApproach),
      ],
    );
  }
}

/// Today as `yyyyMMdd`, to show the name a template would give it.
String _today() {
  final day = DateTime.now();
  return '${day.year.toString().padLeft(4, '0')}'
      '${day.month.toString().padLeft(2, '0')}'
      '${day.day.toString().padLeft(2, '0')}';
}

/// Edits the template naming the days' files, with the name it gives today
/// and the reason an invalid template is refused.
class _DailyFileNameDialog extends StatefulWidget {
  final ThemeProvider themeProvider;

  const _DailyFileNameDialog({required this.themeProvider});

  @override
  State<_DailyFileNameDialog> createState() => _DailyFileNameDialogState();
}

class _DailyFileNameDialogState extends State<_DailyFileNameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.themeProvider.dailyFileNameTemplate);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final template = _controller.text;
    final error = templateProblemText(l10n, DailyFileNaming.validate(template));
    final preview = DailyFileNaming.nameFrom(template, _today());

    return AlertDialog(
      title: Text(l10n.prefsDailyFileNameTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.prefsDailyFileNameDescription,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.prefsDailyFileNameLabel,
                hintText: AppConstants.defaultDailyFileNameTemplate,
                border: const OutlineInputBorder(),
                errorText: error,
                helperText: preview == null
                    ? null
                    : l10n.prefsDailyFileNameToday(preview),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.prefsDailyFileNameNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: error != null
              ? null
              : () {
                  widget.themeProvider.setDailyFileNameTemplate(template);
                  Navigator.of(context).pop();
                },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
