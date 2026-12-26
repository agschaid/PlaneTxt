This fork holds many and multiple changes . . . that are most likely never going to be merged back. Need to tidy up lots of it still. But I am using it on my daily driver. Among the changes are:

* semantic changes in dailies files:
  * all elements can have bodies now
  * bodies can have elements on their own
  * there is a config that interprets rogue lines only as notes when they are in the `# Notes` chapter (diary moder)
* body of all elements is shown in the UI (colapsed by default and can be exapnded)
* location of dailies can be changed
* support for sub-folders in daily names (yyy/mm/dd.md)
* semantic config (daily layout, location of dailies, regex for daily elements) is checked in and travels with the repo
* basic support for a backlog file
  * collect todos that are not yet scheduled
  * nag user about todos that that are unprocessed (not in propper TODO shape)
* support for all-day events
* desktop: file edits in a real terminal editor (vim by default)
* logs can include a timestamp in quick add (I want this because my `# Events` section will be controlled/filled by an external script)
* add a `planetxt-cli` programm that allows to
  * extract structured data from a day
  * append to a specfic section
  * replace the content of a specific section
* add support for non-markdown files in `notes` (read- and serach-only)
* hide content (using `>> `)
* postpone TODOs to a future date
* when postponing or carrying over a TODO leave a "gravestone" line (commented via `>> ` that includes where the TODO went)
* support for solarized theme
* allow controling dark/light theme by monitoring a local file
* make all calendars start on the same day and make that day configurable
* allow and keep spaces in note names
* special semantics for TODOs:
  * `- [ ] ! text` : is important. Gets a red checkbox (all others are always green now)
  * `- [ ] _ text` : what I am working on right now. Will always show on top of the list with bold font
  * `- [ ] ? text` : blocked or waiting for something. Will always show on the bottom of the list with italic font


# PlaneTxt

Todo, agenda, journal and notes in plain Markdown files.

PlaneTxt is an opinionated, future-proof app to manage your life in plain text. Everything lives in a folder you own: one Markdown file per day for your events, todos and journal, plus a tree of notes. There is no database, no account, no network access. Sync the folder with Syncthing, Dropbox or anything else, and open the files with any editor.

PlaneTxt (formerly Planova) is the successor of MOrg: it replaces the calendar.txt and todo.txt pair with structured dailies that are easier to scale, search and sync.

<p align="center">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/1.png" width="30%" alt="Calendar with today's events and tasks" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/2.png" width="30%" alt="Day editor showing the raw Markdown" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/3.png" width="30%" alt="Notes list with folders" />
</p>
<p align="center">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/5.png" width="30%" alt="Calendar in dark mode" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/6.png" width="30%" alt="Notes in dark mode" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/4.png" width="30%" alt="Settings" />
</p>

## Features

