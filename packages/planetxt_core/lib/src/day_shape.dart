import 'markdown_parser.dart';

/// The chapters a day holds, in the order the app names them.
enum DayChapter { events, todos, logs, notes }

/// What asking the template for one chapter answered.
///
/// Reading a day stays lenient whatever this says: a pattern looks for its
/// header on any line, at any depth, however its owner spelled it. What the
/// verdict decides is whether [DayShape.repair] may write that chapter -
/// whether the template says plainly enough where it belongs for it to be
/// safe adding it to someone's day.
enum ChapterVerdict {
  /// The pattern names a top-level chapter of the template: the chapter is
  /// trusted, and repair may write it.
  ok,

  /// The pattern finds its header in the template, but deeper than the top
  /// level, where it is a sub-chapter of something else. Repair cannot tell
  /// which chapter of a day to grow it from, so it leaves the chapter be.
  wrongLevel,

  /// The template holds no such header at all, at any depth.
  absent,

  /// Two top-level chapters answer to the pattern. The first is meant, and
  /// the second is worth a look: a day grows only the first.
  ambiguous,

  /// Another chapter's pattern names that header first, so writing it would
  /// answer for the other chapter and leave this one missing forever.
  shared,

  /// The pattern is no expression at all. Nothing is meant by it, and every
  /// reader of it hears "no chapter", which is how it goes unnoticed.
  broken,
}

/// One chapter of the shape, with what its pattern found in the template.
class ChapterFinding {
  final DayChapter chapter;
  final ChapterVerdict verdict;

  /// The template line the pattern found, when it found one.
  final String? line;

  /// Which line of the template that was, counting from one.
  final int? at;

  /// For [ChapterVerdict.shared]: the chapter that owns that header before us.
  final DayChapter? claimed;

  const ChapterFinding(this.chapter, this.verdict,
      {this.line, this.at, this.claimed});

  /// Whether repair may write this chapter.
  bool get trusted => verdict == ChapterVerdict.ok;
}

/// A top-level chapter of the template, with the deeper chapters under it.
class TemplateChapter {
  /// Where its header stands in the template, counting from zero.
  final int at;

  /// Its lines, header first, down to the next top-level chapter.
  final List<String> lines;

  /// The chapter whose pattern names this header first, when one does: the
  /// chapter this part of the template belongs to.
  DayChapter? owner;

  TemplateChapter(this.at, this.lines);

  String get header => lines.first;

  /// The header lines at its head, sub-chapters included, stopping at the
  /// first line of content. What a template says in prose stays in the
  /// template: repair writes structure into a lived day, not text.
  List<String> get head {
    final headers = <String>[];
    for (final line in lines) {
      if (line.trim().isNotEmpty && MarkdownParser.headerLevel(line) == 0) {
        break;
      }
      headers.add(line);
    }
    while (headers.isNotEmpty && headers.last.trim().isEmpty) {
      headers.removeLast();
    }
    return headers;
  }
}

/// What making a day hold its chapters came to.
class DayRepair {
  /// The day as it should be written: the text untouched when nothing was.
  final String content;

  /// The chapters whose headers were added.
  final List<DayChapter> added;

  /// The chapters left be: the day holds neither their header nor one the
  /// template can be trusted to write.
  final List<DayChapter> skipped;

  /// Why the day was left alone entirely, when it was: the repair would have
  /// written somewhere it cannot promise is read as structure.
  final String? refusal;

  const DayRepair({
    required this.content,
    this.added = const [],
    this.skipped = const [],
    this.refusal,
  });

  bool get changed => added.isNotEmpty;
}

/// What [DayShape.check] came to: the template's chapters, and what each
/// chapter's pattern made of them.
class ShapeCheck {
  /// The template's top-level chapters, each answering to its owner.
  final List<TemplateChapter> parts;

  /// One finding per chapter.
  final Map<DayChapter, ChapterFinding> findings;

  const ShapeCheck(this.parts, this.findings);

  /// Whether every chapter is trusted: the whole shape may be written.
  bool get sound => findings.values.every((f) => f.trusted);

  /// The chapters worth saying something about, in the order the app names
  /// them. A chapter that is [ChapterVerdict.ok] says nothing and is left
  /// out.
  List<ChapterFinding> get warnings => [
        for (final chapter in DayChapter.values)
          if (findings[chapter]!.verdict != ChapterVerdict.ok)
            findings[chapter]!,
      ];

