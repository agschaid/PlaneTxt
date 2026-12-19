import 'package:flutter/widgets.dart';
import 'package:planetxt/services/file_store/file_store.dart';

/// Whether a real editor can be run here: this build has no way to start a
/// process, so it cannot.
bool get terminalEditorAvailable => false;

/// No folder is reachable by a path in a build that has no paths.
String? terminalRootOf(FileStore? store) => null;

/// Unreachable while [terminalEditorAvailable] is false; a page that says so
/// rather than a blank screen, in case it is ever reached by mistake.
Widget terminalEditorPage({required String path}) =>
    const Center(child: Text('No terminal on this platform'));
