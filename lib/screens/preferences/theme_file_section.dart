import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/theme_file_service.dart';
import 'package:provider/provider.dart';

/// The three rows a desktop's rule of light or dark is made of: the file to
/// hear, which theme a match brings, and the pattern its first line is tried
/// against.
///
/// A desktop's embedder hears nothing of its own - neither GTK, nor a portal,
/// nor a KConfig is asked - so a Linux box keeps the light theme while the
/// desktop around it went dark an hour ago. Someone who changes that theme from
/// their own script can say the same thing to the app in a line and name the
/// file the script writes. Android and iOS hear their own and are not asked, so
/// the screen that holds these rows is not built there at all.
///
/// Three rows rather than one dialog holding three fields: the rule is read off
/// the settings list as it stands, and each part of it is one tap from being
/// changed.
class ThemeFileTiles extends StatelessWidget {
  const ThemeFileTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) => Column(
        children: [
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(l10n.themeFileTitle),
            subtitle: Text(themeProvider.themeModeFile.isEmpty
                ? l10n.themeFileUnset
                : themeProvider.themeModeFile),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _showThemeFileDialog(context, themeProvider),
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz),
            title: Text(l10n.themeTriggerTitle),
            subtitle: Text(themeProvider.themeModeTriggerIsDark
                ? l10n.themeTriggerMeansDark
                : l10n.themeTriggerMeansLight),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _showThemeTriggerDialog(context, themeProvider),
          ),
          ListTile(
            leading: const Icon(Icons.find_replace),
            title: Text(l10n.themeRegexTitle),
            subtitle: Text(themeProvider.themeModeRegex.isEmpty
                ? l10n.themeRegexUnset
                : themeProvider.themeModeRegex),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _showThemeRegexDialog(context, themeProvider),
          ),
          // Where the rule is a field away from deciding anything, it is said:
          // a theme that never arrives looks exactly like a broken app, and
          // nobody looks for their own typo first.
          if (themeProvider.themeFileSilence != null)
            ListTile(
              leading: const Icon(Icons.report_problem_outlined),
              title: Text(
                switch (themeProvider.themeFileSilence!) {
                  ThemeFileSilence.noPattern => l10n.themeFileWaitsPattern,
                  ThemeFileSilence.noFile => l10n.themeFileWaitsFile(
                      ThemeFileService.namedFile(
                              themeProvider.themeModeFile) ??
                          themeProvider.themeModeFile),
                },
              ),
            ),
        ],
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

  /// Which theme a match brings. Asked as two choices rather than a switch
  /// because the words carry the meaning: a script that prints the name of its
  /// light theme is as common as one that prints a dark one, and a person should
  /// see both halves of the rule before picking either.
  void _showThemeTriggerDialog(
      BuildContext context, ThemeProvider themeProvider) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.themeTriggerDialogTitle),
        content: RadioGroup<bool>(
          groupValue: themeProvider.themeModeTriggerIsDark,
          onChanged: (value) {
            if (value == null) return;
            themeProvider.setThemeModeTrigger(dark: value);
            Navigator.of(context).pop();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in {
                true: (
                  l10n.themeTriggerDark,
                  l10n.themeTriggerDarkDescription
                ),
                false: (
                  l10n.themeTriggerLight,
                  l10n.themeTriggerLightDescription
                ),
              }.entries)
                ListTile(
                  title: Text(entry.value.$1),
                  subtitle: Text(entry.value.$2),
                  leading: Radio<bool>(value: entry.key),
                  onTap: () {
                    themeProvider.setThemeModeTrigger(dark: entry.key);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The pattern the file's first line is matched against. The dialog says what
  /// the file would answer under the pattern as it is typed, from the line the
  /// beat last read: the effect of a pattern is the one thing a person is
  /// choosing one for, and it cannot be seen in the pattern alone.
  void _showThemeRegexDialog(
      BuildContext context, ThemeProvider themeProvider) {
    final l10n = context.l10n;
    final controller =
        TextEditingController(text: themeProvider.themeModeRegex);
    final darkTrigger = themeProvider.themeModeTriggerIsDark;
    final said = ThemeFileService().line;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.themeRegexDialogTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.themeRegexExplanation,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                // An expression that does not compile decides nothing, which is
                // a theme quietly not arriving; so the field says so and the
                // saving is refused while the words are still in front of the
                // person who wrote them.
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, child) {
                    final rule = ThemeFileService.rule(value.text);
                    final would = said == null || rule == null
                        ? null
                        : ThemeFileService.firstLineMatches(said, rule) ==
                            darkTrigger;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: controller,
                          decoration: InputDecoration(
                            hintText: r'(?i)^dark$',
                            errorText: ThemeProvider.patternIsSound(value.text)
                                ? null
                                : l10n.themeRegexNotSound,
                            border: const OutlineInputBorder(),
                          ),
                          style: const TextStyle(
                              fontFamily: 'monospace', fontSize: 12),
                        ),
                        if (would != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              would
                                  ? l10n.themeRegexWouldDark
                                  : l10n.themeRegexWouldLight,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                      ],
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
          if (themeProvider.themeModeRegex.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                themeProvider.setThemeModeRegex('');
              },
              child: Text(l10n.themeRegexClear),
            ),
          TextButton(
            onPressed: () {
              // A broken pattern is refused here rather than kept: the row would
              // go on naming a rule that decides nothing.
              if (!ThemeProvider.patternIsSound(controller.text)) return;
              Navigator.of(dialogContext).pop();
              themeProvider.setThemeModeRegex(controller.text);
            },
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}
