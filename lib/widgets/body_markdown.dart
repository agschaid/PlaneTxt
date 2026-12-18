import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/widgets/inline_markdown.dart';

/// What is written under a line of the files, rendered the way the line above it
/// is rendered: the description of a task or an event in a day, the body of a
/// todo in the backlog.
///
/// It is Markdown and not the file's own text, which is what lets a link written
/// under a todo be followed rather than read out as brackets. That is only safe
/// because the text arrives dedented — [BacklogLine.bodyText] in the pile, a day
/// trimmed by its own parser — for handed over as the file holds them four
/// spaces of indentation are an indented code block and plain prose comes back
/// monospace. The row above renders, the editor holds the file, and a screen's
/// way of getting from one to the other is the bridge between them.
///
/// A body of [foldFrom] lines or more is shown as its first line with the rest
/// kept behind a tap anywhere on it, because a list of forty of them is a list
/// nobody scrolls and a body that is simply invisible is a body thrown away.
/// Only the widget's caller says whether the rest is open: [isExpanded] is an
/// answer, never a state, since the answer outlives a row that scrolled away
/// where the row itself does not. Without [onToggle] nothing is hidden at all —
/// which is how a day shows a short description, and how a short body in any
/// screen is shown whole and stays quiet about it.
///
/// What a body hides is what makes it quiet: faded while the rest is out of
/// sight, and in full colour once it is all on the screen, since a person who
/// has opened a paragraph is a person reading it. The first line changes with
/// the rest, or one open body would be two colours of the same thought.
class BodyMarkdown extends StatelessWidget {
  /// The body's text, dedented and joined. Spacing within it is left alone: it
  /// is how the block's paragraphs were separated in the file.
  final String data;

  /// A done todo strikes its description through, as it does its line.
  final bool done;

  /// How many lines saying something a body needs before it starts folded. One
  /// more than the line shown, which is the least that can be worth a tap: a
  /// body of one line is said in full already and a mark offering to open it
  /// would open on nothing.
  final int foldFrom;

  /// Whether the whole body is shown, and who to ask for the other answer.
  /// [isExpanded] means nothing without [onToggle]: a body nobody can open is a
  /// body that is always shown whole.
  final bool isExpanded;
  final VoidCallback? onToggle;

  /// How far the body's lines step in from where they would otherwise stand, so
  /// that every line of one body stands in the same column whether or not there
  /// was anything to open there. A body that can be opened takes the room its
  /// mark hangs in — 22 at least — whether or not the caller left any: a mark
  /// with nowhere to go would be a mark over the text it belongs to.
  final double indent;

  const BodyMarkdown({
    super.key,
    required this.data,
    this.done = false,
    this.foldFrom = 2,
    this.isExpanded = false,
    this.onToggle,
    this.indent = 0,
  });

  /// The lines of [data] that say something: spacing separates a block's
  /// paragraphs, it is not a paragraph, and it is never what a body is hiding.
  static List<String> _spoken(String data) =>
      data.split('\n').where((line) => line.trim().isNotEmpty).toList();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spoken = _spoken(data);
    if (spoken.isEmpty) return const SizedBox.shrink();
    // A body is foldable when there is a rest to fold and somebody keeping the
    // answer. Either one missing and the body is simply what it says.
    final foldable = onToggle != null && spoken.length >= foldFrom;
    final shown = foldable && !isExpanded ? spoken.first : data;
    final style = theme.textTheme.bodySmall?.copyWith(
      // Quiet while something is hidden, and loud once it is not; a body nobody
      // ever opens has nothing hidden and stays the day's own quiet.
      color: foldable && isExpanded
          ? theme.colorScheme.onSurface
          : theme.colorScheme.onSurfaceVariant,
      decoration: done ? TextDecoration.lineThrough : null,
    );
    // Every line of the body stands in one column, and a body that can be
    // opened has room to hang its mark in, whether or not the caller thought to
    // leave any: the step and the mark together read as one thing.
    final step = foldable && indent < 22 ? 22.0 : indent;
    final lines = Padding(
      padding: EdgeInsets.only(left: step),
      child: InlineMarkdown(data: shown, style: style),
    );
    if (!foldable) return lines;
    // One tap target over the whole of it — the line shown, the lines opened,
    // the mark between them — because a mark sixteen points wide is a mark most
    // people will miss on the first try. A link inside the text is the one thing
    // that answers to itself: its own tap sits deeper in the tree and takes the
    // gesture, so following a link leaves the body as it was.
    return Semantics(
      button: true,
      expanded: isExpanded,
      child: Tooltip(
        message: l10n.bodyMoreLines(spoken.length),
        child: InkWell(
          onTap: onToggle,
          child: Stack(
            children: [
              lines,
              Positioned(
                left: step - 22,
                child: Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [BodyMarkdown] keeping its own answer to whether it is open, for a screen
/// with nowhere else to put it: a day's rows are few, and a day is a thing a
/// person reads rather than a pile a person works through, so a fold that forgot
/// when it scrolled away costs less than the threading to remember it. The pile
/// keeps its own list of open bodies beside its list, where a row's answer
/// outlives the row.
class FoldableBody extends StatefulWidget {
  final String data;
  final bool done;
  final int foldFrom;
  final double indent;

  const FoldableBody({
    super.key,
    required this.data,
    this.done = false,
    this.foldFrom = 2,
    this.indent = 0,
  });

  @override
  State<FoldableBody> createState() => _FoldableBodyState();
}

class _FoldableBodyState extends State<FoldableBody> {
  bool _open = false;

  /// A body that is not the body this answer was given for is a body this answer
  /// says nothing about: shut, and let it be opened again on what it says now.
  /// A day's rows are matched with their widgets by where they stand, so a line
  /// taken out of a day would otherwise leave the next one's fold standing open
  /// on words it never was asked about.
  @override
  void didUpdateWidget(FoldableBody old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data) _open = false;
  }

  @override
  Widget build(BuildContext context) => BodyMarkdown(
        data: widget.data,
        done: widget.done,
        foldFrom: widget.foldFrom,
        isExpanded: _open,
        indent: widget.indent,
        onToggle: () => setState(() => _open = !_open),
      );
}
