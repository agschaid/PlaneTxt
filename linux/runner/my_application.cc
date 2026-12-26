#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"
#include "start_up_ask.h"
#include "start_up_request.h"

// What one desktop launch was asked to do, and the window it is for.
//
// The asking arrives by two doors. It is in the arguments of a process that is
// about to become the app - a cold start, where the person who typed the command
// wants the app still there after the line is written. Or it arrives over D-Bus as
// a call to `Ask`, which can only happen when the app is already open, and then the
// process that found it open forwards the word and is done, because a second
// PlaneTxt would be a second writer of the same days with its own cache of them.
// Both doors hand the same word to Dart, which is the one place that knows what the
// word means: which tab it belongs to, which dialogue it opens, which field takes
// the cursor.
//
// What neither door does is close the window afterwards. The window an ask arrives
// in is the one the person was already using, so however the asking ended, what is
// left is their own work: the day they had open, the note they were reading. A
// window that closed itself would be a thing worth having only when it opened only
// to ask, which is a window this build does not have yet.
struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;

  /// A `StartUpRequest` name owed to Dart, or null when nobody asked. It waits
  /// here because Dart can only be told once a view exists to carry the message,
  /// exactly as Android keeps the asking until the Dart side asks for it.
  gchar* pending_verb;

  /// The one window, and the channel to it. Both null until it is built.
  ///
  /// The channel is not owned here: a channel with a handler keeps itself alive
  /// through the messenger, and dies when the view's engine does, which is the
  /// same lifetime as the window's.
  GtkWindow* window;
  FlMethodChannel* start_up_channel;
  /// Whether Dart has been built enough to be told anything, which is answered by
  /// the first [getStartUpAsk] and never asked again. Until it is answered an ask
  /// waits above rather than being sent, because a telling with nobody to hear it
  /// is gone: the channel does not queue.
  gboolean dart_ready;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Said to Dart, which owns what a verb means: which tab it belongs to, which
// dialogue it opens, which field takes the cursor. See `desktop_start_up_service`
// on the Dart side, and `StartUpRequest` behind that.
static const char kChannelName[] = "fr.rvier.planetxt/desktop";

static void hand_the_ask_to_dart(MyApplication* self);

/// Say to Dart what was asked, as soon as there is a Dart to say it to.
static void hand_the_ask_to_dart(MyApplication* self) {
  if (self->pending_verb == nullptr || self->start_up_channel == nullptr) return;
  // A cold start's ask is normally read by Dart's own asking, below. Pushing it
  // before that would drop it, and a flag that works only when the app happens to
  // have been open first is the bug this whole file exists to avoid.
  if (!self->dart_ready) return;
  // Spent as it is sent, because the asking is one asking and a dialogue that
  // arrives twice is worse than one that never came. What Dart does next is the
  // app's business: it holds the asking until the folders are readable, exactly
  // as it does for a phone's shortcut.
  g_autoptr(FlValue) ask = fl_value_new_string(self->pending_verb);
  g_clear_pointer(&self->pending_verb, g_free);
  // No response asked for: this is a telling, not a question. A telling that
  // waits for an answer is how a second launch ends up alive behind the first,
  // holding its own exit open.
  fl_method_channel_invoke_method(self->start_up_channel, "askStartUp", ask,
                                  nullptr, nullptr, nullptr);
}

// The window is gone: the X in the title bar, which is the only way a window goes
// in this build, and the one way the app ends.
//
// Only the pointer is this file's business. `activate` and the ask above both look
// at it to decide whether to present a window or build one, so a pointer left
// pointing at destroyed memory is a present call on a corpse. GtkApplication knows
// the window is gone, because it made the window, so ending the app once nothing is
// left to show stays GtkApplication's job and not this file's.
static void on_window_destroyed(MyApplication* self) { self->window = nullptr; }

// Implements FlMethodChannelMethodCallHandler: Dart's side of the channel.
//
// Dart asks rather than being told for the cold start, because there is no moment
// on this side that says "the app is ready for it" - Dart knows when it has built
// the providers that can act on an ask, and the C++ side does not.
static void on_start_up_call(FlMethodChannel*, FlMethodCall* call,
                             gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  const gchar* method = fl_method_call_get_name(call);
  GError* error = nullptr;

  if (g_strcmp0(method, "getStartUpAsk") == 0) {
    // Dart saying it is here, and taking whatever was waiting when it said so.
    // Spent as it is answered: a second asking would be the same dialogue turning
    // up twice.
    self->dart_ready = TRUE;
    g_autoptr(FlValue) answer = fl_value_new_string(
        self->pending_verb == nullptr ? "" : self->pending_verb);
    g_clear_pointer(&self->pending_verb, g_free);
    fl_method_call_respond_success(call, answer, &error);
  } else {
    fl_method_call_respond_not_implemented(call, &error);
  }

  if (error != nullptr) {
    g_warning("planetxt: could not answer `%s': %s", method, error->message);
    g_error_free(error);
  }
}

