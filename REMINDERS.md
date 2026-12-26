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

Asked for on 2026-12-19, and **gone partly live** the same day - as a side effect
of a different change, `71dcc5d`, which was rewriting the day's edit button and
touched the same two widgets the long press was on.

Both are `InkWell`s that already had `onLongPress`, and both menus place
themselves by the **row's own rect** rather than by the pointer (`_rectOfRow`,
from a `Builder` on the row), so the second callback cost one line each and no
rethinking about where the menu turns up:

  * `_AskedRow`, the wrapper round every line of a day, whose menu is the way to
    the line as it is written in the file (`daily_content_view.dart`);
  * the todo row, whose menu is the three marks and hide, postpone, edit.

A test each covers it (`daily_content_view_test.dart`): "a right click asks what a
long press asks" on a log row, checking the menu and the line it asked for, and the
same question on a todo row, checking that the marks-and-hide menu comes and that no
toggle is left behind - the row answers a tap by ticking itself.

**Open**, in the order of how much it gets in the way:

  * the notes' folder header (`notes_view.dart`): a long press there opens the
    folder for reading, the screen the shade's tile opens, and that press is the
    only door to it besides the tile. It came after the fix, so no mouse opens a
    folder on a desktop. One shared callback, one line, and a test of its own -
    `notes_view_test.dart` asks the long press alone today.
  * the debug tools, behind a long press on the version row in Settings, is the
    question the entry has been carrying since it was written: does that become a
    right click too, or stay unreachable on a desktop by accident.

On the ink a right click draws on a row, which this entry used to ask about:
`InkWell` routes every button's press-down through the same splash
(`handleAnyTapDown`, in `material/ink_well.dart`) and has no flag for the
secondary one, so not inking means the row stops being an `InkWell`. Probably
leave it: a row that splashes under a right click asks for a bug report from
nobody.

## Better folder management for the notes

Asked for on 2026-12-23, not started, in the words it was asked in: *better
folder management - "move to", and a search prefix for "search folders"*.

Folders are already the shape of the notes: the list groups by them, the tile's
screen is a handful of them chosen in Settings, and the field at the top of the
notes understands a path typed into it. What it has no way of doing is putting a
note on another shelf, or asking about a shelf while searching.

  * **"Move to".** Three things change a note's folder today and none of them is
    a choice about the folder: renaming keeps the note where it stands
    (`NoteFileProvider.renameNoteFile` says so in its own words - a rename names
    a file, and renaming the folder would move every other note on it), archiving
    moves it to the archives, deleting deletes it. The plumbing of a move exists
    and is exercised: `NoteRepository.rename` takes a whole *relative path* and
    archiving is exactly that. So the work is a destination chosen from the
    folders that exist, a word about the one case that fails (the folder asked for
    already holds that name, which the repository refuses), and rows to offer it
    from: the note's own menu, where rename lives, and the folder header.
    Making a folder while at it is worth deciding in the same breath, since a
    "move to" list of only the folders that already exist is a short list:
    `FileStore` creates directories recursively and nothing in the app calls it
    for a note's folder.
  * **A prefix that searches folders.** The field filters notes by what they are
    called and by their text (`_filterNotes`: `noteIsCalledBy`, or a folded line
    of the content), and the folder's name is in neither, so a folder cannot be
    searched at all - `Work/meeting` is a *path* the field answers to when Enter
    is pressed, because the prompt reads it as a `PromptPath`, but as a filter it
    is the words `Work/meeting` and finds nothing whose name ends in them. A
    leading segment that means a folder - the shape the prompt already reads -
    would make "everything in Work" sayable. Two things to settle: what the
    prefix costs a person who genuinely searches for a name containing a slash,
    and whether it belongs in the search screen's field as well, which hits the
    same words by the same rule.

## The cache is gone at start-up and everything waits for it to be built

Asked for on 2026-12-23, not started, in the words it was asked in: *cache
appears to be lost and needs to be "built" on startup... which makes it all feel
very unsnappy*.

