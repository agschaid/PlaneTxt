# Reminders

Things thought of and deliberately left for later, written down so they are
not lost. Each says what was asked for, in enough detail to start from.

## A neoVim / vim plugin

Asked for on 2026-12-17.

PlaneTxt's days and notes are Markdown files in a folder with a documented
shape (`planetxt_core`: `DayShape`, `MovedTodo`, `TextInclude`, the `- @09:30`
event line, `>` put-aside marks), so an editor that edits files directly has
everything it needs. A plugin would want:

  * open today's file by the folder's own name template (`conf.json`'s
    `dailies.folder` and name template), creating it from the template;
  * read the four chapter patterns rather than assume `# Todos` and friends;
  * toggle a checkbox under the cursor, and put a line aside behind `>`;
  * jump between the day's chapters, and to a note by name;
  * the same `- [ ]`, `- @HH:MM` and `- !`/`- &` line shapes the app writes,
    which is the point: what the plugin writes the app has to read.

The cli (`packages/planetxt_cli`) is the nearest existing reader of the folder
and the natural thing for the plugin to shell out to, rather than a second
implementation of the format.

## A backlog: what has no day yet, and the lines that wait

Asked for on 2026-12-17, with the two things that decide it settled the same
day: the rule for what waits, and a tab of its own to say so.

One Markdown file for what has no planned day: todos not meant for any day yet,
quick notes, and whatever another program pipes in.

  * a chapter header is structure, and a todo — with the lines that belong to
    it — is dealt with;
  * so is a todo put aside behind `>`, listed apart rather than counted: a
    decision about a line is not a line nobody has looked at;
  * *literally* everything else in the file is unprocessed content;
  * unprocessed content puts a red dot on the backlog's own tab, the fourth
    icon of the bottom bar — not a banner, and nothing in the calendar;
  * it is searched with everything else, always. Search means the notes list and
    the dailies list, so this is something to arrange rather than inherit — see
    below.

The rule is subtractive on purpose. A tool that knows nothing of the syntax
pipes a line in; that line is no header and no todo, so it waits. A shape the
app has never seen is red rather than quietly ignored, which is the whole point
of the file: it is an inbox, and an inbox that loses what it does not recognise
is worse than none.

**The file**: a Markdown file anywhere in the folder, named in `conf.json` as a
path from the root — `dailies.folder` is the precedent for a path there, and
`normalizeDailiesSubPath` the one that already refuses an absolute path or a
`..` that leaves the folder. Default `<the dailies folder>/backlog.md`. That
default is worth more than it looks:

  * the dailies scan cannot mistake it for a day: `DailyFileNaming.dateOf`
    answers null for a name that is no date, so the file sits in that folder
    unnoticed by the side that reads the days;
  * `FileMonitorService` watches and polls exactly that folder, already lists
    the backlog file, and drops it at `if (date == null) continue;` in
    `_checkForFileChanges`. That line is where the dot's refresh hooks in, on a
    beat built for noticing an external write: native events, else a 30 s poll.
  * A path outside the dailies folder costs that: nothing else watches it, so
    the dot would learn of a piped line only when the app next reads a folder
    for some other reason. Say so where the field is documented, rather than
    letting someone discover it.
  * Search is a promise of its own, not a side effect of where the file lives:
    `searchAll` (in `lib/utils/search.dart`) takes two lists — `dailies` and
    `notes` — and `search_screen.dart` hands it what the two providers hold, so
    a file in neither is in neither. Sitting it under `notes/` would be searched
    and listed for free, but `FileMonitorService` watches the dailies folder and
    nothing else, so the dot would go stale for the sake of a search hit. Better
    both ways: keep the default where the monitor is, and hand the backlog to
    `searchAll` explicitly — a third list, or as a `NoteFile` in the second — so
    "searchable" survives someone setting a path the app cannot guess. Built as
    a third kind of hit, not a `NoteFile` slipped into the second list: the pile
    is one file rather than a shelf of them, so a hit in it is a *line* of it,
    which a `NoteFile` cannot carry and which the editor is now opened on.
  * And from the Notes tab the file is a note like any other, which is the risk
    taken knowingly: someone renames, archives or deletes the very file a tab is
    about. Archive is the sharp one — the tab's file is gone, and the tab has to
    say where it went or start an empty one without looking like it forgot. Two
    repositories cache one path, too; each checks the mtime before writing, so
    the second writer is refused rather than silently winning.

**The dot**: state, not news. The conflicts banner is news — dismissed and it
stops; a count dismissed is a lie about the pile. So the dot falls as the lines
do and needs no dismissing. It cannot wait for the tab to be opened, either:
`main_screen.dart` keeps every tab alive in an `IndexedStack`, so a dot that
only updates when it is looked at is a dot that has been lying for a minute.
The read behind it is one small file on the monitor's beat — cheap enough to run
always, and the only new read in the app this idea asks for. The dot goes on the
fourth destination's icon. Four items is where the *widget* gives out, not the
idea:
`BottomNavigationBar` is the Material 2 one, and it chooses
`BottomNavigationBarType.shifting` past three items, hiding the labels of the
tabs nobody is on — say `type: fixed` or the bar changes its look on the day the
backlog appears. Material 3 does not have that problem, and this app is already
Material 3 (`useMaterial3: true` in every theme) with only that one widget left
behind. `NavigationBar` asserts nothing about how many destinations it holds and
shows every label by default, its `NavigationDestination.icon` takes any widget,
and `Badge` with no label *is* a dot — a filled circle of `smallSize`, six
pixels by default. No theme work either: no theme sets a bottom-bar theme of
either kind, so colours come from the `colorScheme` they already define. The
trade is that the M3 bar looks different — a pill behind the icon, taller, its
own animation — which is a decision to make with a screenshot in front of one,
not a bug to work around.

