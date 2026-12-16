import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// The chapters of a day as the app names them, in the language of the screen
/// that shows them: the same four its sections are titled with.
String chapterTitle(DayChapter chapter, AppLocalizations l10n) =>
    switch (chapter) {
      DayChapter.events => l10n.dayEvents,
      DayChapter.todos => l10n.dayTasks,
      DayChapter.logs => l10n.dayLogs,
      DayChapter.notes => l10n.dayNotes,
    };

/// What one chapter of the settings amounts to, in a sentence: whether it can
/// grow a chapter of a day and, when it cannot answer plainly, the line of the
/// template it did answer with. A chapter that is [ChapterVerdict.ok] has
/// nothing to say and is left silent by those who ask.
String shapeVerdict(ChapterFinding finding, AppLocalizations l10n) {
  final chapter = chapterTitle(finding.chapter, l10n);
  // The findings that speak of a line of the template always name it; the
  // wording of a message is no reason to leave a placeholder empty.
  final at = finding.at ?? 0;
  final header = finding.line ?? '';
  return switch (finding.verdict) {
    ChapterVerdict.ok => '',
    ChapterVerdict.absent => l10n.shapeVerdictAbsent(chapter),
    ChapterVerdict.wrongLevel =>
      l10n.shapeVerdictWrongLevel(chapter, at, header),
    ChapterVerdict.ambiguous =>
      l10n.shapeVerdictAmbiguous(chapter, at, header),
    ChapterVerdict.shared => l10n.shapeVerdictShared(chapter, at, header,
        chapterTitle(finding.claimed ?? finding.chapter, l10n)),
    ChapterVerdict.broken => l10n.shapeVerdictBroken(chapter),
  };
}

/// The chapters of the text being typed, as chips, with the means to grow the
/// ones it lost - shown only while it has lost one.
///
/// Where a chapter's header stands is worth saying when a header is gone, and
/// a weight over the text every other moment, so the strip appears exactly
/// when [DayShape.repair] has headers to write and goes when the last of them
/// is in the text.
///
/// A chip names its chapter and the line of the text its header stands on,
/// read as the readers read it - on any line, at any depth - or says the text
/// holds none. Both are the text's own truth, not the settings'. A chapter the
/// settings cannot be trusted about is left unmentioned here, being nothing
/// this text can mend: the settings dialogs say what they contradict
/// themselves about.
///
/// The button hands the grown text to [onFix], where the editor keeps the pen:
/// what grows is what is on screen, unsaved, so the person sees which headers
/// were added before any of it is made so.
class ChapterStrip extends StatelessWidget {
  final DayShape shape;
  final TextEditingController controller;
  final void Function(DayRepair grown) onFix;

  const ChapterStrip({
    super.key,
    required this.shape,
    required this.controller,
    required this.onFix,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final text = controller.text;
        // What the button would write decides whether anything is said at
        // all: a day that holds its chapters hears nothing of chapters.
        final grown = shape.repair(text);
        if (grown.added.isEmpty) return const SizedBox.shrink();
        final check = shape.check();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final chapter in DayChapter.values)
                _ChapterChip(
                  finding: check.findings[chapter]!,
                  at: shape.lineOf(chapter, text),
                ),
              TextButton.icon(
                onPressed: () => onFix(grown),
                icon: const Icon(Icons.build, size: 18),
                label: Text(l10n.chaptersFix),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChapterChip extends StatelessWidget {
  final ChapterFinding finding;

  /// The line of the text its header stands on, or `null` for none.
  final int? at;

  const _ChapterChip({required this.finding, required this.at});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final title = chapterTitle(finding.chapter, l10n);
    // The strip is over the text only while a header is gone, so the chips
    // saying so are the thing to see. A chapter the settings cannot answer
    // for is marked the same way and grows nothing: its tooltip is where the
    // settings are accused, the editor being no place to mend them.
    final color = at == null || !finding.trusted ? colors.error : null;
    return Tooltip(
      message: finding.trusted ? title : shapeVerdict(finding, l10n),
      child: Chip(
        avatar: Icon(
          at == null ? Icons.horizontal_rule : Icons.pin_drop_outlined,
          size: 16,
          color: color,
        ),
        label: Text(at == null
            ? l10n.chapterNoHeader(title)
            : l10n.chapterAtLine(title, at!)),
        labelStyle: const TextStyle(fontSize: 12),
        backgroundColor: colors.surfaceContainerHighest,
        elevation: 0,
        shadowColor: Colors.transparent,
        side: BorderSide(color: color ?? colors.outlineVariant),
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      ),
    );
  }
}

/// What a template and its four patterns add up to, in words: one line for
/// each chapter the settings cannot be trusted about, and a word of reassurance
/// when they add up.
///
/// The settings are shown apart, one field each, and only together they say
/// what a day is. Both dialogs that edit them show this as the person types,
/// which is the moment a line of the template is worth lifting to the top.
class ShapeCheckSummary extends StatelessWidget {
  final DayShape shape;

  const ShapeCheckSummary({super.key, required this.shape});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final warnings = shape.check().warnings;
    final lines = [
      for (final warning in warnings)
        (
          icon: Icons.error_outline,
          color: colors.error,
          text: shapeVerdict(warning, l10n),
        ),
      if (warnings.isEmpty)
        (
          icon: Icons.check_circle_outline,
          color: colors.primary,
          text: l10n.shapeSound,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(line.icon, size: 16, color: line.color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    line.text,
                    style: TextStyle(fontSize: 12, color: line.color),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