Reported as a feel, on a phone, and unverifiable from here; worth checking before
anything is tuned, because a cache that *works* is already in the design and it is
specific: `BaseRepository` keeps its items in a JSON file in the app's private
documents folder (`._note_cache.json`, `._daily_cache.json`) holding each note's
**whole content** with its mtime, restores it before scanning, re-reads only the
files whose mtime moved, and is written back after a save on a debounce so a
process kill does not lose the last edit from the next start's fast paint. Every
part of that has a way to fail into exactly this report, and the log says which
one it was - the scan ends with `Loaded N files (X from cache, Y newly loaded)`,
so a start-up that reads `0 from cache` in the logs has answered the question
before any code is changed:

  * a note is only *kept* when the cached mtime and the listed one are both known
    and the cached one is not older. A listing that reports no mtime - which
    `StoreEntry` allows for, and which `SafFileStoreHandler` turns a `0` into -
    sends every file to be read again whatever the cache holds, and the time it
    asks for is `COLUMN_LAST_MODIFIED`, which a document provider is not obliged
    to answer. On the SAF tree, the usual Android storage folder, a provider that
    says nothing about its files is a cache that hits nothing.
  * the file is written with plain `dart:io` at a path the store cannot serve:
    `cacheFilePath` falls back to the private folder and throws when there is no
    private folder, which `path_provider` not naming one is a way to arrive at.
    A read or a write that fails is logged and swallowed, so the app carries on
    rebuilding everything and only the log knows. A cache file written by older
    code is thrown away for the same price: the file says its version and one
    that is not the current one is skipped whole.
  * and a scan asked to reload (`forceReload`) empties the memory cache first, so
    the one button that rebuilds it deliberately pays for it.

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

This is the cure for a cache that *lies*; the other cache entry is about one that
never arrives, and no button is a cure for that.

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

Asked for on 2026-12-19. **Not started in the way this asks for**, and worth
saying plainly, because work has gone into the keyboard since without touching
what this is about: two things below are done by other people's code or by the
text field's own formatter, and neither of them is a key binding.

**Where the keyboard already reaches**, so nobody goes looking twice:

  * the day's editor and the fields of the settings: `Enter` carries the
    indentation of the line it was typed on, and a space typed on the marker it
    leaves turns into the body's indentation (`markdown_editor.dart`, landed
    2026-12-18). That is the editor typing a description under a todo, and it is
    a `TextInputFormatter`: no key is listened for.
  * a cursor where a person is about to type: `autofocus: true` on six fields -
    the search screen, the day's quick-add modal, the pile's capture, the
    terminal editor's two, and the storage folder's chooser. A field that opens
    empty and unfocused is the commonest complaint this list collects, and those
    six no longer are one.
  * `Enter` answers four fields by hand, each with its own `onSubmitted`: the
    notes' prompt, the pile's capture, and the terminal editor's command and
    folder. The filled button at the bottom of a dialog is *not* among them.
  * the pointer's half, which this entry used to be half of: landed the same day
    it was asked for, and is written up under its own heading.

**Open**, in the order things get in the way. Nothing here is built: there is no
`Shortcuts`, no `Callbacks<…>` and no `LogicalKeyboardKey` anywhere in `lib/`, so
every affordance that is not a text field is a tap.

  * `Escape` cancels nothing: no dialog has it, and `kEscape` is not mentioned in
    `lib/` at all. Enter is half done and Escape not begun.
  * a day's rows: opened by a double tap, toggled by a tap, asked about by a
    long press or a right click, none of it reachable by key.
  * traversal: every tab is mounted at once - `main_screen.dart` keeps them in
    one `IndexedStack` so none of them loses its state - so a Tab key walks a
    tree that is mostly hidden. Say which tab is in the chain.
  * then a palette or a mnemonic layer, whose verbs mostly exist already on the
    providers (`hideTodo`, `postponeTodo`, `insertQuickAdd`); what it must add is
    *which* row, which is what a pointer is holding when it taps.

## Quick-add fields taking several lines, and so several items

Asked for on 2026-12-23, in the words it was asked in: *allow all quick-add
fields to take multiple lines for multiple item (Shift-Return on Desktop and just
Return on Android)*.

## Quick-add for the backlog

Asked for on 2026-12-19. Not started, except that reaching the pile's capture from
outside the pile's tab is now built - see the start-ups entry.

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
  * reachable without opening the pile's tab - *built*: the capture is
    `showBacklogCapture` now, the same function the tab's `+` calls, and a launcher
    shortcut starts the app with it open.

## Start-ups that arrive somewhere specific

Asked for on 2026-12-19 and **built** since, on the rail the Quick Settings tile
left behind - which is why the second half arrived as four values of an enum and a
manifest file rather than as a second way of arriving.

Launching lands on the calendar whatever was meant. The ask is to start *at* a
thing, as a verb rather than a screen:

  * the day's quick-add, open and focused;
  * the notes, cursor already in the search field;
  * the pile's quick-add, open and focused.