- **Calendar view**: a month calendar with the events and tasks of the selected day below it. Days with content show colored markers. A week begins on the day the app's language says - Monday in French, Sunday in American English - or on Monday, Saturday or Sunday if you choose one in Settings; the grid, the week review and the date pickers all begin the week there.
- **Daily files**: each day is a Markdown file with Events, Todos, Logs and Notes sections. Both the template and the file name (`YYYYMMDD` by default, e.g. `YYYY-MM-DD-Agenda`) are configurable. When a day lost one of its chapter headers, the editor says so over the text - a chip per chapter, naming the line its header stands on or that the day holds none - and **Fix headers** writes the missing ones before you save; a day in order shows nothing. The Settings dialogs of the template and the four patterns say, while they are typed, whether a chapter can be grown that way and which template line to lift when it cannot.
- **Todos**: tap a todo to check or uncheck it. Todos, logs and notes show their Markdown rendered, like events. Each morning PlaneTxt offers to carry over the todos left undone on the last day that has some; you can also move, copy, or copy and hide unfinished todos from any previous day, and a todo takes what is written under it with it. Copying and hiding writes the copied todo on the selected day and puts its line aside behind `>>`: the old day keeps it to read, and shows it nowhere. Long-press a todo for three things to do with it on the spot: **Hide** puts its line aside behind `>>`, **Postpone** asks which day should take it, moves it there with what is written under it, and leaves `>> moved to 18.12.2026 - [ ] Call the plumber` where it stood, so the day it left says where the todo went. Both come with an Undo. The third, fourth and fifth entries say what the todo is rather than where it goes - **Important**, **Working on it**, **Waiting for something** - and each is a toggle, a check standing beside the one the line already says. An important todo's box is red, the one in hand is bold and leads the section, and the one that waits is dimmed and stands below the rest; what the day is done with is below all of them. In the file the three are signs written after the checkbox, `- [ ] ! Call the plumber`, which is a mark every other reader ignores and this one reads. See [the format](#file-format) for the group of signs.
- **Events**: `- @09:30 Team standup` becomes a timed event, with its Markdown rendered - bold, lists, and links that open in your browser - and a reminder before it starts: one hour by default, adjustable or off in Settings. Tapping the reminder opens its day. On Linux, reminders only fire while PlaneTxt is running. `- @ Birthday of Sam`, with no hour after the `@`, belongs to the day rather than to an hour of it: it is reminded at a morning hour you choose in Settings, or never. What you indent under an event is its description, and it can run over several paragraphs, tasks and other events included: they stay part of the note about the event and are listed by the day besides.
- **Quick add**: add an event, a todo or a log to a day without opening the editor, an event of the whole day included. A log carries the hour it was added at - not a question about which hour, the one on the clock as the line is written - so the day lists the thing it happened among its events, while the file keeps it in the Logs chapter, where a thing that happened is kept. The hour can be left off, and the line is a plain `- !` log.
- **Search**: find any day or note from the calendar, ignoring case and accents.
- **Week review**: what got done, what is still open, what keeps being carried over, and the week's events.
- **Notes**: a searchable list of notes grouped in folders you can fold, with share, archive, rename and delete. The field above the list is a prompt as well as a filter: type a path, press Enter, and the note that answers to it opens while the one that does not is written along that path and opened - `ideas/2026/winter` grows `ideas/2026` and puts *winter* in it. The folder config can also admit plain text files (`*.txt`, `mindmaps/`): they list, search and open read-only and are never written in, and the three actions that touch the file rather than its text - archive, rename, delete - work on them as on any note.
- **Markdown editor**: formatting toolbar, auto-indent and todo handling. Pressing Enter after an event continues it, its `@` marker included. Enter keeps the indentation of the line it was typed on, and a space typed on the carried marker of a todo turns that marker into a body's indentation - a description under a todo is two keystrokes, and the indentation is the real Markdown one the day renders dedented. A blank line inside a body stays inside it - the delete key is what ends one.
- **Edit in a terminal editor** (desktop): Settings can hand a day, a note or the pile open to a program of your own - vim, emacs, micro, `less`, anything that opens a file - on a real terminal drawn inside the app's window. The command is one line run by a shell, with `PLANETXT_FILE` (the file) and `PLANETXT_LINE` (the line to open on, `0` at the top) in its environment, so what you write is what you would type in a terminal of your own; `PLANETXT_BACKGROUND` and `PLANETXT_SWAPDIR` carry the colour of the app's page and a folder for a swap file, so the editor's droppings never land in the folder of the days. The app also tells a program what its terminal is instead of letting it find out by asking - an editor asks during startup, before any command line has run, and a terminal drawn inside an app answers too late for a question asked that early, which is how a day ends up with a colour error written into it. What the app suggests loads your editor's own configuration - colourscheme, mappings, plugins included - and the two things the app knows are offered as defaults your configuration overrides, not rules it obeys. The program writes the file when you tell it to and the app reads it back; the app's own editor is never open at the same time, because one file wants one writer. Until the switch is on, the same terminal is one icon away, in the app's editor's app bar. Every row of a day - an event, a todo, a log, a note - asks for the file on *its* line: a long press, or a right click, opens "Edit in the file" there, so the program starts on the line you were looking at rather than at the top of the file. The terminal's font family and size are settings. It is off by default, it is shown only where a folder is a folder and a terminal exists - not on a phone, not in a browser - and where the app's editor repairs a day's chapter headers, this one writes what it is given.
- **Right-to-left text**: a line in Persian, Arabic or Hebrew reads right to left, even mixed with English words. The editor follows the language most of the text is written in.
- **ICS import**: share an .ics file to PlaneTxt to merge its events into the right days, an all-day event coming in as an event of the whole day. Importing the same file twice adds nothing. Any other shared text can be added to today as a todo, an event or a log, or saved as a new note.
- **Home screen widget** (Android): today's events and todos, with light and dark styles and adjustable transparency. The todo being worked on leads the five it has room for, and the ones waiting on something are left off - five lines beside the icon answer "what now", and a todo that cannot be done today is no answer to it.
- **Languages**: English and French, following the device's language. More can be added, see [Translations](#translations).
- **Themes**: system, light or dark mode, with Gruvbox, Nord, Adwaita, Monokai, Everforest and Solarized color themes. On a desktop, where no toolkit is asked what the current theme is, Settings can name a **file that says light or dark**: the file to read, the regular expression its first line must match, and which theme a match brings. `echo dark > ~/.theme` with the pattern `(?i)^dark$` and a dark trigger is the whole setup, and the app follows within a second. A file that is not there is no opinion, so your own switch keeps answering, and the pattern is required - a rule that matches everything would set a theme out of nothing. While the file does decide, the light/dark switch is greyed out rather than quietly overruled, and what you had picked there is kept untouched, so clearing the field gives it back exactly as you left it.
- **Your storage, your rules**: keep the default app folder or pick any folder through the system picker. No storage permission is needed.
- **External edits are safe**: files changed by another tool are picked up, writes are atomic, and nothing is overwritten silently.
- **Sync conflicts**: when a file changed on two devices at once, PlaneTxt shows both versions line by line and keeps the one you pick, or both.

