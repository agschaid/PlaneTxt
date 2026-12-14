import 'package:flutter/material.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/widgets/inline_markdown.dart';
import 'package:planetxt_core/planetxt_core.dart';

class RefillTodo {
  /// The task text, without its `- [ ]` marker.
  final String text;

  /// What was indented under the task's line, shown under its text here and
  /// written back with it where it goes.
  final String description;
  final String sourceDate;
  final String sourceDateDisplay;

  RefillTodo({
    required this.text,
    this.description = '',
    required this.sourceDate,
    required this.sourceDateDisplay,
  });
}

class RefillDialog extends StatefulWidget {
  /// Undone todos, grouped by [RefillTodo.sourceDate] in the order given.
  final List<RefillTodo> undoneTodos;

  /// Called with the chosen todos and the [CarryOver] the day is asked to
  /// follow: whether they leave their day, are copied, or are copied and put
  /// aside where they were.
  final void Function(List<RefillTodo> todos, {required CarryOver carryOver})
      onRefill;

  /// Indexes into [undoneTodos] selected when the dialog opens.
  final Set<int> initiallySelected;

  const RefillDialog({
    super.key,
    required this.undoneTodos,
    required this.onRefill,
    this.initiallySelected = const {},
  });

  @override
  State<RefillDialog> createState() => _RefillDialogState();
}

class _RefillDialogState extends State<RefillDialog> {
  // Indexes into undoneTodos: the same text can be undone on several days.
  late final Set<int> _selected = {...widget.initiallySelected};
  CarryOver _carryOver = CarryOver.move;

  /// Rows of the list: a day's header (its first todo's index, negated
  /// minus one) followed by that day's todo indexes.
  List<int> get _rows {
    final rows = <int>[];
    String? day;
    for (var i = 0; i < widget.undoneTodos.length; i++) {
      if (widget.undoneTodos[i].sourceDate != day) {
        day = widget.undoneTodos[i].sourceDate;
        rows.add(-i - 1);
      }
      rows.add(i);
    }
    return rows;
  }

  Iterable<int> _indexesOfDay(String date) => [
        for (var i = 0; i < widget.undoneTodos.length; i++)
          if (widget.undoneTodos[i].sourceDate == date) i,
      ];

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.refillTitle),
      content: SizedBox(
        width: double.maxFinite,
        height: 420,
        // A short screen, a long title or help text, and the fixed height is
        // no height at all: the whole content scrolls rather than overflow,
        // and the list of todos stands in it at its own length.
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Three choices that must fit a phone's dialog in every
              // language: chips, which step onto a second line when the
              // width runs out, where segments would only overflow it.
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final carryOver in CarryOver.values)
                    ChoiceChip(
                      label: Text(switch (carryOver) {
                        CarryOver.move => l10n.refillMove,
                        CarryOver.copy => l10n.refillCopy,
                        CarryOver.copyAndHide => l10n.refillCopyAndHide,
                      }),
                      selected: _carryOver == carryOver,
                      onSelected: (_) => setState(() {
                        _carryOver = carryOver;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                switch (_carryOver) {
                  CarryOver.move => l10n.refillMoveHelp,
                  CarryOver.copy => l10n.refillCopyHelp,
                  CarryOver.copyAndHide => l10n.refillCopyAndHideHelp,
                },
                style: Theme.of(context).textTheme.bodySmall,
              ),
              // A dialog is narrow on a phone, and these labels are the first
              // thing the width runs out for — so they wrap onto a second
              // line rather than overflow.
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _selected.addAll(
                        List.generate(widget.undoneTodos.length, (i) => i))),
                    child: Text(l10n.refillSelectAll),
                  ),
                  TextButton(
                    onPressed: () => setState(_selected.clear),
                    child: Text(l10n.refillSelectNone),
                  ),
                ],
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  if (row < 0) return _dayHeader(widget.undoneTodos[-row - 1]);
                  final todo = widget.undoneTodos[row];
                  return CheckboxListTile(
                    title: InlineMarkdown(data: todo.text),
                    subtitle: todo.description.isEmpty
                        ? null
                        : Text(
                            todo.description.replaceAll('\n', ' '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                    value: _selected.contains(row),
                    onChanged: (value) => setState(() {
                      if (value ?? false) {
                        _selected.add(row);
                      } else {
                        _selected.remove(row);
                      }
                    }),
                    dense: true,
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: _selected.isEmpty
              ? null
              : () {
                  final selectedTodos = [
                    for (var i = 0; i < widget.undoneTodos.length; i++)
                      if (_selected.contains(i)) widget.undoneTodos[i],
                  ];
                  widget.onRefill(selectedTodos, carryOver: _carryOver);
                  Navigator.of(context).pop();
                },
          child: Text(switch (_carryOver) {
            CarryOver.move => l10n.refillMoveHere,
            CarryOver.copy => l10n.refillCopyHere,
            CarryOver.copyAndHide => l10n.refillCopyAndHideHere,
          }),
        ),
      ],
    );
  }

  /// A day's header, with a checkbox for all of its todos.
  Widget _dayHeader(RefillTodo first) {
    final indexes = _indexesOfDay(first.sourceDate).toList();
    final selected = indexes.where(_selected.contains).length;
    return CheckboxListTile(
      title: Text(
        first.sourceDateDisplay,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
      tristate: true,
      value: selected == 0
          ? false
          : selected == indexes.length
              ? true
              : null,
      onChanged: (_) => setState(() {
        if (selected == indexes.length) {
          _selected.removeAll(indexes);
        } else {
          _selected.addAll(indexes);
        }
      }),
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }
}
