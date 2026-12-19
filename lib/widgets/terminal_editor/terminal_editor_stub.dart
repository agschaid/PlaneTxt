import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/services/file_store/file_store.dart';

/// Whether a program can be run here: this build has no way to start one, so it
/// cannot, and every screen that would offer one hears the same.
bool get terminalEditorAvailable => false;

/// No folder is reachable by a path in a build that has no paths.
String? terminalRootOf(FileStore? store) => null;

/// No, and no path, always: see the io file for the things that have to be
/// true, of which this build fails the first one it is asked about.
bool get terminalEditorPossible => false;

String? terminalPathOf(String relPath) => null;

/// Nothing to open. Reached only by a build that was told it could: the
/// screens that offer a terminal editor ask [terminalEditorAvailable] first.
Widget terminalEditorPage({required String path, int? line}) =>
    _Unavailable(path: path);

class _Unavailable extends StatelessWidget {
  final String path;

  const _Unavailable({required this.path});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.l10n.terminalNotHere,
              textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