**Built**, on the rail the tile left behind and with the launcher's long press as
its handle: a long press on the icon offers a note, a todo, a log, a line for the
pile and the folders within reach, and each lands with the cursor in the field and
the keyboard asked for.

  * hold the request until storage is open, and spend it once - *built*: whoever
    asks does not say what to do about it, and whoever can act spends it. The
    waiting is now said in `_initializeProviders` rather than in the share handler,
    because a share is Android's own way of arriving and a shortcut has no share to
    ride in on; a start-up request polled or retried on resume is how a quick-add
    dialogue turns up a second time when the window is refocused, which is why
    `take()` clears what it returns and why Android spends the extra as it answers.
  * One named thing held on a provider - *built*: `enum StartUpRequest` has the
    verbs as values (`note`, `addLog`, `addTodo`, `addBacklog`) next to the tile's
    `notesShortcuts`, and `MainScreen._spend` spends them. Which of the four tabs a
    verb belongs to is `startUpTab`, one place saying an order kept in two.
  * The dialogues reachable by name - *built*: `showDayQuickAdd` beside the dialogue
    itself (the chapter patterns, the template and the shape a missing file grows
    from, said once instead of once per caller), and `showBacklogCapture`, which the
    pile's own `+` now opens through the same function a start-up opens.
  * The notes' field reachable by name - *built*, over `GoToProvider`: the tabs are
    all mounted at once, so the asking is said above them and spent by the screen
    whose field it names (`takes`, which is what stops the first screen to look
    spending an asking meant for another), and a field behind a tab that only just
    came forward is focused on the next frame.
  * Android: *built* as `res/xml/shortcuts.xml` and one `meta-data` line in the
    manifest - no new plumbing, because `MainActivity.handleIntent` already read the
    asking off any launch and `onNewIntent` covers the press that finds the app
    open. The `<extra>` value is a `StartUpRequest` name, and a test reads the XML
    back to check the two lists agree, in both directions.
  * `askForKeyboard` (`utils/keyboard.dart`) - *built*: a cursor the person did not
    put there themselves is not what makes a phone hand over its keyboard, so the
    asking is said out loud, which means nothing on a machine with none to hand.

**Built on Linux since**, in the first of the two stages it was drawn in: the asking
reaches the window that is already open, which is the half the flags were wanted for.

  * the four flags, and the runner the only reader of them - *built*: `--note-ui`,
    `--add-log-ui`, `--add-todo-ui`, `--add-backlog-ui` and `--help` become a verb in
    `linux/runner/start_up_request.h`, header-only so that `linux/runner/run_tests.sh`
    checks it with nothing but a C++ compiler - no display, no GTK, no Flutter. The last
    flag wins; an unknown `--option` warns and launches anyway, because a flag nobody
    thought of is no reason a day cannot be written; and `--add-log` or `--addLog` is
    answered with the spelling that works, since the suffix is exactly the part a person
    forgets and a refusal ending in `-ui` teaches nothing. The guess is made by spelling
    the verb the flag's way and looking it up in the same table, so a fifth flag is
    guessed at without a new sentence anywhere.
  * one instance, not one per launch - *built*: `G_APPLICATION_NON_UNIQUE` is gone, so
    launches are one PlaneTxt instead of one writer of the same day apiece. What was
    predicted about the door was wrong: `command_line` is the *primary* instance's and a
    remote process is finished inside `local_command_line`, so that is where argv gets
    parsed and the verb forwarded - which suits the design better than the default
    forwarding would, because what crosses is one word and not an argv the far side would
    parse a second time.
  * the asking crossing a bus - *built*: `org.planetxt.PlanetTxt.Ask(verb)`, on the name
    the application id holds by being unique, spelled in `linux/runner/start_up_ask.h` and
    exported by `my_application.cc`. A word that is not a verb is refused with the word in
    the message, the caller being a program whose author has nothing else to read; and the
    call waited on, briefly and with a timeout, because the forwarding process is on its way
    out the moment its handler returns and a queued async call dies with it - which is a write
    with no answer, the exact thing `/tmp` was refused for. Then
    `gtk_window_present` does the thing the feature exists for: the window comes to the
    workspace the command was typed on.
  * a method arrives on a worker thread - *built*: `g_main_context_invoke` to the main one
    before a window is touched, the same reason Android's channel hops to the UI thread.
  * Dart: `desktop_start_up_service.dart` beside `intent_handler_service.dart`, on channel
    `fr.rvier.planetxt/desktop` - *built*, and with one message where three were sketched,
    because both doors end in the same place: `askStartUp(verb)` arrives, and
    `getStartUpAsk` is asked once, by the Dart side, when it starts to listen. That
    question is what a cold start's word waits for - the flag is in the arguments long
    before there is a Dart to tell, and the channel does not queue - and it is why there is
    no polling and no retry, which is how a quick-add turns up a second time on a refocus.
    `StartUpProvider.ask` needed no second source: a word is the same spend-once material
    a shortcut's `<extra>` is.
  * nothing closes the window, a change of plan - *built*: a window that hides once the
    verb lands is right for a window that opened only to ask and wrong for the only window
    this stage has. An ask reaches the window the person was already using, so destroying
    it after one line takes the day they were reading and ends the app with it - a
    GtkApplication with no window has nothing left to be. So the `done` message, the
    `g_application_hold` that was to outlive it, and the Dart rule about which verbs earn a
    closed window are cut rather than left as a hook nothing could honour: near two hundred
    lines across two languages that only a person at a desktop could have tested. What is
    kept is one pointer to the window and a destroy handler that clears it, because
    `activate` reads that pointer to decide between presenting a window and making one.
    Stage 2's window is disposable enough to close, so the closing goes with it.
  * `.desktop` - *built*: four `Actions=` in `planetxt-portable.desktop`, in the two
    languages the app speaks, calling the flags rather than a `dbus-send` so that the menu
    and the terminal ask the same question of the same code; and `planetxt.desktop`'s
    `Icon=` says `planetxt` where it said `/home/brvier/Projects/PlaneTxt/planetxt.png`, a
    path on a machine that is nobody's.
  * tests - *built*: each flag names a verb and the last one wins, `-h` and `--help`, the
    near miss, the usage text naming exactly the flags; the interface description is XML a
    bus can read and says `Ask`, one string, called `verb`; every verb is believed at the
    bus's door and nothing else is, each refusal naming the word it refused. And from Dart:
    the four flag strings, the channel and its two messages, the `.desktop` Exec lines and
    the README's `dbus-send` example, each read off the file it lives in and compared,
    because a name renamed on one side of a platform channel is a flag that does nothing
    with nothing anywhere to read.
  * two of those checks were tautologies first, and the mutation battery is what said so:
    the interface description was compared with the macros that generate it, so renaming
    `Ask` or the object path left the test agreeing with itself while every keybinding that
    spells the name by hand died. The README is what makes those names cost something to
    change now: it is prose, it regenerates nothing, and a Dart test reads both sides.