**Four tabs, or three with Settings out of the way?** Settings is the least
tab-like of the three today, so the wish to move it is a reasonable one — but
the two ways of doing it both cost more than the M3 swap.

  * A burger at the top buys the slot with the one thing the app has carefully
    kept. `main_screen.dart` gives the `Scaffold` an `AppBar` behind a
    `PreferredSize` of zero height: no top bar at all, every tab drawing its own
    header. A real app bar takes about fifty-six pixels off every screen for
    good, to move one bottom item. And `PreferencesScreen` is five sections and
    some five hundred lines — storage, reminders, header patterns, content,
    debug, plus the theme selector — so a drawer holding it is worse to use than
    the tab it replaced, not better. If Settings is ever moved, an overflow
    entry in the tab that is showing costs nothing new; a drawer is a worse
    place to be sent from.
  * A backlog entry in the calendar's header, centred between the day and its
    actions, is a slot that is already full: that row is the day's name (the one
    item allowed to shrink), *Today* when the day is not today, search, quick
    add, edit and a menu of its own. The date is what would give. Worse, the row
    is drawn per day, inside `_buildDailyContent`, so no day open means no row —
    and the backlog is not a day's business. The tab keeps the count where it
    belongs: outside whichever day is open.

**What the rule settles, once written as code:**

  * "A todo with its body" already means something in `planetxt_core`: the
    lines indented under it, which is what `CarryOver.move` and
    `removeUndoneTodos` take with a todo and what `hideTodo` puts out of sight
    along with it. Reuse that, so a body is one thing in the app, one thing in
    the cli, and one thing in the file.
  * So a paragraph at the left margin waits, and the same words indented under
    a todo travel with it. That is what keeps the file usable as a note file:
    under a todo, prose is its description; on its own, it is a thing to deal
    with. Say "under a todo" and mean it: the line above at a shallower
    indentation is the todo, or the line waits. Otherwise a tool that happens
    to pipe indented text hides its own lines in a body that is not there.
  * `- &` notes, `- !` logs and `- @HH:MM` events are no todo, so in this file
    they wait. Worth writing out, because it is a consequence rather than an
    intuition: a line another program marked is unmarked here until it is sent
    somewhere. A checked `- [x]` *is* a todo, so it does not nag — ticked means
    dealt with.
  * A line of nothing but spaces is spacing, not content: the rule counts lines
    with something on them, or every piped block reddens the dot twice over.

Written as code first, the same day: `Backlog.waiting(content)` and
`Backlog.waitingCount(content)` in `packages/planetxt_core/lib/src/backlog.dart`
— the rule, and the count the dot reads, with no UI and no file access in sight
of them. Three things the code settled that the note left open:

  * a body reached through a blank line is still that todo's: the reader lets a
    description run over paragraphs, so indented text under a todo waits
    nowhere, with a blank above it or without one;
  * an indented line under a `- &` note or a `- @09:30` event waits beside the
    line that holds it, because a body belongs to a todo and to nothing else;
  * a todo the day was told to hide, `>>` in front of it, is dealt with rather
    than waiting, and is listed under a "put aside" heading so it is never
    lost. Hiding is a decision about a line, and it cannot be the way out of
    the pile while the pile still says it is in. Only a `>` in front of an item
    hides one, as in a day: in front of prose it is a quote the day shows, so
    `>> a thought` waits, and `>> # Chapter` waits and opens no chapter.

One hole, taken with open eyes:

  * Any header is structure, including one a tool piped in, so `# Status` says
    nothing red. The alternative is worse: structure only for the four chapter
    patterns the folder knows would make a backlog organised under headings of
    its own nag forever.

**The rest of it:**

  * Getting lines *out* is where the syntax gets written, because a piped line
    carries no marker. "Take care of it" is therefore a choice made as the line
    leaves: a todo on a day, an event at a time, a note in a day's notes, or
    dropped. `MovedTodo` carries a marked line and its body between files
    already, with the `>> moved to 18.12.2026 - [ ] Call the plumber` trace;
    the unmarked half is the new work, and it is the app writing a marker
    rather than moving one.
  * The tab is the prompt, so the prompt needs no second home: opening it shows
    what waits at the top, with its ways out. The calendar's "3 todos left
    undone" card (`calendarUndoneOn`) is worth a look only as a *layout*, and
    nothing of the backlog belongs in the calendar itself.
  * The app's own quick add modal still has no "no day" destination: the tab
    has its own `+`, which is the door for a thought typed while already in the
    pile, but a quick note opened from the day wants to be sent there too.
  * A shell should be able to add a line and count the pile without the app,
    since a plaintext shape only one app can read is the one thing this format
    exists to avoid.
  * A word that describes a file belongs to the folder rather than to the phone,
    and `backlog.file` more than most: the pile is one file that several programs
    write to, not one file per device that happens to be looking at it. So the
    setting is kept *only* in `conf.json`, with no `SharedPreferences` twin the
    way the days' folder has one. That is the cheaper design and the honest one —
    a folder that could not be written has not been told at all, rather than
    holding the pile in one place for an hour and moving it on the next start.

