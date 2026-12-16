import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/providers/theme_provider.dart';
import 'package:planetxt/widgets/chapter_strip.dart';
import 'package:planetxt_core/planetxt_core.dart';

class HeaderPatternTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String regex;
  final VoidCallback onTap;

  const HeaderPatternTile({
    super.key,
    required this.icon,
    required this.title,
    required this.regex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(regex.isEmpty
          ? context.l10n.headersNoPattern
          : context.l10n.headersPattern(regex)),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: onTap,
    );
  }
}

/// The dialog of one chapter's pattern. [chapter] says which, so the words
/// typed here can be read against the template they belong to: the four
/// patterns and the template mean something only together, and a pattern that
/// answers to no line of the template is a pattern that will grow no chapter.
void showHeaderRegexDialog(
    BuildContext context, ThemeProvider themeProvider,
    {required DayChapter chapter,
    required String title,
    required String currentRegex,
    required String description,
    required String example,
    required String exampleDescription,
    required void Function(String regex) onSave}) {
  final controller = TextEditingController(text: currentRegex);

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(description, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 16),
              Text(context.l10n.headersExamplePatterns,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              Text('? $example',
                  style:
                      const TextStyle(fontFamily: 'monospace', fontSize: 12)),
              Text('  $exampleDescription',
                  style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: context.l10n.headersRegexLabel,
                  hintText: example,
                  border: const OutlineInputBorder(),
                  helperText: context.l10n.headersRegexHelper,
                ),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
              // What this pattern, with the template as it stands, would say
              // about this chapter: said as it is being written, because a
              // pattern cannot be judged on its own.
              AnimatedBuilder(
                animation: controller,
                builder: (context, _) => ShapeCheckSummary(
                  shape: themeProvider.shapeWith(
                      chapter: chapter, pattern: controller.text),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        TextButton(
          onPressed: () {
            final regex = controller.text.trim();
            final l10n = context.l10n;
            try {
              RegExp(regex);
              onSave(regex);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.headersSaved)),
              );
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.headersInvalid('$e')),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          child: Text(context.l10n.commonSave),
        ),
      ],
    ),
  );
}
