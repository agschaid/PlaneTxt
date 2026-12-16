/// The extra text files a notes folder lists for the app to read.
///
/// The folder's config (`planetxt/conf.json`) names them under
/// `notes.includeReadOnly`, each item spelled the gitignore way, as one
/// line of a `.textinclude` used to be: `#` starts a comment, `!` takes
/// a pattern back. What no pattern speaks of stays out: the list says
/// which loose `.txt` files and mindmap dumps are the app's business,
/// and nothing else. It travels with the storage folder - synced,
/// versioned, the same on every device - rather than living in one
/// device's settings.
///
/// The patterns follow gitignore's rules as far as they go here:
///  * `*.txt` matches at any depth, `*` never crosses a folder boundary
///    and `**` does;
///  * a pattern holding a `/`, or starting with one, stands for a path
///    from the notes folder itself, everything else for a name anywhere;
///  * a trailing `/` is a folder: it takes in everything under it;
///  * the last pattern that speaks of a file answers, so `!drafts/`
///    after `mindmaps/` keeps the drafts out of the mindmaps;
///  * a path with a hidden segment - `.git/`, `.file.txt.swp` - is
///    never admitted, whatever the patterns say.
class TextInclude {
  final List<_Rule> _rules;

  const TextInclude._(this._rules);

  /// No patterns: no file beyond Markdown is asked for.
  static const TextInclude none = TextInclude._([]);

  /// Reads the patterns of a list of items, each one behaving as a line
  /// of the `.textinclude` these patterns used to live in.
  factory TextInclude.patterns(Iterable<String> items) {
    final rules = <_Rule>[];
    for (final item in items) {
      final rule = _ruleFor(item);
      if (rule != null) rules.add(rule);
    }
    return TextInclude._(rules);
  }

  /// Reads the patterns of a `.textinclude` written as [source]: one
  /// pattern per line, as the file had them.
  factory TextInclude.parse(String source) =>
      TextInclude.patterns(source.split(RegExp(r'\r?\n')));

  static _Rule? _ruleFor(String line) {
    line = line.trimRight();
    if (line.isEmpty || line.startsWith('#')) return null;
    var negate = false;
    if (line.startsWith('!')) {
      negate = true;
      line = line.substring(1);
    }
    var folder = false;
    if (line.endsWith('/')) {
      folder = true;
      line = line.substring(0, line.length - 1);
    }
    var anchored = false;
    if (line.startsWith('/')) {
      anchored = true;
      line = line.substring(1);
    }
    if (line.isEmpty) return null; // '/' or '!' alone says nothing
    if (line.contains('/')) anchored = true;
    return _Rule(
      negate: negate,
      pattern: _compile(line, anchored: anchored, folder: folder),
    );
  }

  /// Whether the file at [relPath] - `/`-separated, from the notes folder -
  /// is one the patterns ask for. A path with a hidden segment - `.git`,
  /// `.hidden/a.txt` - answers no: dot-paths are the folder's own business,
  /// pattern or none.
  bool includes(String relPath) {
    if (relPath.split('/').any((segment) => segment.startsWith('.'))) {
      return false;
    }
    var included = false;
    for (final rule in _rules) {
      if (rule.pattern.hasMatch(relPath)) included = !rule.negate;
    }
    return included;
  }
}

class _Rule {
  final bool negate;
  final RegExp pattern;

  const _Rule({required this.negate, required this.pattern});
}

/// Turns one gitignore-style [pattern] into the expression that recognises
/// the files it names, anchored at the notes folder or at any folder in it.
RegExp _compile(String pattern,
    {required bool anchored, required bool folder}) {
  final body = StringBuffer();
  for (var i = 0; i < pattern.length; i++) {
    final char = pattern[i];
    if (char == '*') {
      if (i + 1 < pattern.length && pattern[i + 1] == '*') {
        i++;
        if (i + 1 < pattern.length && pattern[i + 1] == '/') {
          i++; // `**/` also stands for nothing: `a/**/b` covers `a/b`
          body.write(r'(?:.*/)?');
        } else {
          body.write('.*');
        }
      } else {
        body.write('[^/]*');
      }
    } else if (char == '?') {
      body.write('[^/]');
    } else if (char == '[') {
      final end = pattern.indexOf(']', i + 1);
      if (end < 0) {
        body.write(RegExp.escape('['));
      } else {
        body.write(pattern.substring(i, end + 1));
        i = end;
      }
    } else if (char == r'\' && i + 1 < pattern.length) {
      i++;
      body.write(RegExp.escape(pattern[i]));
    } else {
      body.write(RegExp.escape(char));
    }
  }
  // Always anchored at the start: an unanchored pattern's prefix is the
  // folder path in front of it, never half a word - `mindmaps/` names a
  // folder, not every name ending in the word.
  return RegExp('^${anchored ? '' : r'(?:.*/)?'}$body'
      '${folder ? r'(/.*)$' : r'$'}');
}