  /// The part of the template that belongs to [chapter], when its pattern is
  /// trusted and names exactly one.
  TemplateChapter? partOf(DayChapter chapter) {
    if (!(findings[chapter]?.trusted ?? false)) return null;
    for (final part in parts) {
      if (part.owner == chapter) return part;
    }
    return null;
  }
}

/// The shape a day is meant to have: which chapters it holds, which pattern
/// names each, and the template a fresh day is written from.
///
/// The template carries two duties, and they agree only while every
/// chapter's header sits at the top level of it. It is the text a missing day
/// is written from, which lets it say anything; and it is what a day missing
/// a chapter is grown from, which asks that each chapter be cut out of it
/// whole. [check] is where the two readings are compared, and [repair] writes
/// only the chapters that comparison trusted.
class DayShape {
  /// What a fresh day is written from.
  final String template;

  /// How each chapter's header is recognised, as its owner spelled it.
  final Map<DayChapter, String> patterns;

  DayShape({required this.template, required this.patterns});

  /// The patterns, compiled once. A null one is a pattern that is no
  /// expression, or none at all; every reader of it hears "no chapter".
  late final Map<DayChapter, RegExp?> _regexes = {
    for (final entry in patterns.entries) entry.key: _compile(entry.value),
  };

  /// The template cut at its top-level chapters. Prose before the first one
  /// belongs to no chapter and falls out here, which is how it can never be
  /// appended into someone's day.
  List<TemplateChapter> get parts {
    final lines = MarkdownParser.splitLines(template);
    final chapters = <TemplateChapter>[];
    for (var i = 0; i < lines.length; i++) {
      if (MarkdownParser.headerLevel(lines[i]) == 1) {
        chapters.add(TemplateChapter(i, []));
      }
      if (chapters.isNotEmpty) chapters.last.lines.add(lines[i]);
    }
    return chapters;
  }

  /// Whether the template says, for every chapter, where that chapter
  /// belongs: read this before trusting [repair] with a day.
  ShapeCheck check() {
    final lines = MarkdownParser.splitLines(template);
    final chapters = parts;
    _own(chapters);
    final findings = <DayChapter, ChapterFinding>{};

    for (final chapter in DayChapter.values) {
      final regex = _regexes[chapter];
      if (regex == null) {
        findings[chapter] = ChapterFinding(chapter, ChapterVerdict.broken);
        continue;
      }
      final named = chapters.where((c) => regex.hasMatch(c.header)).toList();
      if (named.isEmpty) {
        // Nothing at the top level - but perhaps the header is there and
        // buried under another chapter, or spelled in a way the pattern
        // cannot reach from the top level. That is worth saying, because it
        // names what to change; it never makes the chapter writable.
        final deeper = _firstWhere(lines, regex,
            where: (line) => MarkdownParser.headerLevel(line) > 1,
            alsoAsTopLevel: true);
        findings[chapter] = deeper == null
            ? ChapterFinding(chapter, ChapterVerdict.absent)
            : ChapterFinding(chapter, ChapterVerdict.wrongLevel,
                line: lines[deeper], at: deeper + 1);
        continue;
      }
      final first = named.first;
      final owner = first.owner;
      findings[chapter] = owner != chapter
          ? ChapterFinding(chapter, ChapterVerdict.shared,
              line: first.header, at: first.at + 1, claimed: owner)
          : named.length > 1
              ? ChapterFinding(chapter, ChapterVerdict.ambiguous,
                  line: first.header, at: first.at + 1)
              : ChapterFinding(chapter, ChapterVerdict.ok,
                  line: first.header, at: first.at + 1);
    }
    return ShapeCheck(chapters, findings);
  }

