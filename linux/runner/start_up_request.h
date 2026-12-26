/// What this launch of the desktop app was asked to do, read off the command
/// line.
///
/// Header-only, free of any GTK include and of anything but the standard
/// library, because the point is that a test can compile it with nothing but a
/// C++ compiler: the mapping from a flag to a verb is the one part of the runner
/// that can be checked without a display, and it is the part a person's
/// keystrokes depend on. `start_up_request_test.cc` next door does exactly that,
/// with `g++ -std=c++11` and no framework.
///
/// The words are the launcher shortcut's and the enum's: `StartUpRequest` in
/// Dart, and the `<extra>` values in `res/xml/shortcuts.xml`. One verb, three
/// spellings, because a flag, a shortcut and an intent extra are one asking
/// arriving by three doors - and a test in `test/screens/quick_go_tos_test.dart`
/// reads all three back off the files to check they still agree.
#ifndef PLANETXT_START_UP_REQUEST_H_
#define PLANETXT_START_UP_REQUEST_H_

#include <cstdio>
#include <cstring>

typedef struct {
  /// A `StartUpRequest` name, or null when nobody asked for anything.
  const char* verb;
  /// Whether `--help` or `-h` was among the arguments, so that whoever received
  /// them can print the usage and stop. The parser prints nothing at all: it is
  /// the caller that knows whether this is a terminal worth writing to, and a
  /// parser with side effects is a parser whose tests assert on stdout.
  int wants_help;
} PlanetTxtAsk;

/// The five verbs, as the Dart enum spells them, and as the launcher's
/// `shortcutId` spells them too. `notesShortcuts` has a shortcut and a tile but
/// no flag: it opens a place rather than doing a thing, and a command line is a
/// list of things to do. That is why there are four flags and five verbs, and
/// why the test checks the flags one way only.
#define PLANETXT_VERBS \
  "note", "addLog", "addTodo", "addBacklog", "notesShortcuts"

/// The flags and the verbs they mean, in pairs: the word after a `--`, then the
/// verb. Each ends in `-ui` because not one of them does anything on its own:
/// they open the UI in a state that makes the doing easy, which is the whole
/// difference from a CLI that writes the line for you - and a person at a
/// terminal, with an app that can already write the line, does not want a second
/// and dumber way of writing it.
#define PLANETXT_FLAGS                     \
  "--note-ui", "note", "--add-log-ui", "addLog", "--add-todo-ui", "addTodo", \
      "--add-backlog-ui", "addBacklog"

/// What `planetxt --help` prints. A test reads the flags out of this text and
/// checks they are the flags below, because a flag that works and is not
/// mentioned is a flag nobody finds, and the reverse is a person typing something
/// that does nothing.
static const char* planetxt_usage(void) {
  return
      "Usage: planetxt [OPTION]\n"
      "\n"
      "Each option opens PlaneTxt with the writing already started. None of them\n"
      "writes anything by itself: they put the cursor somewhere and leave the\n"
      "words to you. With a window already open the ask goes to that window - one\n"
      "PlaneTxt writes your days, never two - and it comes to the desktop you are\n"
      "on, going away again once you have written.\n"
      "\n"
      "  --note-ui         the notes, cursor in the field that searches and makes\n"
      "  --add-log-ui      today's quick add, standing on the logs\n"
      "  --add-todo-ui     today's quick add, standing on the todos\n"
      "  --add-backlog-ui  the pile's capture: a line with no day yet\n"
      "  -h, --help        this text\n";
}

/// The verb `word` asks for, or null when it asks for nothing known.
static const char* planetxt_parse_flag(const char* word) {
  static const char* const pairs[] = {PLANETXT_FLAGS};
  for (unsigned i = 0; i < sizeof(pairs) / sizeof(pairs[0]); i += 2) {
    if (std::strcmp(word, pairs[i]) == 0) return pairs[i + 1];
  }
  return 0;
}

