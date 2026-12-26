#!/bin/sh
# The desktop runner's starting, without a display and without Flutter.
#
#   linux/runner/run_tests.sh
#
# `start_up_request.h` is checked with nothing but a C++ compiler: which flag means
# which verb, what `--help` promises, and what the runner says about a word it did
# not understand. It is a header for exactly that reason.
#
# `start_up_ask.h` needs GIO, because the asking crossing a bus is the heart of the
# feature and the runner that speaks it in production needs GTK - and therefore a
# display, which a build machine does not have. So the same words are spoken here
# from a plain `GApplication`, on a session bus of its own, which is what
# `dbus-run-session` is for. On a machine that cannot give one - a security sandbox,
# or any place without systemd-logind for a bus to ask who is sitting at the console
# - the test says so and the script still passes: no bus is not a broken build.
#
# What is left for somebody's desktop, then, is what only a desktop can tell: that
# the window comes to the workspace the person typed the command on rather than
# staying where it was last, and that `gtk_window_present` is the call that does it.
#
#   planetxt --add-log-ui          # a cold start: the quick add, and the window
#                                  # stays afterwards
#   planetxt --add-todo-ui         # with a window already open: that one comes
#                                  # here, to this desktop, and opens on todos
#   planetxt --add-log             # says the word is not an option, and how it goes
#   planetxt --palmtop-ui          # says it does not know that one, and opens anyway
#   planetxt --help                # the text, and nothing started
set -e

here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
status=0

# -Wno-unused-function: the headers' helpers are `static` so that one of them can go
# unused in whichever translation unit does not need it, which is the point of a
# header but a warning to a compiler.
warn="-Wall -Wextra -Wno-unused-function"

echo "the command line"
g++ -std=c++11 $warn -o "$out/parser" "$here/start_up_request_test.cc"
"$out/parser" || status=1

echo
echo "the ask crossing a bus"
g++ -std=c++11 $warn -o "$out/ask" \
  $(pkg-config --cflags gio-2.0 gio-unix-2.0) \
  "$here/start_up_ask_test.cc" \
  $(pkg-config --libs gio-2.0 gio-unix-2.0)
if command -v dbus-run-session >/dev/null 2>&1; then
  # A bus of our own, so that this never speaks to the session's: a test that asked
  # the real session's PlaneTxt to open a window would be a test that interrupted
  # somebody.
  dbusdir=$(mktemp -d)
  chmod 700 "$dbusdir"
  XDG_RUNTIME_DIR="$dbusdir" dbus-run-session -- "$out/ask" || status=1
  rmdir "$dbusdir" 2>/dev/null || true
else
  "$out/ask" || status=1
fi

rm -rf "$out"
exit $status
