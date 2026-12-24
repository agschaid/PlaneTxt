import 'package:flutter/services.dart';

/// Ask for the soft keyboard over a field that has just been given the cursor.
///
/// A field the person tapped has the keyboard by itself, and so has one a
/// dialogue opens with `autofocus`: both are answers to a gesture or to a window
/// coming up, and the toolkit shows the keyboard for those. A field given the
/// cursor by the app itself, on a start-up that arrived asking for it, is neither:
/// on Android the keyboard is the platform's to hand over, and a focus change the
/// person did not cause is not what makes it do so.
///
/// So the asking is said out loud. It is harmless where the keyboard is already
/// there, and means nothing at all on a machine with no keyboard to open - which
/// is why it belongs beside a `requestFocus` rather than in place of one.
void askForKeyboard() {
  SystemChannels.textInput.invokeMethod<void>('TextInput.show');
}