**Built**, in five slices, each green on its own:

  * the rule and the count — `Backlog.waiting`, `aside` and `todos`, and the
    `waitingCount` the dot reads — in `planetxt_core`;
  * the path: `StoragePath.normalize` in core, one rule for every folder-config
    path, `backlog.file` in the conf and `StorageService.backlogRelPath`;
  * the file: `BacklogRepository` with the conflict check `BaseRepository` used
    to keep private (`DiskKnowledge`, now shared rather than paraphrased), and
    `FileMonitorService.checkBacklogFile` on its beat, with an awaited callback
    so two beats cannot start one refresh;
  * the marks: `Backlog.markTodo`, `putAside` and `letWait`, `BacklogProvider`
    answering an edit with written / refused / unchanged — refused being the
    case where the line moved under the index the screen was holding, so nothing
    is written and the file is read again — and a lost conflict copy kept beside
    the pile rather than in `notes/`;
  * the tab: `lib/screens/backlog_view.dart`, its three lists, its row menus,
    its `+` and its door to the editor (`lib/widgets/backlog_editor.dart`, the
    one `MarkdownEditor` route), the fourth `NavigationBar` destination with
    `Badge(isLabelVisible: …, label: null)`, and the four points the file is read
    from: startup, resume, the storage folder being switched, and the monitor.

