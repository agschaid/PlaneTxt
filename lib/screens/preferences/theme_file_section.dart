import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/services/theme_file_service.dart';
import 'package:provider/provider.dart';

/// The one row on a desktop that holds the rule of light or dark, and the dialog
/// that writes it: the file to hear, which theme a match brings, and the pattern
/// the file's first line must match.
///
/// A desktop's embedder hears nothing of its own - neither GTK, nor a portal, nor
/// a KConfig is asked - so a Linux box keeps the light theme while the desktop
/// around it went dark an hour ago. Someone who changes that theme from their own
/// script can say the same thing to the app in a line and name the file the
/// script writes. Android and iOS hear their own and are not asked, so the screen
/// that holds this row is not built there at all.
///
/// One row, one dialog: the three parts are one rule, and a person who has the
/// file already has the pattern and the trigger in their head with it. Writing
/// them together is also what keeps the window from wearing a theme that a
/// half-written rule decided - see [ThemeProvider.setThemeFileRule].
class ThemeFileTile extends StatelessWidget {
  const ThemeFileTile({super.key});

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
            onTap: () => showDialog(
              context: context,
              builder: (_) => ThemeRuleDialog(themeProvider: themeProvider),
            ),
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
}

/// The rule as three fields, written in one go.
///
/// Held as drafts rather than written as they are touched: the three parts mean
/// nothing apart, and a window that went dark because the file was saved a frame
/// before the pattern was a window answering a rule nobody wrote.
class ThemeRuleDialog extends StatefulWidget {
  const ThemeRuleDialog({super.key, required this.themeProvider});

  final ThemeProvider themeProvider;

  @override
  State<ThemeRuleDialog> createState() => _ThemeRuleDialogState();
}

class _ThemeRuleDialogState extends State<ThemeRuleDialog> {
  late final TextEditingController _file;
  late final TextEditingController _pattern;
  late bool _dark;

  /// The first line of the file the field names, for the pattern to be tried
  /// against, and the name that line was asked of: one asking per name rather
  /// than one per keystroke. It does not ask for a rebuild of its own - the
  /// field's listener rebuilds the dialog a moment later anyway, and the line is
  /// only ever read as part of something being typed.
  String? _said;
  Object? _askedFor = _noName;
  static const Object _noName = Object();

  @override
  void initState() {
    super.initState();
    _file = TextEditingController(text: widget.themeProvider.themeModeFile);
    _pattern = TextEditingController(text: widget.themeProvider.themeModeRegex);
    _dark = widget.themeProvider.themeModeTriggerIsDark;
    // The whole dialog is rebuilt as either field moves: the previews are the
    // smaller halves of that, and the Save button's being shut is decided out
    // here - a Save that stayed live after a broken pattern was typed would be a
    // button that stopped listening.
    _file.addListener(() {
      // The line a pattern is tried against belongs to the name, so it goes with
      // the name the moment that moves.
      _askAbout(_file.text);
      setState(() {});
    });
    _pattern.addListener(() => setState(() {}));
    _askAbout(_file.text);
  }

  @override
  void dispose() {
    _file.dispose();
    _pattern.dispose();
    super.dispose();
  }

  /// Asks the file the field names what its first line says, where that is not
  /// the file last asked about. No name is nothing to ask and nothing to show.
  void _askAbout(String typed) {
    final named = ThemeFileService.namedFile(typed);
    if (named == null) {
      if (identical(_askedFor, _noName)) return;
      _askedFor = _noName;
      _said = null;
      return;
    }
    if (named == _askedFor) return;
    _askedFor = named;
    _said = ThemeFileService.firstLine(named);
  }

  /// What the pattern field holds decides nothing until it compiles, and Save is
  /// shut while it does not: a rule that answers nothing is exactly the theme
  /// quietly going missing that the warning row exists to point at, and a person
  /// who has written `(?i)^dark(` has the mistake in front of them now or never.
  bool get _sound => ThemeProvider.patternIsSound(_pattern.text);

  void _save() {
    Navigator.of(context).pop();
    widget.themeProvider.setThemeFileRule(
      path: _file.text,
      regex: _pattern.text,
      dark: _dark,
    );
  }

  /// Writes the file off and closes, leaving the pattern the rule already had:
  /// someone who puts the file aside to try their own switch for an hour has no
  /// wish to retype a pattern afterwards, and drafts still in the fields are
  /// words they had not decided to keep.
  void _clearFile() {
    Navigator.of(context).pop();
    widget.themeProvider.setThemeFileRule(path: '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.themeRuleDialogTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.themeRuleExplanation,
                  style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 20),
              _heading(l10n.themeFileTitle),
              TextField(
                controller: _file,
                onChanged: _askAbout,
                decoration: const InputDecoration(
                  hintText: '~/.theme',
                  border: OutlineInputBorder(),
                ),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
              _reads(l10n),
              const SizedBox(height: 20),
              _heading(l10n.themeTriggerTitle),
              RadioGroup<bool>(
                groupValue: _dark,
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _dark = value);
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
                        onTap: () => setState(() => _dark = entry.key),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _heading(l10n.themeRegexTitle),
              _patternField(l10n),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        if (widget.themeProvider.themeModeFile.isNotEmpty)
          TextButton(
            onPressed: _clearFile,
            child: Text(l10n.themeFileClear),
          ),
        TextButton(
          onPressed: _sound ? _save : null,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }

  Widget _heading(String words) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          words,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      );

  /// Where the app will really look, said while the path is being typed: a `~`
  /// that means the home folder and a `~` that means nothing look the same in the
  /// field, and a theme that never arrives is otherwise guessed at from the field
  /// alone.
  Widget _reads(AppLocalizations l10n) {
    final looks = ThemeFileService.namedFile(_file.text);
    return looks == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              l10n.themeFileReads(looks),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          );
  }

  /// The field, and under it what the file would answer under the words as they
  /// stand: the effect of a pattern is the one thing a person is choosing one
  /// for, and it cannot be seen in the pattern alone. The trigger is the one
  /// picked in this dialog rather than the one on record, since the rule being
  /// written here is the one being asked about; where the file has not answered
  /// there is said to be no preview, because there is not.
  Widget _patternField(AppLocalizations l10n) {
    final rule = ThemeFileService.rule(_pattern.text);
    final would = _said == null || rule == null
        ? null
        : ThemeFileService.firstLineMatches(_said!, rule) == _dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _pattern,
          decoration: InputDecoration(
            hintText: r'(?i)^dark$',
            errorText: _sound ? null : l10n.themeRegexNotSound,
            border: const OutlineInputBorder(),
          ),
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
        if (would != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              would ? l10n.themeRegexWouldDark : l10n.themeRegexWouldLight,
              style: const TextStyle(fontSize: 13),
            ),
          ),
      ],
    );
  }
}
