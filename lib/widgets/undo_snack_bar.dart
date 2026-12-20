import 'package:flutter/material.dart';

/// How long a snack bar offering an Undo stands on the screen.
///
/// Longer than Flutter's four seconds, which are the length of reading a line
/// and not of weighing an offer: an Undo has to be noticed, weighed against
/// what was just written, and then aimed at. The alternative to giving time is
/// asking beforehand, which is what this app declines to do about forty small
/// acts a sitting - so the offer gets ten seconds, which is a sentence read
/// twice and a change of mind.
const Duration undoOfferDuration = Duration(seconds: 10);

/// A snack bar that says what happened - [message] - and offers [undoLabel]
/// beside it while it shows, for [undoOfferDuration] and then no longer.
///
/// The `persist: false` is the reason this helper exists rather than six
/// hand-written snack bars: Flutter lets a snack bar that carries an action
/// stand for good, waiting for the button to be pressed, which is right for a
/// warning a person has to answer and wrong here. An Undo that never leaves is
/// a strip of the screen given to a thought that got older every second, so the
/// offer ends with the offer: the act stays undone, the banner goes, and the
/// way back is the same menu or dialog a moment later anyway.
SnackBar undoSnackBar({
  required String message,
  required String undoLabel,
  required VoidCallback onPressed,
}) =>
    SnackBar(
      content: Text(message),
      duration: undoOfferDuration,
      persist: false,
      action: SnackBarAction(label: undoLabel, onPressed: onPressed),
    );