**Built since**, in four more slices: the cli's `backlog append` / `backlog list`
with `--count` (documented under README's *Command line*), which took the rule
out of the app's hands and showed that a pile written by another program must
always end in a line break — `>>` writes after the last byte, so an unterminated
last line swallows the next one; Settings' field for `backlog.file`, in the
storage section beside the days' folder; `BacklogLine.body` in core, so a reading
says what stands under a todo at the moment it says what the todo is; and the
todo bodies in the tab, one line shown and the rest opened on its own tap.

The field marks rather than refuses a file the monitor does not pass, and says so
while it is being typed. `FileMonitorService` watches the *days' folder* — with a
native watch there, and a slow 30 s poll only where watching is unavailable — and
asks for the pile by name on the beat that watch drives. So a file lying directly
in the days' folder is heard of when it moves, and one anywhere else only when a
beat runs for some other reason: a start, a resume, the storage folder changing,
or a day in that folder being touched. A count that seems to lag the file it
counts is reported as a bug within a day, and the setting that moved the pile out
of earshot is usually the answer, which is why the warning is said before the save
and left as a `visibility_off` mark on the tile afterwards.

Five things about the folded bodies are decisions rather than accidents, and
worth knowing before changing them: **only a todo has one**, because the line
under an idea is an idea and counted — a fold that gathered an idea's indented
lines would be a rule that stops counting them; a body is **rendered, and handed
to the renderer dedented**, which is the corrected version of an earlier note
here that said *verbatim, indentation included* — four spaces are an indented
code block to Markdown, so the file's own lines handed over as they stand come
back as a block of monospace, and what survives the dedent is the relative
indentation, which is the part that was ever saying one line sits inside another.
`BacklogLine.body` is still what a write checks and a fold is keyed on; only the
text a reader is handed is dedented, and `bodyText` is that. So the row renders,
the editor holds the file, and *find it in the file* is the bridge: two views, two
truths, and a screen that renders is not a screen that lies; a row is **open or
shut by its words and its body**, never by its index, for the same reason a jump
to a line looks for its words — a line piped in at the top moves every row down;
and **the whole body is one tap target**, the row keeping the menu it always had,
so the open question below about a row tap being the jump stays open rather than
being settled by a fold. A link inside a body is the one part that answers to
itself, which costs nothing: its recognizer sits deeper and takes the gesture.

One widget, `lib/widgets/body_markdown.dart`, does the body of a pile todo and
the description of a day's task or event, so the day got the fold too — at its
own threshold. The pile folds a body of two lines because it is forty rows to run
the eye down; a day waits for four, because a day is six lines a person came to
read and the tail of a short description is the part worth reading. A day's fold
answers to itself in the row (`FoldableBody`), and shuts when the description
under it is no longer the one it was asked about, since a day's rows are matched
with their widgets by where they stand.

### The revision: two kinds of line, and no third

The pile holds exactly two things, and the tab says which one a line is:

  * an **idea** — written down, not yet turned into anything anyone could do.
    This is the half the dot counts, the half that nags;
  * a **todo** — actionable, and actionable is enough: it has no day because its
    owner has not chosen one, which is a decision about the calendar and not
    about the work. The dot is silent about these, and stays silent however many
    pile up: unscheduled todos must not nag.

Everything in this file is already put aside, so no mark may hide a line here:
`>>` is ordinary text, `BacklogReading.aside` dies, and the two actions that
wrote it (`putAside`, `letWait`) go with it — hiding stays a day's business,
where there is something to be hidden *from*. A line that cannot be seen and
cannot be counted is the one failure this tab cannot have.

What each line's menu does, which is the whole of the tab:

  * an idea: promote it to a todo (the plain `- [ ]`, at its own indentation, a
    bullet it carries kept; a line another tool marked `- &`, `- !` or `- @`
    keeps its mark and stays an idea — two marks on one line mean nothing);
    delete it; go to it in the editor;
  * a todo: schedule it, which is the day's own postpone picker — from today,
    where the day's postpone starts from tomorrow — moving the todo and what is
    written under it into that day's todos chapter, writing the day from the
    template when it does not exist yet, and leaving **nothing** behind: no
    `>> moved to …` trace, because a trace here is an unprocessed-looking line
    that nags forever; delete it; go to it in the editor.

Delete asks no question. Triage happens forty times in a sitting, and a question
answered forty times is a wall: the line goes, and the snackbar holds Undo. The
day is written first and the pile second, so a refusal on either side leaves the
todo somewhere it can be found rather than nowhere; a pile that moved under the
second write leaves the todo in both files, and says so in as many words.

**Built from it**, in two slices. The hiding is gone from core and tab alike, so
a `>> - [ ]` line is an idea, counted and shown; `Backlog.read` answers `ideas`
and `todos` and the `ideaCount` the dot reads. The tab is two lists. An idea's
menu makes it a todo or takes it out, an idea another tool marked is greyed with
the reason under it, and a delete asks no question and offers Undo
(`BacklogProvider.restore`), which writes the line back where it stood - and a
todo's block is its body too (`Backlog.blockOf`), because a todo deleted without
what is written under it hands that back as ideas that nag for a todo nobody has
left. A todo's menu gives it a day: the day's picker from today, the day's own
write (`DailyFileProvider.addTodo`, with `takeTodoOut` as its Undo), the todo's
text and description read by `Backlog.todoFor`, the day first and the pile
second, and no trace left behind - which is what the paragraph above asked for.

The third promise, *go to it in the editor*, is kept by `revealLine`:
`MarkdownEditor` is given a line number, and after the first frame asks its own
`EditableText` to bring that position on screen - the platform's arithmetic about
wrapped lines and a right-to-left file, rather than a guess at where a line of a
monospace file should stand - and puts the caret at its start. The focus is left
alone: a person sent to a line wants to read it or change it, and a keyboard
nobody asked for covers half of what they were sent to look at. The line is
looked for by its words in the file as the refresh found it, not by the index the
row was built with, since a line piped in above moves every line below it down;
a line the file no longer holds - one another program took away - opens the file
at its top rather than at a guess.

The search answers for the pile too, as a third kind of hit: `searchAll` is given
the file's content beside the days and the notes and answers a `SearchHit.backlog`
carrying the line its first match stands on. It is searched as the file it is
rather than as the tab's two lists - a word may sit in a header, or in a line
another program marked, and neither is less of an answer for not being an idea -
and its hit is named for what it is and stands after the days, before the notes.
A hit opens `openBacklogFile` on that line, the same door the tab's rows and the
tab's header use: selecting the tab was the note's guess at a destination and the
lesser one, since a search knows the line and a tab would leave the person to
look for it. `searchHint` grew to say the pile is searched, because a hint that
names two of three things is a promise about the wrong scope.

**Later, when the core stands:**

  * **chapters**: the headers of the file, taken seriously. Asked for on
    2026-12-18 as the way the pile is going to be organised - `# Wedding`,
    `# Garden`, whatever the file's owner writes - rather than as one flat list
    of everything with no day. Wanted: to fold a chapter, to move a task to a
    chapter, and to make a new one. The two header wishes further down belong to
    this and are the same feature seen from the row;
  * promote *and* schedule in one action, for the idea whose day is obvious the
    moment it is read. Held back on purpose: reading the line is the point of
    promoting it, and a shortcut that skips the reading turns raw ideas into
    dated todos unexamined;
  * a focus editor for one todo — that line alone on the screen, its text and
    nothing else, for the todo whose body needs real editing;
  * with the bodies the tab now shows, the chapters they stand in — the pile's
    own headers above them, as context on the row, since `# Wedding` two chapters
    up is the whole reason the line says what it says;
  * whether the pile's own headers order the two lists as dividers, so a backlog
    organised by hand reads organised rather than flattened;
  * and whether tapping a row anywhere is the jump to its line in the editor,
    with the actions behind the menu icon alone.

## A folded body is faded: already built, and where to tune it

Wanted on 2026-12-18, and landed the same morning in `lib/widgets/body_markdown.dart`:
a body with something hidden under it is `onSurfaceVariant`, and the first line
changes colour with the rest of it rather than staying bold-while-the-tail-fades;
once opened the whole of it is `onSurface`. The chevron is `onSurface` too, because
a mark in a faded colour is a mark that says it is not there. Both thresholds and
both colours are arguments in that one file (`foldFrom`, the two roles), so the
difference between a day and the pile is a number rather than a second design.

If *faded* still reads wrong on a real palette, look at `themes/` before touching
this: `onSurfaceVariant` is the right role for a secondary line, and a palette that
puts it too close to the surface is a palette problem, not a body problem.

## A right click on desktop is the long press

The menu on a todo row is `onLongPress` (`daily_content_view.dart:317`), and
nothing in `lib/` listens to `onSecondaryTap` or `onSecondaryTapDown` at all: a
mouse has no long press, so on desktop the menu behind the long press is behind
nothing. Same callback, `onSecondaryTap`, on the widget that already has the long
press - a `GestureDetector` or an `InkWell` takes it directly. Two things to
notice while in there: a right click should not ink the row the way a left click
does, and `preferences_screen.dart:260` hides the debug tools behind a long press
too, so decide whether that becomes a right click as well or stays unreachable on
a desktop by accident.

## Two buttons in the backlog's header that do not say what they do

  * `Icons.edit_note` for "Edit the file", where the day and the note list use
    plain `Icons.edit` for the same act of opening an editor
    (`calendar_view.dart:218` and `:355`, `note_list_item.dart:116`). One glyph
    for one act; pick `Icons.edit` unless the note-shaped pencil is saying
    something about *which* file opens.
  * **what "Retry" does**: `provider.refresh`, which reads the pile's file again.
    On the screen for a file that could not be read it is the only way out and
    reads correctly. In the header it sits there when nothing has gone wrong,
    with the word "Retry" on it, which invites the question - and it is not a
    retry, it is a re-read: the answer to "a shell wrote to the file and the
    monitor has not noticed yet", which is a real thing that happens all day to a
    pile kept outside the days' folder. Give it a word of its own (*read the file
    again*) in a key of its own rather than borrowing `commonRetry`, whose
    meaning is "the thing that failed, once more".

