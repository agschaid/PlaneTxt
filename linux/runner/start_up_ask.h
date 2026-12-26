/// How one desktop instance tells another what a person asked for.
///
/// This lives beside [planetxt_parse_args] rather than in `my_application.cc` for
/// one reason: the asking crossing a bus is the heart of the feature - it is what
/// makes a second launch a request rather than a second program writing the same
/// day - and the runner that speaks it needs GTK and a display, which a test on
/// somebody's build machine does not have. Spelled out here, the words a person
/// typed can be sent over a real bus and read back at the other end with nothing
/// but GIO. `start_up_ask_test.cc` does exactly that.
#ifndef PLANETXT_START_UP_ASK_H_
#define PLANETXT_START_UP_ASK_H_

#include <gio/gio.h>

#include "start_up_request.h"

// The name, path and interface the running instance answers on.
//
// The bus is no favour: a unique `GApplication` holds a session-bus registration for
// its instance already, which is what makes a call here dependable rather than
// best-effort. The interface is the application id spelled backwards, as the
// convention goes.
#define PLANETXT_DBUS_INTERFACE "org.planetxt.PlanetTxt"
#define PLANETXT_DBUS_PATH "/org/planetxt/PlanetTxt"
#define PLANETXT_DBUS_METHOD "Ask"

// The one method, and the one word it takes. An ask that needs more than a verb to
// say itself would be a second command line on the bus, and a command line is the
// thing being translated here.
static const char planetxt_ask_introspection[] =
    "<node>"
    "<interface name='" PLANETXT_DBUS_INTERFACE "'>"
    "<method name='" PLANETXT_DBUS_METHOD "'>"
    "<arg type='s' name='verb' direction='in'/>"
    "</method>"
    "</interface>"
    "</node>";

/// The verb a caller is allowed to ask for, or null and an error saying otherwise.
///
/// Checked at the door rather than trusted, because the caller is a program and a
/// mistake there is somebody's keybinding that does nothing forever. Answering with
/// a name this instance does not know would be worse: Dart logs it and spends
/// nothing, and the keybinding stays broken with nothing anywhere to read.
static const char* planetxt_ask_verb(GVariant* parameters, GError** error) {
  static const char* const verbs[] = {PLANETXT_VERBS};
  const gchar* word = nullptr;
  g_variant_get(parameters, "(&s)", &word);
  if (word != nullptr) {
    for (unsigned i = 0; i < sizeof(verbs) / sizeof(verbs[0]); ++i) {
      if (g_strcmp0(word, verbs[i]) == 0) return verbs[i];
    }
  }
  g_set_error(error, G_IO_ERROR, G_IO_ERROR_INVALID_ARGUMENT,
              "planetxt: no such verb: %s", word == nullptr ? "" : word);
  return nullptr;
}

#endif  // PLANETXT_START_UP_ASK_H_