/// The D-Bus `Ask` method, run on the instance that is already open.
///
/// A D-Bus method arrives on a worker thread and GTK may only be touched from the
/// main one, which is why the whole of it is handed to the default context - the
/// same reason Android's channel hops to the UI thread.
struct AskHere {
  MyApplication* self;
  gchar* verb;
};

static gboolean ask_here_in_main(gpointer user_data) {
  AskHere* ask = static_cast<AskHere*>(user_data);
  MyApplication* self = ask->self;
  g_free(self->pending_verb);
  self->pending_verb = ask->verb;  // taken from the heap, freed here or below
  delete ask;
  if (self->window == nullptr) return G_SOURCE_REMOVE;
  // This is the entire reason any of it is worth doing. `present` puts the window
  // on the desktop the person is standing on, not the one it was last on: a
  // shortcut that opened a window three desktops away would be worse than no
  // shortcut at all.
  gtk_window_present(self->window);
  hand_the_ask_to_dart(self);
  return G_SOURCE_REMOVE;
}

static void handle_ask_method(GDBusConnection*, const char*, const char*,
                              const char*, const char*, GVariant* parameters,
                              GDBusMethodInvocation* invocation,
                              gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  GError* error = nullptr;
  const char* verb = planetxt_ask_verb(parameters, &error);
  if (verb == nullptr) {
    // Better a call that says so than one quietly dropped: this is a program
    // calling a program, and a mistake here is somebody's keybinding that does
    // nothing forever.
    g_dbus_method_invocation_return_gerror(invocation, error);
    g_error_free(error);
    return;
  }
  g_main_context_invoke(nullptr, ask_here_in_main, new AskHere{self, g_strdup(verb)});
  // Answered at once: the calling process has done its part and has a process to
  // be out of. What the window goes on to do belongs to the person typing in it.
  g_dbus_method_invocation_return_value(invocation, nullptr);
}

static guint registration_id = 0;

static void export_the_ask_method(MyApplication* self) {
  GDBusConnection* bus = g_application_get_dbus_connection(G_APPLICATION(self));
  if (bus == nullptr) {
    // No session bus, so a second launch in this session will be its own process
    // and its own writer, as it always was. Said out loud because it is otherwise
    // a silent change, and it is the one case this whole file cannot prevent.
    g_warning("planetxt: no session bus, so a second launch will be a second"
              " instance rather than an ask");
    return;
  }
  g_autoptr(GDBusNodeInfo) node =
      g_dbus_node_info_new_for_xml(planetxt_ask_introspection, nullptr);
  if (node == nullptr) return;
  static const GDBusInterfaceVTable vtable = {
      handle_ask_method, nullptr, nullptr, {nullptr}};
  GError* error = nullptr;
  registration_id = g_dbus_connection_register_object(
      bus, PLANETXT_DBUS_PATH,
                                                      node->interfaces[0],
                                                      &vtable, self, nullptr,
                                                      &error);
  if (registration_id == 0) {
    g_warning("planetxt: cannot answer a second launch: %s",
              error == nullptr ? "unknown" : error->message);
    g_clear_error(&error);
  }
}

/// What a process does when it is not the one with the window: ask, and go away.
///
/// Waited for, and briefly. The method answers as soon as the word is in hand - before
/// anybody has typed anything, see `handle_ask_method` - so this is not a process
/// waiting on a person, and the timeout is there so that even a wedged instance cannot
/// hold a launcher's exec open. Waiting is the point: a launching process is on its way
/// out of `local_command_line` the moment this returns, and a call still queued when it
/// goes dies with it, which is a shortcut that does nothing and says nothing - a write
/// with no answer, the exact thing a socket or a file in `/tmp` was refused for.
static gboolean ask_the_running_instance(GApplication* application,
                                         const char* verb, GError** error) {
  GDBusConnection* bus = g_application_get_dbus_connection(application);
  if (bus == nullptr) {
    // Reachable in one odd case, and worth the sentence: with no session bus at all,
    // GLib's fallback tells every process it is the primary instance and hands back no
    // connection, so `g_application_get_is_remote` is not to be trusted on its own and
    // a null connection is the only way to find out. It is also what a bus that died
    // mid-session looks like from here.
    g_set_error_literal(error, G_IO_ERROR, G_IO_ERROR_NOT_CONNECTED,
                        "planetxt: no session bus to ask the running app with");
    return FALSE;
  }
  GVariant* answer = g_dbus_connection_call_sync(
      bus, APPLICATION_ID, PLANETXT_DBUS_PATH, PLANETXT_DBUS_INTERFACE,
      PLANETXT_DBUS_METHOD, g_variant_new("(s)", verb), nullptr,
      G_DBUS_CALL_FLAGS_NONE, 5000, nullptr, error);
  if (answer == nullptr) return FALSE;
  g_variant_unref(answer);
  return TRUE;
}

