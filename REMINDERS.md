# Reminders

Things thought of and deliberately left for later, written down so they are
not lost. Each says what was asked for, in enough detail to start from.

## Names with spaces: `notes.spaceInNameSubstitution`

Asked for on 2026-12-17, deferred on purpose the same day.

The app turns the spaces of a note's name into underscores when it names the
file, so the note "I am a name" is `I_am_a_name.md` on disk, and shows as
"I am a name" again because `NoteFile.displayName` turns underscores and
dashes back into spaces. Some people would rather their files read the way
their notes do.

Ask: a `notes.spaceInNameSubstitution` field in `conf.json`, next to
`notes.includeReadOnly`, with the current behaviour as its default:

```json
"notes": {
  "spaceInNameSubstitution": {
    "reading": ["_"],
    "writing": "_"
  }
}
```

Every field optional; `spaceInNameSubstitution` missing altogether means
exactly the values above, which is what the app does today.

  * `reading` — the characters that become spaces when a file name is read as
    a note name. Empty, null or missing: no substitution at all, so the file
    name without its extension *is* the note name.
  * `writing` — what a space in a note name is turned into when the app
    creates or renames a file. Missing or null: no substitution, so the note
    name plus the extension is the file name.

What to think about when it is picked up:

  * It is folder config, so it travels in `conf.json` with the folder and is
    read by the app, the cli, and any other reader: the reading and writing
    rules belong in `planetxt_core` next to `TextInclude`, not in the app, so
    the cli's note commands agree with the list.
  * `reading` is a *list* because more than one character may stand for a
    space (`["_", "-"]` is today's display name for both). `writing` is a
    single string: a name can only be written one way.
  * Round-tripping is the trap: `writing: " "` with `reading: ["_"]` means a
    note named `A_B` is written `A_B.md` and read back as `A B`. Say what
    wins rather than let a file be renamed by being opened.
  * Spaces in file names cross a few old sync tools badly, which is presumably
    why underscores were chosen first; worth a word in the README.
  * The existing rename path keeps the file in its folder and is the only
    place `writing` applies to an existing file; creating a note is the other.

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

## Solarized: a sixth palette

Asked for on 2026-12-18, and small enough to be a checklist rather than a note.

The palettes are five hand-rolled pairs of `ThemeData` in
`lib/themes/app_themes.dart`: `enum AppTheme { gruvbox, nord, adwaita, monokai,
everforest }`, each with a light and a dark theme built from its own hexes - ten
themes, because a palette is asked twice, once for the day and once for the
night. Solarized wants to be the sixth of the same list, not a theme of its own
kind.

  * `AppTheme.solarized` in the enum, and `_solarizedLightTheme` /
    `_solarizedDarkTheme` beside the others. Solarized's numbers are fixed and
    meant to be taken as a set - the backgrounds and foregrounds
    (`base03`…`base3`) and the nine accents - so a palette assembled from
    pleasant-looking colours is a different theme wearing the name. The dark
    background is `base03`, the light one's `base3`, and the accents are the same
    in both, which is the point of a set that was designed as a pair.
  * A `themeDescriptionSolarized` in `app_en.arb` and in `app_fr.arb` - every
    palette says one line about itself in both - and an arm in the exhaustive
    `switch` of `theme_selector.dart`'s `_description`, which will not compile
    until it is there. The selector lists `AppTheme.values`, so the screen itself
    asks for nothing else.
  * Nothing to do for the tab bar. `_navBar` in `main_screen.dart` names its pill
    and its icons from `ColorScheme.primary` (`withValues(alpha: .18)`) rather
    than leaving them to `secondaryContainer`, which is why a short palette drives
    a Material 3 bar at all; a palette that answers a `ColorScheme` is right there
    already.
  * The Android home widget is not a palette: it keeps a dark-or-light bool of its
    own (`AppConstants.widgetThemeKey`, `widget_dark_theme`). A sixth palette says
    nothing about the widget, and the widget says nothing about it.

## The week's first day: the picker and the calendar disagree

Asked for on 2026-12-18 as a bug - *in the picker the week starts on Monday* -
and the bug is the disagreement rather than either answer: two widgets ask two
different questions, and a third place answers in code.

  * `TableCalendar` in `calendar_view.dart` is given `startingDayOfWeek:
    StartingDayOfWeek.monday`, hard, since `1ab40e8` - a commit about storage
    paths, which is to say the calendar answers Monday by accident rather than by
    a decision anybody made about a calendar.
  * `showDatePicker` - the day's own picker, and the postpone picker the backlog's
    tab reuses - takes its first column from the *locale*:
    `localizations.firstDayOfWeekIndex` in `flutter/lib/src/material/date_picker.dart`,
    which is CLDR's answer for the language being shown. For a French or German
    locale that is Monday; for English it is Sunday, and an English app on a
    Monday calendar is the disagreement that was reported. This Flutter's
    `showDatePicker` has no `firstDayOfWeek` argument to pass.
  * A third answer, in code: `week_review.dart` finds a week's Monday by hand
    (`day.weekday - 1`), and the week review and the carry-over windows are built
    on it. A setting that reaches the two widgets and not this one moves the
    disagreement instead of ending it.

Ask: one setting, `monday` or `sunday`, that the calendar, the picker and the
week's window all start on. Two things to decide first:

  * which file the word lives in. `conf.json` carries what describes the *files*,
    so it travels between devices; the first day of a week describes no file, it
    says how one person wants a screen laid out - which is where the theme mode
    already lives, in the device's own settings with a field in Settings. The
    argument for the conf is the person with three devices who wants one Monday on
    all three; the argument against is a synced conf moving their calendar.
  * what the default answers when nothing is set. `monday` keeps the calendar and
     the week review exactly as they read today and moves only the picker of a
     locale that says Sunday; `sunday` moves two of the three; `locale`, answering
     what CLDR says, is the third and the one that makes all three agree without
     asking anybody, which is what a default is for. Whoever is chosen, some widget
     changes its answer for existing folders, and the CHANGELOG owes that a
     sentence.

How each is reached:

  * the calendar: `startingDayOfWeek:` on the `TableCalendar`;
  * the picker: it reads `MaterialLocalizations.firstDayOfWeekIndex`, so it takes a
    `localizationsOverrides:` delegate on `MaterialApp` wrapping the platform
    delegate and answering that one getter. Every `showDatePicker` in the app is
    covered by the one delegate, which is the reason to do it there rather than at
    each call;
  * `week_review.dart`: the hand-rolled Monday becomes a function of the setting,
    so a week that starts on Sunday starts on Sunday for the review and the
    carry-over. Worth reading whatever computes the review's range before this one
    is called done.

Tests: the calendar's row of weekday initials, the picker's first column, and the
week's window for a day near each end of a week - that last is where a wrong first
day actually bites, because it is invisible until something is counted across the
boundary.

## Light and dark on Linux, from outside the app

Asked for on 2026-12-18: on Linux, how does the app hear that the desktop went
dark? The preference said with the ask is a file watched from outside, and the
code is already shaped for exactly that.

What is missing: `ThemeProvider` keeps a `ThemeMode` in the device's settings and
hands it to `MaterialApp`, and `ThemeMode.system` asks the platform for its
brightness. The Linux embedder has no answer - it reads neither GTK, nor a
KConfig, nor the desktop portal - so `system` settles on light on a Linux box and
stays there while the desktop goes dark. Android and iOS answer, which is why the
hole is only here.

Three ways to fill it, in the order of how much they trust the desktop:

  * the XDG desktop portal: `org.freedesktop.portal.Settings`'s `Read` of
    `org.freedesktop.appearance` / `color-scheme`, with `SettingChanged` to keep
    hearing. Correct across GNOME, KDE and the window managers that run a portal,
    and it costs a D-Bus client - a plugin, or a `gdbus call` on a beat;
  * ask the toolkit that happens to be there: `gsettings get
    org.gnome.desktop.interface color-scheme`, `kreadconfig6 …`,
    `gtk-application-prefer-dark-theme`. Per-DE, silent when that DE is absent,
    and a small lie under a window manager with no settings daemon at all;
  * **the file**, which is what was asked for and what someone who changes their
    theme from their own tooling already has: the thing that changes the theme is
    a script, so let the script write one word where the app will look.

The shape of the file route, since it is the one to build:

  * where the path comes from: a `theme.modeFile` in `conf.json` stretches the
    conf's rule a little - a path is a fact about one device, not about the files
    - and the alternative is one fixed path beside the app's own settings and no
    conf key at all. Say which was picked when it gets built.
  * what it holds: one word, `dark`, `light` or `system`, trimmed of the
    whitespace and the newline a shell's `>` leaves; anything else - empty, a
    comment, a half-written file - is no opinion rather than an order to go dark.
  * when it is read: at a start and on the monitor's beat, in the shape the pile
    already uses. `FileMonitorService.checkBacklogFile` stats one file *by name*,
    compares the mtime with the one it last saw, and calls an awaited callback
    only when it moved - run by every native event and by the 30 s poll alike.
    Statting a second named file the same way is what makes a path outside the
    storage folder cost nothing; a folder watcher would not have that freedom, so
    copy this shape rather than the watcher.
  * what it changes, and what outranks it: the word in the file is what the
    *platform* would have answered, not a command. Consult it while the person's
    own choice is `ThemeMode.system`; leave a `light` or `dark` picked on screen
    alone. Otherwise the file beats the switch the person is looking at, and the
    switch stops appearing to work, which is reported as a bug within a day.
  * compare the *word*, not the stamp: a theme script that rewrites `dark` over
    `dark` - on every wallpaper change, say - would otherwise notify and rebuild
    every screen for a colour that did not move.
  * the Android home widget keeps a dark-or-light bool of its own
    (`AppConstants.widgetThemeKey`), apart from both the palette and the mode. Say
    whether a mode heard from outside reaches the widget or only the app's window;
    the second is the smaller change and defensible, since the widget is a
    printed copy of the day rather than a window of the desktop.

## A logged thing that is an event: quick add into the logs chapter

Asked for on 2026-12-18. The quick add writes a log as `- ! text` - a thing that
happened, at no hour, in the logs chapter. Wanted besides: the same quick add,
with the hour it happened at on it, so a note taken at 14:32 reads

```
- @14:32 plumber came and went
```

and stays in the logs chapter rather than moving up to the events. A choice in
the quick add dialog, then - the hour is `DateTime.now()` at the moment of the
add, not a question asked of the person who is in the middle of writing something
down.

What to look at before writing it:

  * the parser reads a line by its mark and not by the chapter it is standing in
    (`the chapter a line sits in is invisible to the parser`, in
    `markdown_parser_test.dart`), so `- @14:32` written under `# Logs` is an
    *event* to `parseEvents` and will show in the day's events section while
    sitting in the logs chapter of the file. That is either what is wanted - and
    then the file is a log and the screen an agenda, which is a defensible pair -
    or the hour has to be written as text the log keeps to itself, which the day
    then shows and no reader understands. Decide which, out loud, first.
  * `- @HH:MM` is a timestamp a log already carries in some folders' habit
    (`- ! 14:32 text`?), so ask what the day *should* do with a log that knows
    when: sorted with the events, or left where it was written.
  * the same three destinations as every other quick add: the day's file, the
    widget's copy of it, and the monitor's idea of the file's stamp.
  * `- ! ` and `- @ ` are the marks another program may be writing already; a
    quick add that invents a fourth shape of line is a shape the ICS importer,
    the cli and the widget all have to be told about. Prefer a mark the parser
    knows.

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

## The editor's Enter, and the block that starts with a space

Asked for on 2026-12-18, two halves of one wish: writing a description under a
todo should be something the keyboard does without hunting for spaces.

`_MarkdownInputFormatter.formatEditUpdate` (`lib/widgets/markdown_editor.dart`)
is the whole place: Enter typed at the caret carries the item's marker on
(`item.next`, so `- @09:00 ` and `- [ ] ` continue themselves), and Enter on an
empty item drops the marker, which the code says as *the list ends here*.

  * **keep the indentation on a newline**: Enter at the end of a line that is
    already indented - the second line of a description - starts its line at the
    margin today, so a paragraph takes the space bar four times over. Carry the
    line's own leading whitespace rather than a fixed four, and end the block the
    same way the marker does: Enter on an empty indented line drops back to the
    margin. The rule the file already has for a list is the rule a block wants.
  * **a space after a carried marker starts the block**: the person who pressed
    Enter under a todo and means a description rather than a second todo types a
    space; that keystroke should turn `- [ ] ` into four spaces. Four is not a
    style: four spaces is what `MarkdownParser` reads as a description, and what
    `dedent` hands the renderer dedented rather than as a code block, so the
    indentation typed here is the thing a body is made of and not decoration.
  * the trick is knowing *the next keystroke* without remembering one. Ask the
    line, not the past: the line so far is exactly the marker that Enter would
    have inserted, the caret stands at its end, and the character being typed is
    a space. Any of those false and the formatter keeps its hands off.
  * Android's IME composes: a space arriving inside a composing region is a
    person typing a word, not a person starting a block. Test with
    `_MarkdownInputFormatter` directly rather than only through
    `tester.enterText`, which does not compose.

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
