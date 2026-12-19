import 'package:flutter/material.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/widgets/terminal_editor/terminal_editor.dart';
import 'package:provider/provider.dart';

/// The settings of the terminal editor: whether a file is opened there at all,
/// what program is run when it is, and what letters it is drawn in.
///
/// The command is one for every kind of file: the same program is a good editor
/// of a day and of a note, and someone who wants a different one for each has a
/// shell to say it with.
class TerminalEditorSection extends StatelessWidget {
  /// Whether these settings can mean anything on this kind of machine, which is
  /// the only question about showing them that is safe to ask here.
  ///
  /// What is *not* asked is whether a folder is open to hand a file over. The
  /// page holding this section is a tab in an `IndexedStack`, so it is built at
  /// startup, and storage opens after the first frame: asked, the question would
  /// answer nothing, nothing would tell this page that a folder had arrived, and
  /// the section would be missing for the rest of the session although a day
  /// opens in the terminal perfectly well - measured, and reported as there being
  /// no setting at all. A folder of a desktop is a folder by the time anyone gets
  /// to use the switch, and the question is asked again, correctly, at the one
  /// moment it decides anything: when a file is opened.
  ///
  /// A phone and a browser still see no mention of any of it, because that answer
  /// cannot go stale: it is the build, not the moment.
  static bool get isShown => terminalEditorAvailable;

  const TerminalEditorSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall;
    return Consumer<ThemeProvider>(
      builder: (context, theme, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.terminal),
            title: Text(l10n.terminalEnableTitle),
            subtitle: Text(l10n.terminalEnableSubtitle),
            value: theme.editInTerminal,
            onChanged: theme.setEditInTerminal,
          ),
          // The rest is only worth reading once files do open there.
          if (theme.editInTerminal) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.terminalCommandTitle),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(l10n.terminalCommandExplanation, style: small),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: _CommandField(
                command: theme.terminalCommand,
                onSave: theme.setTerminalCommand,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(l10n.terminalFontTitle),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: _FontField(
                family: theme.terminalFontFamily,
                size: theme.terminalFontSize,
                onSaveFamily: theme.setTerminalFontFamily,
                onSaveSize: theme.setTerminalFontSize,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(l10n.terminalFontNote, style: small),
            ),
          ],
        ],
      ),
    );
  }
}

/// The command line, in a field wide enough to read one: what is typed is kept
/// while it is being typed and stored when it is finished with. A shell reads
/// it when a file is opened, so nothing here has to understand it - which is
/// also why an unfinished command sitting in the field is no danger.
class _CommandField extends StatefulWidget {
  final String command;
  final Future<void> Function(String) onSave;

  const _CommandField({required this.command, required this.onSave});

  @override
  State<_CommandField> createState() => _CommandFieldState();
}

class _CommandFieldState extends State<_CommandField> {
  final FocusNode _focus = FocusNode();
  late final TextEditingController _controller =
      TextEditingController(text: widget.command);

  @override
  void initState() {
    super.initState();
    // Leaving the field is finishing with the command, which is the way of the
    // other fields of these settings; a half-typed one is left in the field and
    // not in the preferences.
    _focus.addListener(() {
      if (!_focus.hasFocus) widget.onSave(_controller.text);
    });
  }

  @override
  void didUpdateWidget(covariant _CommandField old) {
    super.didUpdateWidget(old);
    // Something else changed what is stored - the reset below - while this
    // field was not being written in.
    if (widget.command != _controller.text &&
        !_focus.hasFocus &&
        widget.command.isNotEmpty) {
      _controller.text = widget.command;
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isTheUsual = widget.command == AppConstants.defaultTerminalCommand;
    return TextField(
      controller: _controller,
      focusNode: _focus,
      // A command is one line and reads as one, even the long one the app
      // suggests; wrapping it over two lines is kinder than a hidden tail.
      minLines: 2,
      maxLines: 4,
      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
      decoration: InputDecoration(
        // The suggestion shows through an empty field, so the field can be
        // cleared to see it again without remembering it.
        hintText: AppConstants.defaultTerminalCommand,
        suffixIcon: isTheUsual
            ? null
            : IconButton(
                icon: const Icon(Icons.undo),
                tooltip: l10n.terminalCommandReset,
                onPressed: () =>
                    widget.onSave(AppConstants.defaultTerminalCommand),
              ),
      ),
      onSubmitted: (_) => widget.onSave(_controller.text),
    );
  }
}

/// The two things the terminal's letters are made of: a family, which is typed
/// rather than chosen from a list - this Flutter cannot read the machine's
/// fonts to offer one - and a size, which is a slider because it is easier to
/// see than to say.
class _FontField extends StatefulWidget {
  final String family;
  final double size;
  final Future<void> Function(String) onSaveFamily;
  final Future<void> Function(double) onSaveSize;

  const _FontField({
    required this.family,
    required this.size,
    required this.onSaveFamily,
    required this.onSaveSize,
  });

  @override
  State<_FontField> createState() => _FontFieldState();
}

class _FontFieldState extends State<_FontField> {
  final FocusNode _focus = FocusNode();
  late final TextEditingController _controller =
      TextEditingController(text: widget.family);

  /// The size being dragged, so that the preferences are written once at the
  /// end of a drag rather than at every pixel of it.
  late double _dragging = widget.size;
  bool _draggingNow = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) widget.onSaveFamily(_controller.text);
    });
  }

  @override
  void didUpdateWidget(covariant _FontField old) {
    super.didUpdateWidget(old);
    if (widget.family != _controller.text &&
        !_focus.hasFocus &&
        widget.family.isNotEmpty) {
      _controller.text = widget.family;
    }
    if (widget.size != _dragging && !_draggingNow) _dragging = widget.size;
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          focusNode: _focus,
          onSubmitted: (_) => widget.onSaveFamily(_controller.text),
          decoration: InputDecoration(hintText: l10n.terminalFontFamilyHint),
        ),
        Row(
          children: [
            Expanded(child: Text(l10n.terminalFontSizeLabel)),
            Expanded(
              flex: 2,
              child: Slider(
                value: _dragging.clamp(8, 40),
                min: 8,
                max: 40,
                divisions: 64,
                label: _dragging.toStringAsFixed(0),
                onChanged: (value) => setState(() => _dragging = value),
                onChangeStart: (_) => _draggingNow = true,
                onChangeEnd: (value) {
                  _draggingNow = false;
                  widget.onSaveSize(value);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