## A button to rebuild the notes' cache

`NoteFileProvider.loadNoteFiles` already takes `forceReload: true`, and the app
already asks for it in exactly one place - a storage folder being switched, in
`storage_section.dart:605`, where the caches hold the folder that was just left
behind. Nothing on screen asks for it at any other time, so a cache that has
started to lie (a note renamed or deleted by another program, a `.md` file that
stopped showing when `notes.includeReadOnly` moved, a list that missed a folder a
sync tool filled while the app slept) is answered by restarting the app, which is
not said anywhere and is not a thing a person will guess.

A Settings button in `content_section.dart` - *rebuild the notes list* - calling
`loadNoteFiles(forceReload: true)` is the change: the provider already reports the
wait (`cacheProgressDone` / `cacheProgressTotal`, and the "building cache" banner
the first run shows), so the button has nothing new to build around. Say what it
is for in one line under it, since a person presses it only when something looks
missing: it reads every file again rather than trusting what was remembered.

## A shell script for a server that has no Dart

Asked for on 2026-12-18: the same two verbs the cli has - append, and replace -
in a script that runs on a server, with minimal dependencies, writing into the
sections of a day and into the pile.

The reason it is not the cli is the Dart SDK. A server that holds the folder -
synced by git or rsync, or the folder that a cron job writes - has `sh`, `awk` and
a `grep`, and no reason to install a Dart toolchain to add one line to a file.
`planetxt-cli append --todos` is the behaviour to reach; the script is what makes
it reachable where the cli cannot be installed.

The parts worth knowing before writing it, all of them things the core does today
and a script re-solves badly:

  * **the chapter patterns are regular expressions from `conf.json`**, not fixed
    headings, and they arrive in the app's dialect: `^#{1,2}\s+.*(Journal|Logs?)`.
    `\s` is a GNU extension, not POSIX ERE, so it is answered by GNU `grep -E` and
    not by busybox's - which decides what "minimal dependencies" actually names.
    Translate `\s` to `[[:space:]]` on the way to `grep`, or say which `grep` the
    script needs.
  * **`conf.json` is JSON**, and the script wants three or four values out of it:
    the days' folder, the name template, the four patterns, and `backlog.file`.
    Pick one and say it: scrape it with `sed` on the assumption of one key per
    line, or require `jq`, which is a dependency but an honest one. A home-grown
    JSON reader in shell is the third and the one to avoid.
  * **the day's file name and the trailing line break**, both learned the hard way
    with the pile: the days are `YYYYMMDD.md` in the days' folder, and a file that
    does not end in a newline swallows whatever a `>>` puts after its last byte.
    Every write ends the file properly, including the one that created it.
  * **write it in one move**: the app watches the days' folder and reads a file
    that moved, so a half-written file is a state someone can be shown. Write
    beside it and `mv` over the name, which is atomic in one directory; this is
    the same reason the app writes the day and re-reads it rather than keeping two
    answers.
  * **append and replace are not two halves of one thing.** Append adds lines to
    what is there; replace makes the chapter hold exactly what came in and nothing
    else, which is a deletion and wants the same care - `--clear` for the empty
    case, and a chapter that is not in the file at all is grown rather than
    failed, as the cli grows it.
  * **where the root comes from** on a machine with no desktop app: the
    `PLANETXT_ROOT` environment, which the cli already reads, is the channel a
    cron line or a server has. Keep the same name and the same precedence.
  * **the marks are the format**: `- [ ]`, `- @HH:MM `, `- ! `, `- &`, and a body
    indented under its item. A script that invents a shape the parser does not
    read is a line that shows nowhere. Copy the cli's flags for the parts
    (`--todos`, `--events`, `--logs`, `--notes`) so the two are the same habit.

The test worth having is agreement: the same stdin through the script and through
`planetxt-cli`, on the same copy of a folder, byte for byte. Two readers of one
format that disagree is the failure this whole file has been about, and here there
would be no shared core left to settle it.

## Keyboard-driven handling on desktop

Asked for on 2026-12-19, not started.

Nothing in `lib/` listens for a key: no `Shortcuts`, no `Callbacks<…>`, no
`LogicalKeyboardKey`. Every affordance is a tap. The right click landed on
2026-12-19, so the pointer's half is there; the keys' half is not.

In the order things get in the way:

  * `autofocus: true` appears once in the app, on the search screen's field
    (`search_screen.dart:43`). Opening the notes, the day's quick-add or the
    pile's capture and reaching for the mouse to put a cursor anywhere is the
    most ordinary form of this.
  * Enter presses the dialog's filled button, Escape its cancel - the backlog's
    field does the first by hand (`onSubmitted`), nothing else does either.
  * a day's rows: opened by a double tap, toggled by a tap, asked about by a
    long press or a right click, none of it reachable by key.
  * traversal: every tab is mounted at once (`main_screen.dart:416`), so a Tab
    key walks a tree that is mostly hidden. Say which tab is in the chain.
  * then a palette or a mnemonic layer, whose verbs mostly exist already on the
    providers (`hideTodo`, `postponeTodo`, `insertQuickAdd`); what it must add is
    *which* row, which is what a pointer is holding when it taps.

## Quick-add for the backlog

Asked for on 2026-12-19, not started.

The pile has a capture button (`backlog_view.dart:142`): one field, the text
appended to the end of the file as it stands (`BacklogProvider.append`,
`backlog_provider.dart:185`), the dialogue closed with the answer. The second
line means the button again.

