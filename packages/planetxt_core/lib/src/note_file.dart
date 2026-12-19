import 'note_naming.dart';

class NoteFile {
  final String path;
  final String relativePath;
  final String content;
  final DateTime lastModified;

  /// A text file the notes folder listed for reading - see [TextInclude].
  /// The app shows such a note as it stands and never writes it: no editor
  /// opens on it, and its name keeps the extension it has on disk.
  final bool plain;

  /// How this file's name crosses over to the note's name, as the storage
  /// folder asks in `conf.json` - see [NoteNaming]. It comes with the file
  /// because the file is where the name is read from, and the folder's words
  /// are known only to whoever listed it.
  final NoteNaming naming;

  NoteFile({
    required this.path,
    required this.relativePath,
    required this.content,
    required this.lastModified,
    this.plain = false,
    this.naming = const NoteNaming(),
  });

  String get fileName {
    final name = relativePath.split('/').last;
    // A plain file is named as its folder names it - `map.txt` and the
    // extensionless mindmap dumps included, extension and all. A note of the
    // app's own is named by its stem, and only the `.md` at the end of the
    // file is the extension: `2024.md.notes.md` is the note *2024.md.notes*,
    // not one with a piece missing out of its middle.
    return name.endsWith('.md') ? name.substring(0, name.length - 3) : name;
  }

  String get folderPath {
    final parts = relativePath.split('/');
    if (parts.length > 1) {
      return parts.sublist(0, parts.length - 1).join('/');
    }
    return '';
  }

  String get displayName {
    // Only the Markdown notes get the crossed name: a plain file's is the one
    // its own program wrote, dashes and underscores and all - a name rewritten
    // is a file that program cannot find.
    return plain ? fileName : naming.nameOf(fileName);
  }

  NoteFile copyWith({
    String? path,
    String? relativePath,
    String? content,
    DateTime? lastModified,
    bool? plain,
    NoteNaming? naming,
  }) {
    return NoteFile(
      path: path ?? this.path,
      relativePath: relativePath ?? this.relativePath,
      content: content ?? this.content,
      lastModified: lastModified ?? this.lastModified,
      plain: plain ?? this.plain,
      naming: naming ?? this.naming,
    );
  }
}