/// The verb the last flag in argv asked for, and whether `--help` was asked too.
///
/// Last wins rather than first, as it does everywhere else in this app: the last
/// thing asked is the thing a person meant, and a command recalled from a shell's
/// history with a second flag added is one ask with a leftover in front of it.
///
/// Prints nothing; see [planetxt_explain], which is the same walk and says what
/// this one decided to ignore.
static PlanetTxtAsk planetxt_parse_args(char** argv) {
  PlanetTxtAsk ask = {0, 0};
  for (char** arg = argv; arg != 0 && *arg != 0; ++arg) {
    const char* word = *arg;
    // `-h` alone, because everyone types it and it costs one condition; every
    // other single dash is left alone, since a future `-o file` of GTK's or a
    // plugin's is not this file's business to complain about.
    if (std::strcmp(word, "-h") == 0) {
      ask.wants_help = 1;
      continue;
    }
    if (word[0] != '-' || word[1] != '-') continue;
    const char* verb = planetxt_parse_flag(word);
    if (verb != 0) {
      ask.verb = verb;
    } else if (std::strcmp(word, "--help") == 0) {
      ask.wants_help = 1;
    }
  }
  return ask;
}

/// The option a person meant when `word` asked for nothing, or null when no guess
/// is worth making.
///
/// Two shapes are worth answering. The flag with its `-ui` left off is what a
/// shell's history hands back, and the word is otherwise exactly the one they wanted
/// to type. And the verb itself: `--help` lists the flags, the launcher's shortcuts
/// and the D-Bus method both speak `addLog`, and a person who has just read either
/// types `--addLog` once before learning better. A wrong guess is worse than the
/// plain warning, so the answer is only made when the guess is itself a flag this
/// code would honour.
static const char* planetxt_suggest_flag(const char* word) {
  static const char* const pairs[] = {PLANETXT_FLAGS};
  const unsigned count = sizeof(pairs) / sizeof(pairs[0]);
  char guess[128];
  const unsigned length = std::strlen(word);
  if (length + 4 >= sizeof(guess)) return 0;

  // The flag minus its `-ui`.
  std::snprintf(guess, sizeof(guess), "%s-ui", word);
  for (unsigned i = 0; i < count; i += 2) {
    if (std::strcmp(guess, pairs[i]) == 0) return pairs[i];
  }

  // The verb, with its camelCase spelled the way options are: `--addLog' is the
  // asking `addLog' wearing the shape of `--add-log-ui'.
  int at = std::snprintf(guess, sizeof(guess), "--");
  for (const char* c = word + 2; *c != '\0'; ++c) {
    if (at + 2 >= static_cast<int>(sizeof(guess))) return 0;
    if (*c >= 'A' && *c <= 'Z') {
      guess[at++] = '-';
      guess[at++] = static_cast<char>(*c - 'A' + 'a');
    } else {
      guess[at++] = *c;
    }
  }
  std::snprintf(guess + at, sizeof(guess) - at, "-ui");
  for (unsigned i = 0; i < count; i += 2) {
    if (std::strcmp(guess, pairs[i]) == 0) return pairs[i];
  }
  return 0;
}

/// Say what [planetxt_parse_args] is about to ignore, on stderr, and nothing when
/// there is nothing to say.
///
/// Unknown options are said out loud and otherwise passed over. A person who
/// typos `--palmtop-ui` wants the app, not an error, and an app that refuses to
/// start because of a stale window-manager keybinding is an app that gets
/// deleted. A near miss - the verb, or the flag with its `-ui` gone - is answered
/// with the spelling that works, because the word they wanted is one keystroke from
/// the one they typed and they will not think to look it up twice.
static void planetxt_explain(char** argv) {
  for (char** arg = argv; arg != 0 && *arg != 0; ++arg) {
    const char* word = *arg;
    if (word[0] != '-' || word[1] != '-') continue;
    if (planetxt_parse_flag(word) != 0) continue;
    if (std::strcmp(word, "--help") == 0 || std::strcmp(word, "-h") == 0)
      continue;
    const char* guess = planetxt_suggest_flag(word);
    if (guess != 0) {
      std::fprintf(stderr,
                   "planetxt: `%s' is not an option; the one that does this is "
                   "`%s'.\n",
                   word, guess);
    } else {
      std::fprintf(stderr, "planetxt: unknown option `%s', ignored.\n", word);
    }
  }
}

#endif  // PLANETXT_START_UP_REQUEST_H_