Borrow what the day's quick-add (`quick_add_modal.dart`) is: it stays open, so a
person with three things to note says three things; it stamps the hour where the
line needs one; it says what went in.

  * Enter adds, and something else breaks a line - which is a format question,
    not only a keystroke: five loose lines in the pile are five ideas, one line
    with an indented body is one, and `BacklogLine` reads the second.
  * marks (`- [ ]`, `- !`, `- &`) may be chosen beside the text, and then must be
    written as marks: `append` adds no prefix at all, so what is typed is what
    the parser reads back.
  * reachable without opening the pile's tab - which is the next entry.

## Start-ups that arrive somewhere specific

Asked for on 2026-12-19. The asking is still all to do; **the rail it rides on is
built**, by the tile entry below, and is here the thing to reuse rather than to
build again.

Launching lands on the calendar whatever was meant. The ask is to start *at* a
thing, as a verb rather than a screen:

  * the day's quick-add, open and focused;
  * the notes, cursor already in the search field;
  * the pile's quick-add, open and focused.

Half of it existed then, and the other half is now: a share already opens
`QuickAddModal` at start-up with the shared text in it
(`intent_handler_service.dart:168`), `MainScreen` can already move tabs
(`_navigateToDate`, over an `IndexedStack` that is mounted from the start), and
`StartUpProvider` (`start_up_provider.dart`) is the one named thing, held until
storage is open and spent once by `MainScreen._spend`. So a new verb is one value
of `StartUpRequest` and one case in `_spend`: the asking travels on a rail that has
a tile's tap on the other end of it and is tested.

  * hold the request until storage is open, and spend it once - *built*: whoever
    asks does not say what to do about it, and whoever can act spends it. An intent
    already waits for `_performIncrementalRefresh()` (`main_screen.dart:90`) for
    this reason; a start-up request polled or retried on resume is how a quick-add
    dialogue turns up a second time when the window is refocused, which is why
    `take()` clears what it returns and why Android spends the extra as it answers.
  * Android: launcher shortcuts with an `android:shortcutId`, read at start-up by
    `getStartUpRequest` - the channel call the tile added, which reads the same
    extra a shortcut's intent would carry, so the shortcut half is a manifest and an
    XML file, not new plumbing; the manifest already answers `SEND` and `VIEW`.
  * Desktop: arguments (`--quick-add`, `--search`, `--backlog-add`), read in
    `main.dart` before the first frame, which makes a `.desktop` entry or a
    window-manager keybinding an icon per verb. Decide what a second launch while
    a window is open does: a second process is a second writer of the same days,
    so it should ask the first window to do the verb. Not built: nothing on the
    Dart side has ever read an argument.
  * One named thing held on a provider - *built* as `enum StartUpRequest`, its one
    value so far `notesShortcuts`. The three verbs above are values to add to it,
    not mechanisms to build.

## An Android tile that sees several notes folders

Asked for on 2026-12-20, and the three questions that were open about it were
answered the same day. The tile is built and tried on a phone, where it works: it
appears in the shade, and a tap opens the app. What the tap opens is the second
slice, written since, and the thing the phone has not seen yet.

> An Android tile that lets me see multiple notes folders.
> Mainly I want to read the notes of a folder, read-only, and I want to select
> from some of those preconfigured folders, depending on the context I am in.

**Settled.** *Tile* is the Quick Settings tile - the shade's, beside the Wi-Fi
one (`android.service.quicksettings.TileService`), not a second home-screen
widget. The folders are **subfolders of the one notes folder**, not several
storage roots, so no second SAF grant is involved: the app holds the tree and has
always been able to read them. What a tap opens is a **reader scoped to a folder,
with no way to write from it** - not the notes tab with a folder folded open, and
not the notes list filtered: the tile means reading, so the screen it arrives at
should have no save path on it.

The asking had chosen one tile that *cycles* a configured list, and the person's
own answer, met while using it, undid that. What it wants instead is one screen
that lists the chosen
folders and lets the tap pick which, "as if the selected folders had been
symlinked into another folder and I am currently browsing this one" - so the tile
asks for a screen and the person chooses the context there, in the same gesture
they were already making. The choosing is **a tick box per folder that exists**,
not a path typed into a field.

One Android fact is why there is one tile either way: **a tile is declared in the
manifest, so an app cannot gain a tile because a person ticked a folder.** A tile
per folder means either hard-coded classes or one class repeated N times - and
either way the count is fixed at build time. One tile that opens the list dodges
that and costs one manifest entry, and it has a second payoff the cycling shape
did not have: **nothing has to cross from Dart to Kotlin at all.** A cycling tile
must know the list to name the next folder in its label, which means reading
Dart's list from a `TileService`; a tile that opens a screen carries one word, and
the screen - which is Dart, and has the folders already - does the rest. That is
how the `home_widget` bridge this entry spent a paragraph on became unnecessary.
The back gesture is the app it came from, so a tile is not a way into the app's
own tabs; that is why a scoped reader is a real screen rather than the notes tab,
which is a way in.

