/// The signs a todo carries between its checkbox and its words.
///
/// A group of them stands after the space the checkbox needs and before the
/// text, so `- [ ] !_ Buy milk` says three things of one line: it is owed, it
/// matters, and it is the one being worked on. The box itself is left the
/// checkbox every other reader knows, which is the whole reason the signs are
/// put beside it rather than inside it: GitHub's own renderer, pandoc and the
/// `grep -c '^- \[ \]'` of some shell script all need `[ ]` followed by a
/// space to see a task at all, and a sign written in front of that space takes
/// the task away from every one of them. Read the other way round, a line the
/// app marked says its state to this app and its todo to everybody else.
library;

enum TodoMark {
  /// `!` - this one matters more than the rest of the day.
  important('!'),

  /// `?` - waiting on something, so not doable as things stand.
  parked('?'),

  /// `_` - the thing being worked on.
  working('_');

  /// The character the sign is written as.
  final String sign;

  const TodoMark(this.sign);

  /// Every sign, in the order a group is written in: [important] first and
  /// then the two states, which is how a diff of a day and a day read back
  /// agree about what one tap did.
  static const List<TodoMark> inWrittenOrder = [important, parked, working];

  /// The group [signs] spells: a sign written twice means the same thing
  /// once, and the order it was written in is kept for whatever reads it but
  /// means nothing to [posture].
  static Set<TodoMark> parse(String signs) => {
        for (final mark in inWrittenOrder) //
          if (signs.contains(mark.sign)) mark,
      };

  /// [marks] as the file holds them, which is empty for a todo that says
  /// nothing about itself.
  static String write(Iterable<TodoMark> marks) =>
      inWrittenOrder.where(marks.contains).map((m) => m.sign).join();

  /// What [marks] say about where the todo stands: [parked] beats [working],
  /// because a thing that waits cannot also be the thing in hand, and a line
  /// written by hand that claims both is better served by the quieter of the
  /// two answers. Important is no answer here: it is said alongside either,
  /// not instead of one.
  static TodoMark? posture(Set<TodoMark> marks) => marks.contains(parked)
      ? parked
      : marks.contains(working)
          ? working
          : null;
}
