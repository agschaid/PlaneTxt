// The command line of the desktop app, tested without a display.
//
// Built by `run_tests.sh` next door with nothing but a C++ compiler: the header
// under test includes no GTK, which is the whole reason it is a header and the
// runner is a runner. The mapping from a flag to a verb is the one part of the
// C++ that a person's keystrokes depend on, and it is the part that can be
// checked here.
//
// The other side of this mapping is Dart's `StartUpRequest` and Android's
// `shortcuts.xml`; `test/screens/quick_go_tos_test.dart` reads all three off the
// files and checks they agree. What is checked here is the parsing, not the
// agreement.

#include "start_up_request.h"

#include <unistd.h>

#include <cstdio>
#include <cstring>
#include <fstream>
#include <string>

static int failures = 0;

static void check(bool holds, const char* what) {
  if (!holds) {
    std::printf("  FAIL  %s\n", what);
    ++failures;
  }
}

/// A argv, built the way GApplication hands one over: words, then a null.
struct Args {
  char** argv;
  Args(std::initializer_list<const char*> words) {
    argv = new char*[words.size() + 1];
    int i = 0;
    for (std::initializer_list<const char*>::const_iterator w = words.begin();
         w != words.end(); ++w, ++i) {
      argv[i] = strdup(*w);
    }
    argv[words.size()] = 0;
  }
  ~Args() {
    for (int i = 0; argv[i] != 0; ++i) std::free(argv[i]);
    delete[] argv;
  }
};

static void each_flag_names_its_verb() {
  static const char* const pairs[] = {PLANETXT_FLAGS};
  for (unsigned i = 0; i < sizeof(pairs) / sizeof(pairs[0]); i += 2) {
    Args argv = {pairs[i]};
    PlanetTxtAsk ask = planetxt_parse_args(argv.argv);
    check(ask.verb != 0 && std::strcmp(ask.verb, pairs[i + 1]) == 0,
          pairs[i]);
  }
}

static void nobody_asked() {
  {
    Args argv = {};
    check(planetxt_parse_args(argv.argv).verb == 0, "no arguments");
  }
  {
    Args argv = {"/home/me/notes.md"};
    PlanetTxtAsk ask = planetxt_parse_args(argv.argv);
    check(ask.verb == 0, "a file is not a verb");
    planetxt_explain(argv.argv);  // and says nothing about it
  }
  {
    // Typed at a terminal, the app still starts: an app that refuses to open
    // because of a stale keybinding is an app that gets deleted.
    Args argv = {"--palmtop-ui"};
    check(planetxt_parse_args(argv.argv).verb == 0, "an unknown flag asks for nothing");
  }
}

static void the_last_flag_wins() {
  Args argv = {"--note-ui", "--add-log-ui"};
  PlanetTxtAsk ask = planetxt_parse_args(argv.argv);
  check(ask.verb != 0 && std::strcmp(ask.verb, "addLog") == 0,
        "the last ask is the one meant");
}

static void a_verb_replaced_is_still_a_verb() {
  // The other order, because "last wins" means both orders and not one.
  Args argv = {"--add-log-ui", "--note-ui"};
  PlanetTxtAsk ask = planetxt_parse_args(argv.argv);
  check(ask.verb != 0 && std::strcmp(ask.verb, "note") == 0,
        "the first flag is the one dropped");
}

static void the_help() {
  {
    Args argv = {"--help"};
    PlanetTxtAsk ask = planetxt_parse_args(argv.argv);
    check(ask.wants_help != 0, "--help is heard");
    check(ask.verb == 0, "--help opens nothing");
  }
  {
    Args argv = {"-h"};
    check(planetxt_parse_args(argv.argv).wants_help != 0, "-h is heard");
  }
  check(std::strlen(planetxt_usage()) > 200, "and there is a text to print");
}

/// The usage names what the code answers: a flag that works and is not mentioned
/// is a flag nobody finds, and one that is mentioned and does not work is a
/// person typing something that does nothing forever.
static void the_usage_names_exactly_the_flags() {
  static const char* const pairs[] = {PLANETXT_FLAGS};
  const std::string usage = planetxt_usage();
  unsigned named = 0;
  for (unsigned i = 0; i < sizeof(pairs) / sizeof(pairs[0]); i += 2) {
    if (usage.find(pairs[i]) == std::string::npos) {
      std::printf("  FAIL  `%s' works but the help never mentions it\n",
                  pairs[i]);
      ++failures;
    }
    ++named;
  }
  // And nothing in the help that the code would not answer, line by line: a
  // bullet that begins with two dashes is a promise about a flag.
  const char* line = usage.c_str();
  for (const char* at = line; *at != '\0'; ++at) {
    if (at[0] != '-' || at[1] != '-' || (at != line && at[-1] != ' ')) continue;
    const char* end = at;
    while (*end != '\0' && *end != ' ' && *end != '\n') ++end;
    const std::string word(at, end);
    bool known = word == "--help";  // said in the help, answered by the parser
    for (unsigned i = 0; i < sizeof(pairs) / sizeof(pairs[0]); i += 2) {
      if (word == pairs[i]) known = true;
    }
    if (!known) {
      std::printf("  FAIL  the help promises `%s', which nothing answers\n",
                  word.c_str());
      ++failures;
    }
    at = end;
  }
  check(named == 4, "four flags: one per thing to do, none for the place");
}