**What exists already.** minSdk is 24 (`FlutterExtension.kt` of the pinned
Flutter), which is where `TileService` appeared: no version guard, no backport.
`MainActivity` answers a `MethodChannel` (`fr.rvier.planetxt/intent`, `CHANNEL` at
`:18`) out of what the launch intent carried - `getSharedText` at `:34` - and
updates it in `onNewIntent` (`:94`), and `MainScreen._handleSharedIntents` is
called at `:92` and `:206` and defined at `:244`, and spends what it reads once
storage is open: that is the rail a tap's request travels on, and it was built and
tested for a share. The notes are read through
`NoteFileProvider`, whose `noteFiles` are already paths the list folds by folder
(`notes_view.dart`'s `_FolderEntry`), and the list already routes one kind of note
somewhere that cannot write: a plain note goes to `PlainNoteView`, which reads it
as it stands with no editor and no markdown (`notes_view.dart:489`), which is the
read-only shape the tile wants, already argued for once.

**Built already.** The **reader** is there: `FolderNotesView`
(`folder_notes_view.dart`) shows one folder's own notes with the folders under it
as rows that open the same screen one deeper, and opens a note through
`NoteReaderView` - rendered, selectable, no field and no save on it - while a plain
file still goes to `PlainNoteView`. Walking levels rather than listing the whole
subtree is the person's own correction: the first version flattened every
descendant into one list, which loses the thing a note three folders down was
filed for. One consequence is worth knowing: a folder appears because a note
stands in it, so an *empty* folder cannot appear - the app's list is of notes.
A row re-reads its file first, because a reading screen showing the list's stale
copy has nothing else to offer. Until the tile carried a folder it had no way in,
so the notes list's folder row answers a long press with it (`notes_view.dart`'s
`_readFolder`); that handle is a convenience and can come out once the tile is the
way in.

The **tile itself** is there - `NotesFolderTileService.kt`, one manifest entry
with `BIND_QUICK_SETTINGS_TILE` and `android:exported="true"`, an icon at
`drawable/ic_tile_notes.xml` and three strings. Its `onClick` already carries the
two shapes of `startActivityAndCollapse`: Android 14 took the `Intent` one from an
app that targets it, and a tile written against the older call stops opening the
app with nothing on screen to say so. What it puts on the launch intent is
`MainActivity.EXTRA_START_UP` holding the word `notesShortcuts`, which Dart spends
as `StartUpRequest.notesShortcuts` - spelled twice because a string is all that
crosses, the entry's own comment's warning. On the phone the row appears in the
shade's editor, drags onto the panel, and a tap collapses the shade and opens the
app - so both the shape and the one API that changes shape between Android
versions are known good.

**Built now, in this second slice.** The choosing, the list and the rail between
them:

  * `NotesShortcutsProvider` (`notes_shortcuts_provider.dart`) is the chosen list,
    one `SharedPreferences` string list under `AppConstants.notesShortcutsKey`,
    kept sorted because it is only ever shown sorted;
  * `NotesShortcutsView` (`notes_shortcuts_view.dart`) is the symlinked folder: the
    chosen folders as rows, and nothing else. A row opens `FolderNotesView` on
    that folder, so from the second tap on the screen *is* a folder being walked,
    and no level past the first one offers a save either;
  * `NotesShortcutsTile` in Settings' content section is the tick boxes, over the
    folders the notes name plus any folder once ticked, with a button that opens
    the list exactly as the tile does - the way to see what was chosen without
    pulling the shade down;
  * `StartUpProvider` (`start_up_provider.dart`) is the *one named thing held on a
    provider* the entry below asks for, spent by `MainScreen._spend` once storage
    is open. `MainActivity` answers `getStartUpRequest` by clearing what it
    answered, so a resume cannot open the same screen a second time;
  * `foldersCounted` (`folder_notes_view.dart`) is the one way a folder is counted
    and `NotesFolderRow` the one way one is drawn, which is what lets the tile's
    screen and a folder's own level agree about what a folder holds.