/// The argv of a launch, in whichever process is holding them.
///
/// `is_remote` says whether another instance already has the window. When it does,
/// the ask is passed on and this process is done: it never touches a file, which
/// is the one rule the whole design exists to keep - a second process is a second
/// writer of the same day, with its own cache and no word to the first.
static void handle_arguments(MyApplication* self, gchar** argv,
                             gboolean is_remote) {
  // The binary's own name is argv[0]; Dart is given what follows it, as the
  // template did.
  self->dart_entrypoint_arguments = g_strdupv(argv + 1);

  PlanetTxtAsk ask = planetxt_parse_args(argv);
  planetxt_explain(argv);

  if (ask.wants_help) {
    // To wherever this process's stdout goes, which is the terminal it was typed
    // in even when the app is already open somewhere else.
    g_print("%s", planetxt_usage());
    return;
  }

  if (ask.verb != nullptr && is_remote) {
    g_autoptr(GError) error = nullptr;
    if (ask_the_running_instance(G_APPLICATION(self), ask.verb, &error)) return;
    // The word did not cross, and this process has no window to keep it. Activation is
    // still worth asking for - from here it means the instance next door raising its
    // window, which is half of what was asked - but the verb goes missing, so the
    // failure is said: a shortcut that does nothing is the kind of bug nobody finds,
    // because it looks exactly like a shortcut that was never pressed.
    g_warning("%s", error->message);
  }

  if (ask.verb != nullptr) {
    // A cold start: the asking waits for a view to be sent to, and the window
    // stays open afterwards, as it does after a phone's shortcut.
    g_free(self->pending_verb);
    self->pending_verb = g_strdup(ask.verb);
  }

  g_application_activate(G_APPLICATION(self));
}

// Implements GApplication::local_command_line, which is the vfunc the launched process
// itself reaches: the one with the argv in hand, whether or not it turns out to be the
// one with a window.
//
// The default implementation of this vfunc is what forwards a command line to the
// primary instance over D-Bus, and it is also what becomes a bare activate when an
// application does not say it handles command lines - which is how the template behaved,
// and why arguments used to land nowhere whenever a window happened to be open. The
// forwarding is done here instead, with one call of this app's own, which keeps the ask a
// word this app understands rather than an argv in a property nobody reads.
//
// `command_line`, where a forwarded argv would arrive in the primary instance, is
// therefore not implemented. It only ever runs if G_APPLICATION_HANDLES_COMMAND_LINE asks
// for the forwarding that was just declined, and an argument handler that is unreachable
// but looks live is a trap for whoever reads this next. Everything this app does with
// arguments comes through this one door.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("planetxt: cannot join the session: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }
  // Spoken to the process by whoever launched it, out of its own argv. The instance with
  // the window hears the same words over `Ask`, in `ask_here_in_main`.
  handle_arguments(self, *arguments, g_application_get_is_remote(application));
  *exit_status = 0;
  return TRUE;
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
  // The channel exists with the view: before there is a view there is no Dart to
  // speak to, which is why an ask from a cold start waits above rather than being
  // sent here and now.
  FlBinaryMessenger* messenger =
      fl_engine_get_binary_messenger(fl_view_get_engine(view));
  g_autoptr(FlMethodCodec) codec = FL_METHOD_CODEC(fl_standard_method_codec_new());
  self->start_up_channel =
      fl_method_channel_new(messenger, kChannelName, codec);
  fl_method_channel_set_method_call_handler(self->start_up_channel,
                                            on_start_up_call, self, nullptr);
  hand_the_ask_to_dart(self);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  // A second activation of a running app is not a second window: it is the same
  // window, brought to wherever the person is now.
  if (self->window != nullptr) {
    gtk_window_present(self->window);
    hand_the_ask_to_dart(self);
    return;
  }

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users are using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "planetxt");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "planetxt");
  }

  gtk_window_set_default_size(window, 1280, 720);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));

  self->window = window;
  // Only so that this file stops presenting a window that is gone; see
  // [on_window_destroyed].
  g_signal_connect_swapped(window, "destroy", G_CALLBACK(on_window_destroyed),
                           self);
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);

  // Only the instance that owns the bus name has a window to give away.
  if (!g_application_get_is_remote(application)) {
    export_the_ask_method(MY_APPLICATION(application));
  }
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  if (registration_id != 0) {
    GDBusConnection* bus = g_application_get_dbus_connection(application);
    if (bus != nullptr) {
      g_dbus_connection_unregister_object(bus, registration_id);
    }
    registration_id = 0;
  }
  self->start_up_channel = nullptr;
  self->window = nullptr;
  self->dart_ready = FALSE;

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  g_clear_pointer(&self->pending_verb, g_free);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the app to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  // Unique, which is the point of all of the above. The template asked for
  // G_APPLICATION_NON_UNIQUE: the id was set, which is how a window manager
  // matches a window to a .desktop file, but nothing was unique, so every launch
  // of this app has been its own process with its own cache writing to the same
  // days, and nothing said so.
  //
  // G_APPLICATION_HANDLES_COMMAND_LINE is deliberately not asked for: it is what
  // makes the default `local_command_line` forward an argv to the primary
  // instance, and this app forwards one word instead, in the function above.
  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, nullptr));
}