## Omarchy shell plugin

On Linux, the same folder can drive your desktop bar. [PlaneTxtQuickShell](https://github.com/brvier/PlaneTxtQuickShell) is an [Omarchy](https://omarchy.org) 4 shell plugin that replaces the date and time widget with a PlaneTxt-backed panel. The clock stays, with a badge counting today's undone todos. Clicking it opens a calendar with per-day indicators, the selected day's events, tasks and notes, quick add, refill, and a notes browser. Point it at the folder you sync from the phone and both stay in step.

## File structure

```
Org/
├── planetxt/
│   ├── conf.json            # what this folder is: its own settings
│   └── templates/
│       └── daily.md         # the template a fresh day is written from
├── dailies/
│   ├── 20260910.md          # name configurable in Settings
│   ├── 20260911.md
│   └── backlog.md           # what has no day yet, a line per thought
├── archives/
└── notes/
    ├── Work/
    │   └── project.md
    └── Personal/
        └── reading_list.md
```

The `dailies` folder can live elsewhere in the storage folder (Settings →
Custom Dailies Folder, e.g. `notes/Dailies`). Days kept inside `notes/` show
up as notes too: the notes list and the search pick them up.

The backlog file stands with the days by default and goes wherever Settings →
Backlog File puts it, the conf's `backlog.file` word - `notes/Inbox.md`, say -
which matters mainly to whatever pipes lines in from outside. One cost comes
with moving it: the app watches the *days'* folder, so a pile standing further
out is heard of when the app next looks - on a start, a resume, or a day being
touched - rather than within half a minute.

The settings that describe the files travel with the files, in that config
folder - `planetxt/`, or `.planetxt/` for a reader that finds it first: a
dot-named folder is hidden from Android's storage and from many sync tools,
so the app writes the plain name. `conf.json` says where the days live
(`dailies.folder`), how their files are named (`dailies.fileNameTemplate`),
which headers name the chapters (`dailies.headers.todos`, `.events`, `.logs`,
`.notes`), where the lines with no day wait (`backlog.file`) and whether
unmarked lines are notes only in the notes chapter
(`dailies.notesOnlyInNotesChapter`):

```json
{
  "version": 1,
  "dailies": {
    "folder": "notes/Dailies",
    "headers": {"todos": "^#\\s+Done"}
  },
  "backlog": {"file": "notes/Inbox.md"},
  "notes": {
    "includeReadOnly": ["mindmaps/", "*.txt", "!drafts/"],
    "spaceInNameSubstitution": {"reading": ["_"], "writing": "_"}
  }
}
```

Every key is optional - absent means the default - and the app writes its
Settings edits into the file, so they sync to every device, and the cli
reads the very same words. Keys a reader does not know are kept where they
sit, so an older device never erases what a newer one added. The template
of a fresh day stands aside as prose, at `templates/daily.md`, which is
read whether or not the JSON mentions a template; a `dailies.template` in
the JSON is read too, and the prose file wins. A folder without the config
folder is read as ever: the device's own stored settings stand until the
first Settings edit gives the folder its voice.

Plain text files can live beside the Markdown in `notes/`. The config's
`notes.includeReadOnly` names the ones the app should read, in the gitignore
style - `mindmaps/`, `*.txt`, and `!drafts/` to keep the drafts out. An
admitted file shows in the notes list, takes part in the search and opens in a
read-only viewer: the app never writes in it. Its menu is the same as any
note's, because the three other things a menu does are the folder's business
rather than the file's - rename it, archive it, delete it. A rename shows the
whole name as it stands on disk, extension included, since that is the name
whatever wrote the file looks it up by; it stays an extension of its own,
though, for `.md` would make it a note of the app's own, editor and all.
Renamed to a name no pattern asks for, the file stays on disk and leaves the
list, which the app says as it renames. Hidden files and folders (starting with
a `.`) never show.

A note's name and its file's stem are two words, and
`notes.spaceInNameSubstitution` says how they cross over. `reading` lists the
sequences that stand for a space in a file's stem - `["_", "-"]` is what the app
has always read, so `project-plan.md` is the note *project plan* - and `writing`
is the one sequence a space becomes when the app names a file. The halves answer
separately: `{"writing": " "}` asks that a note be written `winter plans.md`,
and `reading: []` with it means the folder is read exactly as written, so a sync
tool or a shell that keeps `Winter Plans.md` is named back unchanged. Absent
means the crossing the app has always done, which is why nothing changes in a
folder that never mentions it.

The words are asked about whatever the app is naming, and about nothing above it:
a note typed into the add dialog and the folder typed beside it are both being
named, so both are spelled by them, while a note renamed inside `My_Projects` is
one file moving and leaves that folder's name exactly as it stands. Rewriting a
folder would move every note on it, which is a larger act than the one asked for.

The name is never a note's identity - the file is - so the two directions need
not be inverses and two names may cross to one file; the app answers as it
always has, that a note named that already exists. Rename's field holds the
note's name rather than the stem on disk, so what a person edits is the word the
list shows them.

The field above the notes list is a prompt as well as a filter, one gesture for
finding a note and for making one. What is typed filters the list as it always
did, and the row that leads the list says in words what Enter would do. A note
that *is* what was typed - the name the folder shows or the stem on disk, either
read ignoring case and accents - opens on Enter and nothing is written. Anything
else names a note that is not there yet: Enter writes it where the words say,
`ideas/2026/winter` being the note *winter* in `ideas/2026`, the folders grown
along the path, and you are in the file. The row spells the whole path out before
the key is pressed, so which of the two Enter is armed with is on the screen
rather than behind it, and tapping the row is the same act as pressing it. A
`.md` typed at the end is the extension rather than letters of a name, so
`todo.md` asks for the note *todo*; a leaf that names nothing - only symbols, or
another program's extension - leaves a search and nothing else to do with it. A
read-only text file answers to its whole name, extension included, and is opened
rather than created: the app writes Markdown notes. A note the prompt wrote is
said once you have read it, `Created ideas/2026/winter.md`, with **Undo** beside
it: while the note is still empty it comes back out of the folder, which is the
mistaken Enter unmade, and a note with something written in it stays whatever the
snack bar offered.

A daily file looks like this:

```markdown
# 📅 Events
- @09:30 Team standup
- @15:00 Dentist appointment
- @ Birthday of Sam

# ✅ Todos
- [x] Review pull request #42
- [ ] Book train tickets for Lyon

# 📝 Logs
Morning run along the river, 6 km.

# 🗒️ Notes
Idea: one Markdown file per day, readable forever.
```

The section headers are matched by configurable patterns, so you can rename them. A chapter holds the chapters written under it: a `### Yesterday` under `# 📝 Logs` is still the logs, and a line written there is a log.

A chapter of the day itself stands at the first level, one `#`: that is where the patterns look for it, and where a program writes one. `## Todos` under another chapter is still read as the readers read it, but nothing grows a chapter it cannot be sure of - the template and the four patterns of a folder are checked against one another, chapter by chapter, and only a chapter that adds up is written into a day that lost one. `planetxt-cli config check` says what a folder's words add up to, and which line to move when they do not. A day whose chapter stands deeper is grown a first-level header beside it rather than rewritten where it stands: that deeper heading may be one you meant, and lifting a header moves everything written under it into another chapter of the day. Which header your day should keep is yours to say, so the merging is left to you.

A line can also say what it is: `- ! Bought the milk` is a log and `- & Idea: readable forever` a note, wherever they sit. A line that stays silent about it is a log in the Logs chapter and a note everywhere else. Settings can keep those silent lines to the Notes chapter alone - a fourth pattern names that chapter - and everywhere else they are prose, which the day shows nowhere but the editor. A todo, a log or a note holds whatever you indent under it, as an event does, and shows it under its line.

A todo can say three further things about itself, written as a group of signs after its checkbox: `- [ ] ! Call the plumber` matters more than the rest of the day, `- [ ] ? Book the dentist` waits on something that has not arrived, and `- [ ] _ Fix the gate` is the one being worked on. They stand between the space the checkbox needs and the words - `<space><signes><space>`, one group with no spaces in it, so `!_` is one todo that matters and is being worked on - and never inside the box, because `[ ]` followed by a space is what GitHub, pandoc and `grep -c '^- \[ \]'` all need before they see a task at all: a sign written in front of that space does not lose its decoration in those readers, it loses the todo. Read the other way round, a marked line says its state to PlaneTxt and its todo to everybody else. The signs are read in any order and any number of times, and written in one: `!` first, then the state. A line that claims both states - which the app never writes - is read as waiting, since a todo that waits cannot also be the one in hand. Words that merely begin with a sign are words: `- [ ] !important thing` is a todo about an exclamation, and `- [ ] !_` a todo whose whole text is signs. Nothing is drawn: the day shows importance by a red box, a todo in hand by bold, and a waiting one by dimmed text, and puts the one in hand at the top of the section, the ordinary ones next, then the ones that wait, then everything the day is done with. A todo keeps its signs when it is ticked and says none of them while it is done, so unticking a line brings the row back exactly as it was; and the order is the screen's alone, never written back, so your day keeps the order you wrote it in.

A line you are done with but do not want to delete is put aside behind a `>`: `> - [ ] Book train tickets` is no todo of the day anymore - no row in the list, no count, no dot on the calendar, no carry-over tomorrow. Write the `>` behind the indentation, so the line keeps the place its nesting gave it. Since `>` is Markdown's own way to set a passage apart, the line stays in the file, readable in the editor and findable by the search, and shows as a quotation in every other reader. Two marks, `>> - [ ] Book train tickets`, put the line's whole block aside, the items indented under it included; one mark hides the line alone and leaves the items under it to the day. A `>` in front of prose quotes it, as Markdown always has, and the day shows the quotation - so quoting a checklist someone sent you drops the `- [ ]` lines behind the mark, which is the one thing to know about it. Headers are not commentable either way: `> ## Logs` opens no chapter. A todo you postpone to another day leaves one of these behind where it stood, and it is the one mark the app writes to be *seen*: `>> moved to 18.12.2026 - [ ] Call the plumber` is prose rather than an item, so the day shows it as a quotation, which is the point - it is the answer to where the todo went, written where its absence is noticed. The day and the month are written `dd.MM.yyyy` whatever language you read the app in, since the line lives in your file and not in the app.

## Install

- **Android**: [Google Play](https://play.google.com/store/apps/details?id=fr.rvier.planetxt), [F-Droid](https://f-droid.org/packages/fr.rvier.planetxt/), or the APKs attached to each [GitHub release](https://github.com/brvier/PlaneTxt/releases).
- **Linux**: build from source, see below. Desktop entries are provided in `planetxt.desktop` and `planetxt-portable.desktop`. Omarchy users can also install the [PlaneTxtQuickShell](https://github.com/brvier/PlaneTxtQuickShell) bar plugin.

The desktop entry has a menu of the four verbs the phone's icon long-presses to, and
the app takes the same four as flags: `--add-log-ui`, `--add-todo-ui` and
`--add-backlog-ui` open today's quick add on the logs, today's quick add on the todos
and the pile's capture, and `--note-ui` opens the notes with the cursor in the field
that searches and makes. They end in `-ui` because not one of them writes anything:
they put the cursor somewhere and leave the words to you, which is the whole
difference from `planetxt-cli` - a person at a terminal who can already write a line
from it does not want a second and dumber way of writing one. One PlaneTxt writes your
days, never two: with a window already open the asking is handed to that window rather
than starting a second process with its own cache of the same files, and the window
comes to the desktop you are standing on rather than staying on the one it was last on.
None of them close the window once you have written: the window an ask arrives in is the
one you were already using, so what is left in front of you is your own work - the day you
had open, the note you were reading. A window that opened only to ask and closed when the
ask was spent is a window the app cannot make yet: Flutter's multiple windows are still
behind an experimental flag. `planetxt --help` says most of this again.

Flags need a process to be typed at, so a keyboard shortcut or a bar plugin asks the
running app directly instead, over one method on the session bus, under the app's own name:

```sh
dbus-send --type=method_call --dest=fr.rvier.planetxt \
  /org/planetxt/PlanetTxt org.planetxt.PlanetTxt.Ask string:addLog
```

Android and Linux are the supported platforms. Other Flutter targets are not maintained: the web build cannot run (the app needs a real file system), and iOS, macOS and Windows are untested.

## Build from source

Requires the Flutter SDK (3.44 or newer) and, for Android, a JDK 17 or 21.

```
flutter pub get
flutter run                         # debug build on the connected device
flutter build apk --split-per-abi   # Android release APKs
flutter build linux                 # Linux desktop
flutter test                        # unit tests
```

Release builds are signed with the key described in `android/key.properties`, and fall back to the debug key when that file is absent.

The day itself - parsing a daily file, editing its items, naming the days' files - lives in `packages/planetxt_core`, a pure Dart package without any UI or file access that the app builds on. The rules of a day thus live in one place, shared by every front that reads and writes one.

## Command line

`packages/planetxt_cli` puts those same rules in the shell, reading and writing the days exactly as the app sees them:

```
dart pub global activate --source path packages/planetxt_cli
planetxt-cli version                   # the version of PlaneTxt it speaks
planetxt-cli agenda                    # today, as the day view shows it
planetxt-cli agenda --date -1 --todos  # yesterday's tasks only
echo Buy milk | planetxt-cli append --todos    # a todo, from anywhere
printf 'a note\nb note\n' | planetxt-cli replace --notes   # these, and only
echo 'Call Alice' | planetxt-cli backlog append    # a line with no day
planetxt-cli backlog list --count        # how many wait, for a shell prompt
planetxt-cli config check              # whether the folder's words add up
```

`append` takes one part flag and one line per item on stdin; indented lines describe the item above them. `replace` makes the part hold exactly what stdin hands in - `--clear` empties it without reading - and `--force` writes a missing day from the app's own template first. A day missing the chapter the lines ask for grows it first, so what arrives lands under its own heading; only a chapter the folder's template and pattern agree on is grown that way.

The pile the app's Backlog tab shows is a plain Markdown file, and these two commands are its other door: `backlog append` puts the lines of stdin at the end of it, writing the file and its folders when the folder never had one, and interprets nothing on the way - a `- [ ]` or a `- &` in what arrives is another program's saying, and the pile's rule reads it the same either way. `backlog list` says what waits: `--ideas` or `--todos` for one kind, `--show-done-todos` for the ticked ones too, and `--count` for the number alone. `--ideas --count` is the number the tab's red dot carries, counted by the same core the app counts with. The app reads the file again when its watch of the days' folder reports something moving, and otherwise on a half-minute poll; a pile Settings moved out of that folder is heard of on a start, a resume or the next time a day is touched, which is the one thing the setting costs. A prompt finds out whenever it draws itself, and neither is told sooner than that.

The codes it ends on say what happened: 0 the day is written, 1 the day has no file (`--force` writes one), 2 the folder could not be read or the words were worded wrong, and 3 that the folder's own words contradict one another - the chapter named was left with nowhere it belongs, so nothing was written; `config check` says which chapter and why. Reads keep quiet about it and print what they find.

`planetxt-cli config check` asks the folder what its words add up to: the day its template and its four patterns make, chapter by chapter, each with the template line its pattern answered with - `0 of the four can be trusted` when the chapters of the template stand a level too deep, for instance, and a name for each line to lift to the top. It writes nothing.

The one thing the machine has to say is which root folder it works on, and
that has the three channels a shell expects - the first to speak wins: the
`--root` flag, the `PLANETXT_ROOT` environment for a cron line no desktop
app ever ran on, and the root the desktop app was told to keep its days in
(on Linux that is `~/.local/share/fr.rvier.planetxt/shared_preferences.json`,
on macOS and Windows the app's own settings there; `--no-app-prefs` leaves
that unread). Everything else - where in the root the days live, how they
are named, which chapters they hold, what a fresh day is written from - the
storage folder says for itself, in the `planetxt/conf.json` and
`planetxt/templates/daily.md` above, which outvote any one machine's memory.
A machine where none of the three speaks, or a folder that says nothing,
stands on the defaults: `dailies/`, `YYYYMMDD`, the built-in day. A folder
whose config the cli cannot read stops it, naming the file.

`--date` takes `YYYY-MM-DD` or a number of days from today, and `--force`
works on a day that has no file yet - from the folder's own template, or
the built-in day beneath everything.

## Roadmap

Done:

- [x] Month calendar with the selected day's content below it
- [x] Editable dailies with todo check and uncheck
- [x] Refill of undone todos
- [x] Notes view with folders, search and rename
- [x] Quick-add modal for events and todos
- [x] Preferences: theme mode, color themes, storage folder, daily template, header patterns
- [x] Event notifications
- [x] Android home screen widget
- [x] ICS import through the Android share sheet
- [x] Shared text added to today as a todo, an event or a log, or saved as a note
- [x] Notes grouped in folders that fold and unfold
- [x] Weekly review screen
- [x] Search across days and notes
- [x] Share a note, archive a note to `archives/`
- [x] Custom storage folder through the system picker, no storage permission
- [x] Linux desktop build
- [x] Unit tests and CI
- [x] Google Play and F-Droid listings
- [x] Translatable interface, in English and French

Next:

- [ ] IzzyOnDroid listing
- [ ] Desktop layout for wide screens

## Translations

The interface follows the device's language when PlaneTxt has it, and falls back to English. Its texts live in `lib/l10n/`, one [ARB](https://github.com/google/app-resource-bundle) file per language: `app_en.arb` is the reference, with a description of each text, and `app_fr.arb` the French translation. The Android home screen widget has a few more in `android/app/src/main/res/values*/strings.xml`.

To add a language, copy `app_en.arb` to `app_<code>.arb` (for example `app_es.arb`), set `"@@locale"` to the code, translate the values and leave out the `@` entries. Keep the `{placeholders}` as they are, and the plural forms `{count, plural, =1{...} other{...}}`. Texts not translated yet show in English. `flutter pub get` regenerates the Dart code from these files.

## Contributing

Issues and pull requests are welcome on [GitHub](https://github.com/brvier/PlaneTxt). The `AGENTS.md` file describes the project layout and the commands used for analysis and tests. Screenshots for the store listings are regenerated with `tool/screenshots/take_screenshots.sh`.

## License

MIT, see [LICENSE](LICENSE).