Two more things the tests found rather than the design:

  * With no session bus to speak of, GLib's fallback makes registering always succeed,
    tells every process it is the primary instance, and hands back no connection at all.
    So `g_application_get_is_remote` is not to be trusted on its own - the connection is
    the thing to check - and a machine without a bus is back to N processes writing the
    same day quietly, which is worth knowing precisely because that is what every desktop
    launch was until now. `start_up_ask_test.cc` was wrong in that exact shape before it
    was made to skip honestly.
  * `--help` is unreachable headless: GtkApplication wants a display before it looks at one
    argument, so the usage prints on somebody's desktop and nowhere in a sandbox. The
    header's tests call `planetxt_usage()` and read the same text back instead.

Open still:

  * Stage 2, deliberately not now: a second window with *only* the field, rather
    than the app raised and a dialogue over it. One process, two windows is possible
    on this SDK - `WidgetsBinding.instance.windowingOwner`, Linux implementation in
    `packages/flutter/lib/src/widgets/_window_linux.dart` - but it is off by default
    (`--dart-define=FLUTTER_ENABLED_FEATURE_FLAGS=windowing`) and its own header says
    *do not import this file in production applications... Flutter will make breaking
    changes to this file, even in patch versions*. If it is ever built, it goes behind
    one thin seam for exactly that reason. A native GTK quick-add instead needs no
    flag and costs a second UI toolkit whose theme never quite agrees; not worth it
    when the dialogue is already a widget. It carries the closing with it: the window
    that opened only to ask is the window that has earned its rest, so `done`, the hold
    and the rule about which verbs hide a window come back here and nowhere else.
  * The checks only a person at a desktop can do, in `run_tests.sh`'s own header: a cold
    `planetxt --add-log-ui` opening with the dialogue up and the window staying; a second
    launch finding the window on the workspace it was typed from rather than the one it was
    left on, and leaving no second process behind; `planetxt --add-log` warning with the
    spelling that works; `planetxt --palmtop-ui` warning and opening anyway. The bus round
    trip has a smaller version of the same caveat: `start_up_ask_test.cc` runs it where a
    session bus exists, and prints `SKIP` where one cannot be had, so the four names a
    keybinding launcher spells by hand are checked from Dart instead - against the README,
    which is prose and has to be moved on purpose.
  * Android needs none of this and gets the same thing for free: `pm shortcut create
    fr.rvier.planetxt/shortcuts/addLog` and Tasker or a terminal can run a verb the
    way a flag does, because `handleIntent` already spends the extra as it answers.
    That command is only writable by hand because each `shortcutId` is the enum name
    rather than something shorter and prettier, which a test now insists on.
  * `_spend`'s own switch is the one piece with no test. `MainScreen` has never been
    mounted in one - it wants the whole provider stack and a folder to read - so
    what is tested is either side of it: the tab mapping, and each dialogue opened by
    the function that opens it. Of twelve mutations tried against the twelve tests,
    ten fail; these two survive, and they are the same line - dropping the pile's
    capture from the switch, and handing the log verb the todo type.
  * On the phone: that the five shortcuts appear, and that the keyboard is up when
    the note verb lands.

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
