// The ask a second launch makes, tested without a display.
//
//   linux/runner/run_tests.sh
//
// The runner that speaks this in production is `my_application.cc`, which needs GTK
// and therefore a display: `planetxt --help` cannot even print its text with no
// display to open, because GtkApplication wants one before it looks at an argument.
// So the words are spoken here without GTK at all, in two depths.
//
// What needs nothing but GIO: that the interface description is XML a bus can read
// and names the method and its argument the way the caller spells them - a typo there
// is an app that silently never answers a second launch, with nothing but a startup
// warning to show for it - and that the word a caller sends is checked against the
// verbs, refused with a name said out loud when it is not one.
//
// What needs a bus, and skips on a machine that cannot give one: the round trip
// itself, a call arriving with its verb intact, a bad word answered with an error,
// and the one thing the whole feature leans on - that a second launch is told it is
// not the instance with the window. That last is the assumption the template's
// G_APPLICATION_NON_UNIQUE quietly threw away, and it is answered by glib rather than
// by anything here, which is exactly why it is worth checking rather than assuming.

#include "start_up_ask.h"

#include <glib.h>

#include <cstring>  // strstr, on the refusal's wording

namespace {

int failures = 0;
/// Whether the test just run gave up rather than checked anything, so that the
/// summary can say `skip` instead of `ok`: a build machine with no session bus has
/// not verified that an ask arrives, and printing `ok` there would be a lie about
/// the one thing the second launch depends on.
bool skipped = false;

void check(bool holds, const char* what) {
  if (!holds) {
    g_print("  FAIL  %s\n", what);
    ++failures;
  }
}

/// The verb `word` asks for, and whether the door let it through.
const char* answered(const char* word, GError** error) {
  return planetxt_ask_verb(g_variant_new("(s)", word), error);
}

/// The interface description, parsed the way a bus would parse it.
GDBusNodeInfo* parsed() {
  GError* error = nullptr;
  GDBusNodeInfo* node =
      g_dbus_node_info_new_for_xml(planetxt_ask_introspection, &error);
  if (node == nullptr) {
    g_print("  FAIL  the bus cannot read the interface: %s\n",
            error == nullptr ? "unknown" : error->message);
    ++failures;
  }
  return node;
}

void the_interface_is_one_a_bus_can_read() {
  g_autoptr(GDBusNodeInfo) node = parsed();
  if (node == nullptr) return;
  check(node->interfaces != nullptr && node->interfaces[0] != nullptr &&
            node->interfaces[1] == nullptr,
        "exactly one interface is described");
  check(g_strcmp0(node->interfaces[0]->name, PLANETXT_DBUS_INTERFACE) == 0,
        "and it is the one the caller spells");

  GDBusMethodInfo** methods = node->interfaces[0]->methods;
  check(methods[0] != nullptr && methods[1] == nullptr &&
            g_strcmp0(methods[0]->name, PLANETXT_DBUS_METHOD) == 0,
        "with exactly one method, Ask");
  GDBusArgInfo** in = methods[0]->in_args;
  check(in[0] != nullptr && in[1] == nullptr &&
            g_strcmp0(in[0]->name, "verb") == 0 &&
            g_strcmp0(in[0]->signature, "s") == 0,
        "taking one string, called verb");
  check(methods[0]->out_args == nullptr || methods[0]->out_args[0] == nullptr,
        "and saying nothing back: an ask is a telling of a word, not a question");
}

void every_verb_is_believed_and_nothing_else() {
  static const char* const verbs[] = {PLANETXT_VERBS};
  for (unsigned i = 0; i < sizeof(verbs) / sizeof(verbs[0]); ++i) {
    GError* error = nullptr;
    const char* heard = answered(verbs[i], &error);
    check(heard != nullptr && g_strcmp0(heard, verbs[i]) == 0, verbs[i]);
    check(error == nullptr, "and the verbs are not refused");
  }

  // The words a person might send instead, each of which the command line answers in
  // one way or another and the bus must not: the flag itself, which is a spelling
  // rather than a verb; the verb with the case the Dart enum uses, where the wire
  // wants the launcher's; the same word hyphenated or singular. `notesShortcuts` is
  // deliberately not here: it is the fifth verb, with a shortcut and a tile and no
  // flag, and a keybinding is allowed to ask for it.
  static const char* const not_verbs[] = {"--add-log-ui", "--addLog", "AddLog",
                                          "addlog",       "add-logs",
                                          "",             "dropTable"};
  for (unsigned i = 0; i < sizeof(not_verbs) / sizeof(not_verbs[0]); ++i) {
    GError* error = nullptr;
    check(answered(not_verbs[i], &error) == nullptr, not_verbs[i]);
    check(error != nullptr && error->domain == G_IO_ERROR &&
              error->code == G_IO_ERROR_INVALID_ARGUMENT,
          "refused as a bad argument, so the caller can say which");
    // The word itself in the message, because "no such verb" without the word is a
    // message that sends somebody to read the caller's source instead.
    check(error != nullptr &&
              strstr(error->message, not_verbs[i]) != nullptr,
          "and the word that was refused is named in the refusal");
    g_clear_error(&error);
  }
}

// ---- the bus itself

struct Heard {
  gchar* verb;
  int calls;
};

void handle_ask(GDBusConnection*, const char*, const char*, const char*,
                const char*, GVariant* parameters,
                GDBusMethodInvocation* invocation, gpointer user_data) {
  Heard* heard = static_cast<Heard*>(user_data);
  GError* error = nullptr;
  const char* verb = planetxt_ask_verb(parameters, &error);
  if (verb == nullptr) {
    g_dbus_method_invocation_return_gerror(invocation, error);
    g_error_free(error);
    return;
  }
  g_clear_pointer(&heard->verb, g_free);
  heard->verb = g_strdup(verb);
  ++heard->calls;
  g_dbus_method_invocation_return_value(invocation, nullptr);
}

/// The bus name a unique GApplication holds for itself. Built from the real one and
/// left distinct, so that this can never answer a real person's ask.
const char kAppId[] = "fr.rvier.planetxt.AskTest";

struct Speaker {
  Heard* heard;
  gboolean bus;
};

void export_ask_on(GApplication* app, gpointer user_data) {
  Speaker* speaker = static_cast<Speaker*>(user_data);
  speaker->bus = g_application_get_dbus_connection(app) != nullptr;
  if (!speaker->bus) return;  // said about, and skipped, by whoever asked
  g_autoptr(GDBusNodeInfo) node = parsed();
  if (node == nullptr) return;
  static const GDBusInterfaceVTable vtable = {handle_ask, nullptr, nullptr,
                                              {nullptr}};
  const guint id = g_dbus_connection_register_object(
      g_application_get_dbus_connection(app), PLANETXT_DBUS_PATH,
      node->interfaces[0], &vtable, speaker->heard, nullptr, nullptr);
  check(id != 0, "the object is exported on the instance's own connection");
}

gboolean send_ask(GApplication* app, const char* verb, GError** error) {
  GVariant* answer = g_dbus_connection_call_sync(
      g_application_get_dbus_connection(app), kAppId, PLANETXT_DBUS_PATH,
      PLANETXT_DBUS_INTERFACE, PLANETXT_DBUS_METHOD,
      g_variant_new("(s)", verb), nullptr, G_DBUS_CALL_FLAGS_NONE, -1, nullptr,
      error);
  if (answer == nullptr) return FALSE;
  g_variant_unref(answer);
  return TRUE;
}

void the_ask_crosses_a_bus() {
  g_autoptr(GApplication) running =
      g_application_new(kAppId, G_APPLICATION_DEFAULT_FLAGS);
  Heard heard = {nullptr, 0};
  Speaker speaker = {&heard, FALSE};
  g_signal_connect(running, "startup", G_CALLBACK(export_ask_on), &speaker);
  GError* error = nullptr;
  const gboolean registered = g_application_register(running, nullptr, &error);
  // Registration is not the thing to trust. With no session bus to speak of, GLib
  // quietly uses a fallback implementation in which registering always succeeds,
  // every process is the primary instance, and there is no connection at all - which
  // is worth knowing about in its own right, because it is the same fallback that
  // lets a second launch of PlaneTxt become a second writer, buslessly, on a machine
  // with no session bus. `my_application.cc` says so out loud when it meets it; here
  // it is the difference between a skip and a failure that means nothing.
  if (!registered || !speaker.bus) {
    skipped = true;
    g_print("      (no session bus%s: the round trip goes unchecked here)\n",
            registered ? "" : ", the bus refused to say");
    g_clear_error(&error);
    return;
  }

  // A second launch: what `planetxt --add-log-ui` becomes when a window is already
  // open. Being told it is remote is the whole signal that it must forward the word
  // and exit rather than open a second writer of the same days.
  {
    g_autoptr(GApplication) second =
        g_application_new(kAppId, G_APPLICATION_DEFAULT_FLAGS);
    check(g_application_register(second, nullptr, &error),
          "a second launch can register");
    check(g_application_get_is_remote(second),
          "and is told it is not the instance with the window");
    check(!g_application_get_is_remote(running),
          "while the one that got there first is not told that about itself");
  }

  static const char* const verbs[] = {PLANETXT_VERBS};
  for (unsigned i = 0; i < sizeof(verbs) / sizeof(verbs[0]); ++i) {
    error = nullptr;
    if (!send_ask(running, verbs[i], &error)) {
      g_print("  FAIL  %s never arrived: %s\n", verbs[i],
              error == nullptr ? "unknown" : error->message);
      ++failures;
      g_clear_error(&error);
      continue;
    }
    check(heard.verb != nullptr && g_strcmp0(heard.verb, verbs[i]) == 0,
          "and was heard as the verb it was sent as");
  }
  const int after_verbs = heard.calls;

  // And a word that is not one, across the bus rather than across a function call:
  // `org.planetxt.PlanetTxt` is a name anything in the session can call, so this is
  // the only thing between a mistyped keybinding and a Dart side wondering why
  // nothing happened.
  error = nullptr;
  check(!send_ask(running, "addPalmTop", &error),
        "a word that is not a verb is refused across the bus");
  check(error != nullptr && error->domain == G_IO_ERROR,
        "and the refusal is the same refusal, not a transport mystery");
  g_clear_error(&error);
  check(heard.calls == after_verbs, "and nothing was spent doing it");

  g_free(heard.verb);
}

}  // namespace

int main() {
  struct {
    const char* name;
    void (*run)();
  } tests[] = {
      {"the interface is one a bus can read", the_interface_is_one_a_bus_can_read},
      {"every verb is believed and nothing else",
       every_verb_is_believed_and_nothing_else},
      {"the ask crosses a bus", the_ask_crosses_a_bus},
  };
  for (unsigned i = 0; i < sizeof(tests) / sizeof(tests[0]); ++i) {
    const int before = failures;
    skipped = false;
    tests[i].run();
    g_print("%s  %s\n", failures != before ? "FAIL" : (skipped ? "SKIP" : "ok  "),
            tests[i].name);
  }
  g_print("%d failure%s\n", failures, failures == 1 ? "" : "s");
  return failures == 0 ? 0 : 1;
}