**Left, in the order that keeps each piece testable.**

  * **on a phone** - the whole rail above is written, analysed and tested here, and
    an APK is the person's own build: whether a tile tap really arrives at the
    list, and whether the same tap twice in a row opens it once, are things this
    machine cannot see;
  * **the tile's own face** - `onStartListening` names the tile and says *folders
    within reach*, and nothing more. A label that also said how many folders are
    ticked, or greyed itself out when none is, would have to read the list here -
    which is the `home_widget` bridge this design paid off, so it is a thing to
    take back only if the face turns out to need it. `onStartListening` is *not*
    called when Settings changes the list while the shade is closed; the app can
    ask the shade to refresh with `requestListeningService` (`TileService`
    itself) or live with a label that catches up on the next pull-down;
  * **the long press** - the notes list's folder row still answers a long press
    with the reader (`notes_view.dart`'s `_readFolder`). It was the only way in
    while the tile carried nothing; now it is a second one, and worth keeping or
    cutting as a phone says which is used.

**Open.** Whether a folder ticked and then renamed is worth chasing: it keeps its
row under the old name and opens nothing, which is honest but not helpful, and the
app could see the old path is gone and say so. Whether the list should hold a
folder *outside* the notes folder's own tree one day, which is the day a second
storage grant comes back into the argument. And whether the tile's screen should
open the app behind itself - it is pushed over whatever the start-up landed on, so
back leaves a calendar underneath, which is either a way to keep the app behind the
reading or a screen that was never asked for.

## Some support for todo.txt projects

Asked for on 2026-12-20, again in words that were not a spec, and left open on
purpose. What was written down, as written:

  * the want is *visual weight* for projects, and only the `+` half of todo.txt -
    colouring them is the example given;
  * the syntax thought of is a word of letters and digits begun by `+`, with
    whitespace either side of it - "more or less, there are some rough edges for
    sure";
  * they might be used to order todos, though the sentence about that was left
    unfinished, so how much weight that half of the idea carries is unknown;
  * typing `+` in a todo might answer with a little autocomplete dropdown;
  * and the note ends by doubting the whole thing: it reads as alien to a
    Markdown file, and chapters are named as the thing to work with instead.

**Thoughts.** The doubt is the most useful part of the note, so it is answered
first and the rest is arranged around it.

*The ask is four asks, and they do not cost the same.* Colouring a `+word`.
Ordering by project. Completing a `+` while typing. And the closing doubt that
questions the first three. Doing the first commits to none of the others, which
is worth more than it sounds: the format decisions here are easy to make and hard
to take back, because a sign written into a hundred days is in those days
afterwards.

*Colour is nearly free and takes nothing back.* A row's words are already rendered
as Markdown (`InlineMarkdown`, a `MarkdownBody` over the text), so colouring a
`+word` is styling one token of a span tree that is already being built: the
file's bytes do not change, every other reader keeps seeing `+gate` as the plain
text it is today, and the feature can be lived with for a month and deleted
without a migration. That it is *reversible* is its main property - it is the only
one of the four that can be tried and untried with nothing to undo. One warning:
`secondary` is spent. It is the colour of an undone box in a day, so a tag wearing
it in a todo's text is an extra box that means nothing; `onSurfaceVariant` says
*not being looked at*, which is the opposite of weight; `tertiary` is the one the
day does not use for anything.

*The syntax has the rough edges the note expects, and one that is not its fault.*
Whitespace either side misses a tag at the end of a line, which is where a tag
wants to be written, and misses one standing before a comma. A class of letters
and digits excludes the names people actually write (`+web-design`). And a `+` in
prose answers to it: `+1 to that`, `+5 kg`, `+33 6 12 34 56`. A rule that survives
real lines: a `+` at a word boundary, then a *letter*, then letters, digits or
hyphens, ending wherever the word ends - which drops the numbers and the phone
numbers and needs nothing after the word. Two things already in the format to
know about: `+` is one of the three bullet characters the parser accepts
(`MarkdownParser.todoLine` reads `[-*+]`, so `+ [ ] x` is a todo), and a `+` at the
head of a line is a GFM bullet - a bullet needs the space and a tag has none, so
they do not collide, but they are one keystroke apart. And `_` inside a tag is not
a syntax question at all: `_` is emphasis, so a line that puts one inside a tag
has handed the words after it to somebody else's italics.

*Ordering is the half the note is unsure about, and it is not free.* It wants the
rows the marks already sort, and the day's Todos section has an order since this
month: in hand, ordinary, waiting, finished. A project is a second claim on the
same list, and one of the two has to lead - or the section is a grid, which is a
different screen. Nothing here is impossible; it is the second half of a decision
the note has not made yet.

*The dropdown is the dearest of the three, and it stands on the other two.* The
editor is a field with an input formatter; an overlay that follows the caret is a
day's work. What is not a day's work is where the names come from: the set of
projects a folder holds means reading the pile and the days, and then answering
whether `+garden-gate` is a new project or a misspelling of `+gate`. A dropdown
that suggests one name and lets a person type the next is how a folder ends up
with three spellings of one project, which is worse than no dropdown.

*On the doubt, and on chapters: the note is right, and the two answers are for
two different files.* A `# Wedding` is structure a Markdown reader already knows;
a `+gate` inside a sentence is a word it has to be told. The pile's own roadmap
wants headers taken seriously - fold a chapter, move a line to one, make a new one
(`Later, when the core stands`, above) - and a file of loose lines is exactly where
a header says the most.

But a header cannot do the ordering job *inside a day*, and that is where ordering
was wanted. Three things the core does today, the third checked by running it:
`parseTasks` ignores chapters altogether, so a todo under any header is a todo; the
provider reads a day's tasks and counts its undone ones the same chapter-blind way,
so the day shows and counts whatever is written under a sub-header; but
`DailyContentHelper._sectionEnd` ends the todos chapter at a header of *any* depth,
so every writer that inserts into the chapter - carry-over, refill, promoting a line
from the pile - stops at the sub-header and writes above it. The split, run against
a day of `- [ ] alpha`, `## Wedding`, `- [ ] book venue`: a carried-over todo lands
under `alpha`, not under the one the person can see at the bottom of the section.
So the list a person reads and counts is not the list the writers write, and the
todos under a sub-header are the ones no insertion will ever reach. (The reader's
other rule disagrees as well: `_Chapter.holds`, which decides where a log or a note
stands, calls a deeper header a sub-chapter and keeps it inside.) Ticking and
marking are unaffected - they find a line by index across the whole day - which is
why the split has stayed invisible.

So: a tag groups what lives *in a day*, where the headers are taken and the writers
count them; a header groups what lives in *the pile*, where they are not. The wish
to colour projects and the wish to work with chapters are not rivals, and picking
one is not needed.

**What to do, if anything.** Colour, and only colour, in both places a `+word` is
shown: it is the whole of the stated want, it is reversible, and it makes the
format decision unnecessary for now - the colour can be painted by a rule stricter
than the one proposed, and loosened later if real lines want it. Then live with it
before ordering anything, and keep the dropdown behind both. A sub-header inside a
day's Todos chapter wants deciding regardless of this entry: either the writers
stop at a matching chapter header rather than at any header, which makes chapters
usable inside a day, or a header deeper than a chapter is said to be no structure
at all. Today it is neither, and a person who writes one loses their todos to
carry-over without a sign that anything happened.

**Still open, and none of them answerable from here.** Whether a todo can carry two
projects. Whether the app ever *writes* a project or only reads one a person typed.
Where a dropdown's names would come from, if it ever gets one. And what the
unfinished sentence about ordering was going to say.

## A floating date: this week, and the four that follow

Asked for on 2026-12-21, not started.

> `Floating date` - a way to show a calendar in which the top row is the current
> week (even if it is not the first week of the month) and the the calenader shows
> the next 5 weeks (potially reaching into the next month.
> Short: I want to see the current week and the next 4 ones