/// The five verbs, which are the launcher's shortcut ids and the Dart enum's
/// values as well. Four have flags; `notesShortcuts` is the one that does not,
/// because it opens a place rather than doing a thing.
static void the_verbs_are_five_and_four_have_flags() {
  static const char* const verbs[] = {PLANETXT_VERBS};
  static const char* const pairs[] = {PLANETXT_FLAGS};
  const unsigned verbs_count = sizeof(verbs) / sizeof(verbs[0]);
  check(verbs_count == 5, "five verbs");
  for (unsigned v = 0; v < verbs_count; ++v) {
    bool flagged = false;
    for (unsigned i = 1; i < sizeof(pairs) / sizeof(pairs[0]); i += 2) {
      if (std::strcmp(pairs[i], verbs[v]) == 0) flagged = true;
    }
    bool shortcut_only = std::strcmp(verbs[v], "notesShortcuts") == 0;
    check(flagged != shortcut_only, verbs[v]);
  }
}

/// What `planetxt_explain` says to stderr about argv, and nothing but that.
///
/// The runner's warnings are the only answer a typo gets, so they are worth
/// hearing: the file is said out loud rather than read back from a buffer because
/// that is what the function writes to, and a test that could not hear stderr would
/// be testing that a warning is a call to nothing.
static std::string what_is_said(char** argv) {
  std::fflush(stderr);
  const int saved = ::dup(::fileno(stderr));
  const char* path = "/tmp/planetxt_explain_test.txt";
  std::freopen(path, "w", stderr);
  planetxt_explain(argv);
  std::fflush(stderr);
  ::dup2(saved, ::fileno(stderr));
  ::close(saved);

  std::ifstream file(path);
  check(file.is_open(), "the test can hear stderr");
  std::string said((std::istreambuf_iterator<char>(file)),
                   std::istreambuf_iterator<char>());
  std::remove(path);
  return said;
}

static void a_word_nobody_knows_is_said_out_loud() {
  {
    Args argv = {"--palmtop-ui"};
    const std::string said = what_is_said(argv.argv);
    check(said.find("--palmtop-ui") != std::string::npos,
          "the word a person typed is the word said back");
    check(said.find("unknown") != std::string::npos, "and called unknown");
  }
  {
    // The two near misses, both of which are the word they wanted with one thing
    // wrong with it: the flag with its `-ui' left off, which is what a shell's
    // history gives back, and the verb as the launcher and `--help' spell it.
    Args argv = {"--add-log"};
    const std::string said = what_is_said(argv.argv);
    check(said.find("--add-log-ui") != std::string::npos, "the spelling that works");
  }
  {
    Args argv = {"--addLog"};
    const std::string said = what_is_said(argv.argv);
    check(said.find("--add-log-ui") != std::string::npos,
          "a camelCase verb is guessed at too, dashes and all");
  }
  {
    // And no guess for `--palmtop-ui'. A suggestion is a promise that the word
    // works, so the one place it must not appear is where nothing would.
    Args argv = {"--palmtop-ui"};
    const std::string said = what_is_said(argv.argv);
    check(said.find("is not an option") == std::string::npos,
          "a word nobody knows is called unknown, not guessed at");
    check(said.find("--palmtop-ui") != std::string::npos, "and said back anyway");
  }
  {
    // The place among the verbs has no flag - a command line is a list of things to
    // do - so the asking a person makes for it gets the plain warning rather than a
    // spelling that would then do nothing.
    Args argv = {"--notesShortcuts"};
    const std::string said = what_is_said(argv.argv);
    check(said.find("unknown") != std::string::npos,
          "a place is not offered a flag that does not exist");
  }
  {
    // Said nothing about: a flag that works, a file somebody meant to open, and
    // `--help`. A runner that grumbled at all three would teach a person to read
    // past its output, which is the same as teaching them the warning means nothing.
    Args good = {"--note-ui", "/home/me/notes.md", "--help"};
    check(what_is_said(good.argv).empty(), "a thing asked for correctly is quiet");
  }
}

int main() {
  struct {
    const char* name;
    void (*run)();
  } tests[] = {
      {"each flag names its verb", each_flag_names_its_verb},
      {"nobody asked", nobody_asked},
      {"the last flag wins", the_last_flag_wins},
      {"a verb replaced is still a verb", a_verb_replaced_is_still_a_verb},
      {"the help", the_help},
      {"the usage names exactly the flags", the_usage_names_exactly_the_flags},
      {"the verbs are five and four have flags",
       the_verbs_are_five_and_four_have_flags},
      {"a word nobody knows is said out loud",
       a_word_nobody_knows_is_said_out_loud},
  };
  for (unsigned i = 0; i < sizeof(tests) / sizeof(tests[0]); ++i) {
    const int before = failures;
    tests[i].run();
    std::printf("%s  %s\n", failures == before ? "ok  " : "FAIL",
                tests[i].name);
  }
  std::printf("%d failure%s\n", failures, failures == 1 ? "" : "s");
  return failures == 0 ? 0 : 1;
}
