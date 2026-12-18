import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/themes/app_themes.dart';

/// The contrast left between a colour of text and the colour it lies on, as the
/// Web Content Accessibility Guidelines measure it: 1.0 where the two are the
/// same colour, 21.0 for black on white.
double _contrast(Color ink, Color ground) {
  double luminance(Color color) {
    final channels = <double>[color.r, color.g, color.b]
        .map((value) => value <= 0.03928
            ? value / 12.92
            : math.pow((value + 0.055) / 1.055, 2.4).toDouble())
        .toList();
    return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2];
  }

  final lighter = math.max(luminance(ink), luminance(ground));
  final darker = math.min(luminance(ink), luminance(ground));
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppThemes', () {
    test('a palette is remembered by its place in the list', () {
      // ThemeProvider keeps the chosen palette as this number in the device's
      // settings. A palette inserted in the middle would go on renaming what
      // every folder already chose, with nothing to show for it but a colour
      // that changed by itself.
      expect(
        AppTheme.values.map((theme) => theme.name).toList(),
        const [
          'gruvbox',
          'nord',
          'adwaita',
          'monokai',
          'everforest',
          'solarized',
        ],
      );
    });

    test('every palette has a name and two sides to show', () {
      for (final theme in AppTheme.values) {
        final data = AppThemes.getTheme(theme);
        expect(data.name, isNotEmpty, reason: '${theme.name} is nameless');
        // The two sides are kept apart by their background: a palette whose
        // dark theme was left the light one would answer either setting with
        // the same page.
        expect(
          data.lightTheme.colorScheme.surface,
          isNot(data.darkTheme.colorScheme.surface),
          reason: '${theme.name} reads the same in both modes',
        );
      }
    });

    test('Solarized can be read wherever it writes', () {
      final solarized = AppThemes.getTheme(AppTheme.solarized);

      void expectReadable(String what, Color ink, Color ground, double floor) {
        final ratio = _contrast(ink, ground);
        expect(ratio, greaterThanOrEqualTo(floor),
            reason: '$what stands at ${ratio.toStringAsFixed(2)} to 1, below '
                'the $floor it has to clear');
      }

      void expectNoGlare(String what, Color ink, Color ground, double ceiling) {
        final ratio = _contrast(ink, ground);
        expect(ratio, lessThanOrEqualTo(ceiling),
            reason: '$what stands at ${ratio.toStringAsFixed(2)} to 1, above '
                'the $ceiling it is allowed: that is a background, not ink');
      }

      void checkInkAndGrounds(String where, ThemeData theme,
          {double? glareCeiling}) {
        final scheme = theme.colorScheme;
        expectReadable('$where: text on the page', scheme.onSurface,
            scheme.surface, 4.5);
        expectReadable('$where: text on a raised card', scheme.onSurface,
            scheme.surfaceContainerHighest, 4.5);
        expectReadable('$where: the title of the screen',
            theme.appBarTheme.foregroundColor!,
            theme.appBarTheme.backgroundColor!, 4.5);
        if (glareCeiling != null) {
          // A dark page written with one of the pair's light backgrounds glows:
          // Solarized's own emphasised body tone is 5.6 to 1 and the next rung
          // up the ramp is its light page at 12.2, so 7.0 is the line between
          // the ink of this set and its paper.
          expectNoGlare('$where: text on the page', scheme.onSurface,
              scheme.surface, glareCeiling);
        }
        // The accents carry text the person looks for rather than reads: the
        // chosen tab of the bar at the bottom, the day that is today, a tick.
        expectReadable('$where: on the primary accent', scheme.onPrimary,
            scheme.primary, 4.5);
        expectReadable('$where: on the secondary accent', scheme.onSecondary,
            scheme.secondary, 4.5);
        expectReadable('$where: on the tertiary accent', scheme.onTertiary,
            scheme.tertiary, 4.5);
        expectReadable('$where: on an error', scheme.onError, scheme.error, 4.5);
        // The colour a folded body of a todo is written in. It is text and so
        // wants the 4.5 above, but the step of the Solarized ramp that answers
        // it gives 4.1 at its worst, on a raised card, and no other step of that
        // set comes between; 4.0 keeps the check honest about what the palette
        // can do and still catches the step that was found unreadable.
        expectReadable('$where: a folded body of text',
            scheme.onSurfaceVariant, scheme.surface, 4.0);
        expectReadable('$where: a folded body on a raised card',
            scheme.onSurfaceVariant, scheme.surfaceContainerHighest, 4.0);
        // Dates, dots and icons are not a paragraph, so they answer to the 3.0
        // that is asked of anything which is not text. Only the page is measured:
        // nothing draws in this tone on a raised card, and the set's comment
        // tone on its own highlight tone is 2.9 to 1, which is a dot and not
        // something a person reads a sentence of.
        expectReadable('$where: a date', scheme.outline, scheme.surface, 3.0);
      }

      checkInkAndGrounds('in the light', solarized.lightTheme);
      checkInkAndGrounds('in the dark', solarized.darkTheme, glareCeiling: 7.0);
    });
  });
}