  /// Grows [content] the chapters it holds in neither shape nor name.
  ///
  /// Only trusted chapters are written, and only their headers: a template's
  /// prose is its own business and has no place in a day someone lived. The
  /// day is otherwise untouched - nothing moved, removed or renamed - and a
  /// day that already holds every trusted chapter is left exactly as it was,
  /// which is what lets this run before every blind write.
  ///
  /// So a chapter written deeper than its pattern reaches is grown a
  /// top-level header beside it rather than rewritten where it stands: the
  /// deeper one may be a heading the author meant, and promoting it would
  /// move its items into another chapter of the day. Which header the day
  /// should keep is theirs to say, and to merge.
  DayRepair repair(String content) {
    final said = check();
    final lines = MarkdownParser.splitLines(content);
    final missing = <DayChapter>{};
    final skipped = <DayChapter>[];

    for (final chapter in DayChapter.values) {
      final regex = _regexes[chapter];
      if (regex == null) continue; // no pattern: nothing to ask of the day
      if (_mentions(regex, lines)) continue; // the day holds it, at any depth
      if (!said.findings[chapter]!.trusted) {
        skipped.add(chapter);
        continue;
      }
      missing.add(chapter);
    }

    if (missing.isEmpty) {
      return DayRepair(content: content, skipped: skipped);
    }
    if (_endsInsideCode(lines)) {
      return DayRepair(
        content: content,
        skipped: skipped,
        refusal: 'the day ends inside a code block',
      );
    }

    // In the order the template holds them, so the grown chapters read as
    // the template reads, and once only even when two patterns name one.
    final grown = [
      for (final part in said.parts)
        if (part.owner != null && missing.contains(part.owner)) part.head,
    ];
    if (grown.isEmpty) return DayRepair(content: content, skipped: skipped);

    return DayRepair(
      content: _appended(content, grown),
      added: [
        for (final chapter in DayChapter.values)
          if (missing.contains(chapter)) chapter,
      ],
      skipped: skipped,
    );
  }

  /// Where a chapter's header stands in [content], counting from one, or
  /// null when the day holds no line its pattern speaks of. Read leniently,
  /// at any depth: this points at what the readers see, not at what the
  /// template would prefer.
  int? lineOf(DayChapter chapter, String content) {
    final regex = _regexes[chapter];
    if (regex == null) return null;
    final lines = MarkdownParser.splitLines(content);
    for (var i = 0; i < lines.length; i++) {
      if (regex.hasMatch(lines[i])) return i + 1;
    }
    return null;
  }

  /// Which chapter each part of the template belongs to: the first pattern,
  /// in the order the app names them, that names its header.
  void _own(List<TemplateChapter> chapters) {
    for (final chapter in DayChapter.values) {
      final regex = _regexes[chapter];
      if (regex == null) continue;
      for (final part in chapters) {
        if (part.owner == null && regex.hasMatch(part.header)) {
          part.owner = chapter;
        }
      }
    }
  }

  static bool _mentions(RegExp regex, List<String> lines) =>
      lines.any(regex.hasMatch);

  static int? _firstWhere(List<String> lines, RegExp regex,
      {required bool Function(String line) where,
      bool alsoAsTopLevel = false}) {
    for (var i = 0; i < lines.length; i++) {
      if (!where(lines[i])) continue;
      if (regex.hasMatch(lines[i])) return i;
      // A pattern anchored to the top level cannot reach a header written
      // deeper, so ask the deeper line once more as if it stood at the top.
      // Only the wording of a warning leans on this: nothing is written to
      // a chapter because of it.
      if (alsoAsTopLevel && regex.hasMatch(_asTopLevel(lines[i]))) return i;
    }
    return null;
  }

  /// The header [line] as it would read written at the top level: one `#`
  /// where it had several.
  static String _asTopLevel(String line) =>
      line.replaceFirst(RegExp(r'^\s*#{1,6}\s*'), '# ');

  /// Whether the last fence line opens a block that nothing closes. Past it
  /// the readers of a day see text rather than structure, and a header
  /// written there is text too - which is how a repair would go unnoticed
  /// while ruining someone's code sample.
  static bool _endsInsideCode(List<String> lines) {
    var open = false;
    for (final line in lines) {
      if (RegExp(r'^\s*(?:```|~~~)').hasMatch(line)) open = !open;
    }
    return open;
  }

  /// The day, its trailing blanks gathered, and [blocks] standing below it,
  /// one blank line apart: the shape the template gives its chapters. A file
  /// that ended in a newline goes on ending in one, and one that kept CRLF
  /// keeps it throughout.
  static String _appended(String content, List<List<String>> blocks) {
    final crlf = content.contains('\r\n');
    final lf = crlf ? content.replaceAll('\r\n', '\n') : content;
    final keepsNewline = lf.isEmpty || lf.endsWith('\n');
    final lines = lf.split('\n');
    while (lines.isNotEmpty && lines.last.trim().isEmpty) {
      lines.removeLast();
    }
    for (final block in blocks) {
      if (lines.isNotEmpty) lines.add('');
      lines.addAll(block);
    }
    final text = lines.join('\n') + (keepsNewline ? '\n' : '');
    return crlf ? text.replaceAll('\n', '\r\n') : text;
  }

  static RegExp? _compile(String pattern) {
    if (pattern.isEmpty) return null;
    try {
      return RegExp(pattern, multiLine: true);
    } on FormatException {
      return null;
    }
  }
}
