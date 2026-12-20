# Changelog

## [Unreleased]

### Added
- `notes.spaceInNameSubstitution` in `conf.json` says how a note's name and its file's stem cross over each other, which until now was one habit written twice: the app named `winter plans` as `winter_plans.md` and read `project-plan.md` back as *project plan*, and a folder arranged by hand, or by a program that never heard of the app, got whatever the habit made of it. `reading` is the list of sequences that stand for a space in a file's stem, and `writing` the one sequence a space becomes when the app names a file; the halves answer separately, so `{"reading": ["_"], "writing": " "}` writes `winter plans.md` and reads what another program wrote as it stands, and `{}` crosses nothing at all either way. Absent means exactly what the app has always done - `_` and `-` read as spaces, spaces written as `_` - so no folder is renamed the day a reader learns the key, and a folder asking to be read as written keeps the spaces a sync tool or a shell left there. The words are asked about whatever the app is naming and about nothing above it - the leaf node of the change, say: a note typed into the add dialog and the folder typed beside it are both being named and so both are crossed, while a note renamed inside `My_Projects` is one file moving and leaves that folder's name exactly as it stands, since a folder rewritten would move every note standing on it. What the words decide is only what the app *writes*: a note is its file, its path being the identity every cache and rename already keys on, so the two directions need not be inverses and two names may cross to one file - which is answered as it always was, that a note named that already exists, rather than by guessing which of the two was meant. Two consequences are taken rather than left to be found: the search asks both words, the name and the stem, so a folder read as written loses no hit that the underscores found, and the rename field holds the *name* the row shows instead of the stem on disk, so what a person edits is the word they read - a name that crosses back to the file it stands on moves nothing and says nothing, the folder having refused a move onto a file already there, which is itself. `sanitizeNoteName` is asked for the folder's words rather than carrying its own, and the notes repository reads them fresh before it names anything - a name is written once, and the answer cannot wait for the next scan - while a plain text file the folder only reads keeps the naming its own program wrote it by. The cli carries the same words on its config, and refuses a `reading` that is no list rather than naming files by a default a value was meant to overrule
- A file of the app - a day, a note, the pile open - can be written in a program of the person's own, on a real terminal drawn inside the app's window: Settings has a section that asks for the switch, the command, and the letters to draw it in. The program is not ours and its file is not a text field, so the whole of the feature is honest about what it gives up: nothing is saved until the program is told to save, the app's own editor is *not* open behind it - one file wants one writer, and an autosave racing a `:w` is how a day loses an hour of work - and where the app's editor repairs a day's chapter headers, this one writes what it is given. A day that has never been written gets its template on disk before the program is called, so the program opens on the shape of a day rather than on an empty buffer the app would have filled, and the file is read again the moment the program is gone rather than left for the folder's monitor: the person is back in front of the screen and expects to see what they wrote. The command is one line, run by `/bin/sh -c` rather than parsed here, because that is where `$PLANETXT_FILE` gets its quoting done and because a person writes a command line best the way they would type it; the file, the line to open on (`0` at the top), the colour of the page and a folder for a swap file arrive in the environment, which is what keeps the command a command - a program that takes a file name is an editor, and `PLANETXT_SWAPDIR` exists because a `.file.md.swp` in the folder of the days is a stranger in the wrong house. One command for every kind of file, deliberately: the editor a person knows is one editor, and the shell is free to answer a day differently from a note if anyone wants it to. What the app suggests loads that editor's own configuration, and the two things the app knows - the colour of its page, and where a swap file may go - are given with `--cmd` precisely so that they are what a configuration overrides rather than what overrides it. The first suggestion passed `-u NONE` instead, which is a stripped editor: colours gone, mappings gone, the window open on a stranger to whoever spent an evening on their colourscheme - a thing the app has no business deciding, its own theme being about the app's pages and not about the program borrowed to write them. Worse, the settings field writes what it holds when it is left, so that bad suggestion was stored in the device's memory on the strength of nothing but a tap outside the box, and a corrected default would have sat unread: a word-for-word copy of a suggestion the app has retired is now read back as the app's rather than anyone's choice, which is the one case where guessing what they meant is safe, and a command even remotely their own is kept exactly as written. The switch is off and the section shows itself wherever a program can be run at all, which rules out a phone and a browser without asking anyone to notice, and it asks nothing else - not even whether a folder is open to hand a file over, which was the one real bug the feature turned up once it was in someone's hands. The settings are a tab in an `IndexedStack`, so they are built at startup while storage is still opening, and nothing tells that page when a folder arrives: a visibility test that consulted the opened folder answered nothing at the moment it was asked and stayed unanswered for the session, so the section was simply gone from a desktop that opened days in the terminal perfectly well, and the report from the person who went looking for it was that there was no setting at all. The folder is asked again where the answer decides something and can only be asked fresh: when a file is opened; until the switch is on, the same terminal is one icon away in the app's editor's app bar, which flushes what it holds and *replaces* itself rather than leaving a second editor alive behind it. And the day's rows ask for themselves: an event, a todo, a log and a note each carry an "Edit in the file" in their menu, which opens the file *on their own line* - the line being what the reader already found where, so it is carried up from the parser rather than guessed at from the screen. The menu answers a long press and a right button alike, since a machine with a mouse has no long press to discover, and a settled todo is given the door even though the two verbs of the day are greyed above it: reading a line where it stands asks nothing of the day. A first version made the day's edit button a menu of the day's chapters instead, which was one widget too many between a button and a file - and a `null` meant "the top of the file" there, which is the value a menu returns when it was dismissed rather than answered, so the item did nothing at all and, a new day having no other line to pick, no day could be started. The button is the button it always was and opens the file at its first line. Leaving is the program's own `:q` and not an arrow, because a page that closes on an arrow kills the program with it and a killed vim leaves its swap file behind to accuse the next session of an intrusion nobody made; the arrow is gone from that page rather than being a lie about what it does, and a program that died within two seconds is worth reading, so the page stays put with its complaint on the screen. The terminal wears the app's theme - the canvas, not the sixteen ANSI colours, an editor having already chosen those - and reads its font from the settings, a family typed rather than listed because this Flutter cannot read a machine's fonts to offer one, and a size on a slider because a size is easier to see than to say; a file already open keeps the letters it opened with, since re-laying-out a paragraph mid-sentence is a thing a person should not have happen to them mid-word. Vim on a machine whose `/usr/bin/vim` is a neovim asked the terminal what colour its background was, found no answer in time, and said `E1568` in the buffer where the day was - and the first fix for it, telling the editor the colour of the page, set the colour and stopped nothing. Neovim asks during startup, before `--cmd` has run, which its own documentation says out loud (`:help ttyfast`: the queries happen early, so `:set nottyfast` in a config happens too late), so no command line however written can prevent the asking, and a terminal drawn inside an app cannot win a race started in its first milliseconds. What stops it is the environment the app hands over: `NVIM_NOTTYFAST`, which is the program's own documented switch for a terminal that will not answer in time rather than a rule invented here, and `COLORTERM=truecolor` beside it, because learning that a terminal paints in 24-bit colour is one of the things those startup queries exist to find out and turning the asking off loses the answer with it. The colour of the page is still said, for what it was always for - the editor's own colours and syntax - and the probe now counts the questions a program asks, because a screen cannot tell "never asked" from "asked and answered too late", which is precisely the difference that was got wrong The packages are `pty2` for the pseudo-terminal and `xterm2` for the screen - both MIT, where the newer `xterm3` is AGPL - and the half of this that needs no window is tested: what a program is told about its file, which files can be handed at all, what the four settings remember, and a real editor on a real pseudo-terminal that draws a day, takes typed keys into a written file, leaves no swap file in the folder of the days, and never prints `E1568`; that last one steps aside where a sandbox refuses `/dev/ptmx`, because a feature is allowed to be unprovable somewhere and a failing test is not
- Writing a description under a todo is something the keyboard does: Enter keeps the indentation of the line it was typed on, and a space typed on a carried marker turns that marker into the indentation of a body - two keystrokes between a todo and a paragraph about it, where it was Enter, then four spaces with a thumb hunting for the space bar while the caret sat at the margin. An empty indented line keeps its indentation too, which is where a body and a list part company on purpose: a blank line inside a body is the paragraph break the person left there, while an empty list item below it is nothing at all - so Enter never walks a person out of a body, the delete key does, the spaces being the whole of a body's being one. The four spaces are not a style: four is what the parser reads as the description of the item above and what the renderer dedents into prose rather than a monospaced code block, so the indentation typed here is what a body is made of - and a line indented deeper than four, a body under an indented item having to be deeper than that item, carries its own depth rather than a fixed four that would pull it back above the thing it belongs to. The space answers its question by asking the line rather than remembering the keystrokes before it: a line that is a marker with its trailing space and nothing else on it, a caret at its end and a space being typed, is the same situation whether the marker came from Enter, from a person's own fingers, or out of the file. Which is also what stops the rule eating the space that *finishes* a marker - `- [ ]` without its trailing space is a todo being typed with that very keystroke, and a formatter that ate it would make a todo impossible to write by hand - and a space arriving inside a composition, which is how Android's keyboard sends one while a word is still being put together, is a word rather than an instruction: a keystroke eaten there is one nobody could undo afterwards. Both rules are in the one formatter the editor already had, which is where the list's rules already lived
- **Week Starts On** in Settings: the day a week begins on, which the month grid, the week review and the date pickers all follow - so the seven days a review counts are the seven days the calendar shows beside it. By default the app's language answers, French on Monday and American English on Sunday; Monday, Saturday or Sunday can be chosen in its place, and the row says which of the two is answering, since a week cut in the wrong place is the reason anyone comes looking.
- Settings on a desktop can name the three things that say light or dark - the file to hear, the regular expression its first line must match, and which theme a match brings - which is how a window learns the desktop went dark when nothing tells it: the embedders ask neither GTK, nor a portal, nor a KConfig, so `system` settles on light on a Linux box and stays there while the desktop around it went dark an hour ago. The three are one rule, so one row opens one dialog that holds all three fields and writes them in one go: a person who has chosen the file has the pattern and the trigger in their head with it, and the fields are drafts until Save precisely so that no frame can wear a theme a half-written rule decided - the file heard under the pattern it is about to lose. The row says the path it holds, or `No file`, and a line appears under it while the rule is a field away from deciding anything, naming the half that is missing, since a theme that never arrives looks exactly like a broken app and nobody looks for their own typo first. A file that is not there says nothing at all rather than answering the negative, which matters most the way round nobody notices first: with the trigger on light, a missing file read as an answer would make it say dark, and a theme out of nothing there is the thing this was written to stop being possible. No file, no pattern, or a pattern that does not compile is the person's own switch answering, untouched. The pattern is required, because a rule that matches everything would set a theme out of nothing, and its case is left to the pattern: `^Dark$` has to be able to mean what it says, so the line is not folded to lower case before being asked, while `(?i)` at the front is read as the setting it means, because Dart's engine has no inline flags and `(?i)dark` is the first thing everyone writes when case should not matter. The pattern field says what today's file would answer under the words as they are typed - `Right now, this pattern makes the app dark` - asked of the file the path field names rather than of the one the beat happens to be hearing, since the field is where a file is being *chosen* and a preview of some other file is worse than none: asked when the name moves rather than on every keystroke, a page of it at most, and on the spot rather than awaited, so a mistyped path onto a mount nobody can reach holds up a dialog's answer rather than looking like a hung app. The same field shuts Save while a pattern that does not compile is still on the screen, because a rule that answers nothing is the same confusion in a nicer hat. `echo dark > ~/.theme` with `(?i)^dark$` and a dark trigger is the whole of the setup; `~` and `$HOME` mean the home folder in the field, and the field says where the app will really look while it is being typed, because the two spellings of a `~` look the same in the box and only one of them means anything. While the file decides, the light/dark switch is greyed out rather than quietly overruled - a switch found to be lying is reported as a bug within a day - and only while it decides: no file or no pattern and the switch is reachable again, and what was picked there is kept untouched, so the dialog's `Use no file` gives back the theme it was left in and keeps the pattern for whenever the file comes back; a Save that rewrote the same path and the same pattern beside a new trigger moved nothing but what the answer means, so it asks nothing of the disk either. None of it is shown on a phone, which already hears its own. The asking is a `stat` of the file once a second, which is what makes a second cheap: the words inside are read only when its stamp or size moved, and every screen is rebuilt only when the *answer* moved, so a script that rewrites `dark` over `dark` on each wallpaper change wakes nothing; flipping the trigger costs no re-read, since the service is about files and the trigger is about themes. It reads on its own beat rather than the days' monitor, for two reasons that are each enough: the monitor works inside the storage root and cannot reach a file in the home folder, and on a desktop it runs on events for the days' folder, so it has no beat at all and a file outside it would be read once, at startup, and never again. The file is read once before the first frame too, so a dark desktop does not open a light window and correct itself. The price is said where it is paid: a file whose words changed with its size and its stamp both left where they were is a file that did not move, which is what one `stat` a second costs instead of a read of every file on the machine
- Solarized, a sixth palette: the published set taken as a set, `base03` through `base3` for the page and its ink and the accents identical in the day and the night, because a pair designed to be read both ways takes its balance from that - a palette assembled from agreeable colours and called Solarized would be a different palette wearing the name. Which tone answers which role is the whole of the choice, and it was measured: the ramp is read from its middle, where the set keeps its ink, so a todo's line and a day of the calendar are `base1` on the dark page and `base02` on the light one, a folded body is the next step and a date the comment tone, which leaves 4.1 to 1 or better for a paragraph on either ground - where reading a title in `base2`, one of the pair's light *backgrounds*, is 12.2 to 1 of cream on near-black and glows. The black that writes text on an accent is the one colour from outside the set - the set's own inks leave the chosen tab's label at 3.4 to 1, and its accents were worked out to be read against the backgrounds rather than to be written on. A palette joins `AppTheme` at the end rather than in the middle: the device keeps the choice as the palette's place in the list, so an inserted one would go on renaming what every folder already chose
- A todo in the backlog shows what is written under it: the first line of its body sits under the todo's own line, in a quieter type, and the rest waits behind a mark that opens on a tap anywhere on the body - the row keeps the menu it always had, so a list where every row does two things on one tap never happened. A promoted idea is often a paragraph, and a row clamped at three lines with an ellipsis was where a body went to be invisible: not shortened, unseen. Opened or folded, it is rendered the way the day renders a description, so a link written under a todo is a link one can follow: one widget, `BodyMarkdown`, does the body of a todo in the pile and the description of a task or event in a day, and what it is handed has the indentation the block shares taken off it, because four spaces are a code block to Markdown and plain prose written under a todo would come back monospace. The todo's own line stays the file's text, mark and all, because the mark is the truth about the line and the editor is a tap away for whoever wants the text itself. A body is quiet while part of it is hidden and in full colour once it is open - a person who has opened a paragraph is a person reading it - and a tap anywhere on a body opens or shuts it, a link inside it being the one part that answers to itself. Only a todo has a body, because the line under an idea is an idea: it stays counted and shown, where a fold that gathered it would have been a rule that stopped counting lines. A body of one line is said whole, with nothing offered to open, since the blank spacing under a todo says nothing and a chevron that opens on spacing is a lie about what is there. Which rows stand open is remembered by a row's words and their body rather than its place in the list, so a line piped in at the top moves the rows and keeps open the thoughts that were open. A ticked todo in the pile reads struck through, as it does in the day it was ticked in. In core, `BacklogLine.body` and `BacklogLine.hasBody`: a reading already stepped over every indented line to know where the next line of the file began, so it says what it stepped over at that moment rather than having the file read again once per row
- `planetxt-cli backlog append` lets the shell write to the pile: the lines it hands in on stdin join the end of the backlog file, which - folders and all - is written when the folder has never gathered one. Nothing is interpreted on the way: a shell that means a todo writes `- [ ]`, and the line arrives as it was written, its indented body included, because a pile other programs write to is read by their rules as much as by the app's. The file is the one the app reads, the folder's `backlog.file` word and all, and a word naming a place outside the root stops the command instead of quietly filling a second pile nobody knew about - which is what the app does with the same word, and why: a line lost between two files is not worth an argument about which file was meant
- `planetxt-cli backlog list` says what waits there: the ideas under **Ideas**, the todos under **Todos without a day**, every line as the file holds it - a mark another program left is not the cli's to strip. `--ideas` or `--todos` asks for one kind, `--show-done-todos` brings back the ticked ones, which are dealt with but still in the file, and a pile that is not there yet says nothing and succeeds. `--count` prints a single number and nothing else, which is what a shell prompt has room for, and `--ideas --count` is the very number the tab's red dot carries: the count comes from the same core the app counts with rather than a second rule that would drift - which is as far as a prompt can be trusted, since the app notices a line piped in within half a minute and a prompt finds out when it next draws itself
- A fourth tab, the Backlog: the pile of what has no day yet, which is one plain Markdown file - `dailies/backlog.md`, or wherever the config's `backlog.file` puts it inside the storage folder - and the two kinds of line it holds. An **idea** is a line nobody has turned into anything yet; a **todo**, `- [ ]`, is actionable and has no day because no day was chosen for it. The rule subtracts, so another program may pipe raw lines in and nothing it sends is quietly swallowed: a header is structure, a todo carries what is written under it, and everything else is an idea - a bullet, a note or a log another tool marked, a line written behind `>>`, which hides nothing here because this file is itself the place things go to wait. Ideas are counted, and the count rides the tab as a red dot - on every tab and from the first frame, and read again when the app comes back or the monitor finds the file moved, which is how a line written by a shell has its dot the same second. Todos are counted nowhere: having no day is a decision, and a dot nagged at for a week stops being believed
- An idea's menu makes it a todo, which is the line's way out of the nagging, or takes it out of the file; a todo's menu gives it a day, or takes it out. Giving a todo a day is the day's own picker - opened on today, where a postponed todo's picker opens on tomorrow - and the day's own way of taking a line: the todo arrives in that day's todos chapter with whatever was written under it, the chapter and the day itself written from the template when the folder did not have them, and **nothing stays in the pile to say where it went**, since a line kept there would read as unprocessed and nag for the todo it reports. The day is written first and the pile second, so the todo is never in neither place; a pile that moved under the second write leaves it in both, and says so. An idea that carries another program's mark - `- &`, `- !`, `- @09:30` - says so where "Make it a todo" would stand, greyed with its reason: two marks on one line mean nothing, and the mark it has belongs to whoever wrote it, to be taken to a day that reads it. A ticked todo's "Give it a day" is greyed the same way. A delete asks no question - triage happens forty times in a sitting - and the words that say it happened carry Undo, which writes the line back where it stood, with its body: a todo deleted from the pile and not its body would hand the body back as two nagging ideas. An edit whose line has moved since the read is refused rather than written on the strength of an index that is no longer true: the file is read again, shown as it stands, and the tab says it was overruled. The `+` writes a line at the end of the file and the count moves in the same breath. "Edit the file" opens the whole pile in the editor, where a save that would land on lines piped in since is refused and the version that lost is kept beside the file as a copy, and a row's "Find it in the file" opens the same door on *its* line: the file is brought so that line stands on the screen and the caret waits at its start - looked for by its words in the file as the fresh read has it, because a line piped in above moves every line below it down - which is the looking-for the jump was meant to spare. The keyboard stays away until asked for: one is sent to a line to read it
- The search reads the pile too: a word written in the backlog answers as **Backlog** and opens the file on the line it was found on, because the pile is one file rather than a shelf of them and a hit in it is a line of it. It is searched as the file it is rather than as the tab's two lists - a word may sit in a chapter's header or in a line another program marked, and neither is less of an answer for not being an idea - and its hit stands after the days and before the notes, where a file of lines that were never filed anywhere belongs
- A long press on a todo opens its menu: "Hide" puts that one line aside behind `>>`, where the day keeps it to read and shows it nowhere, and "Postpone" asks which day should take it, moves the todo there with what is written under it, and leaves where it stood the line `>> moved to 18.12.2026 - [ ] Call the plumber` - the day's answer to where the todo went, written to be seen. A todo the day is done with gets its menu too, both entries greyed and the reason under them. Each of the two says what it did, with Undo beside it: a hidden todo comes back from behind its marks, a postponed one travels home and its note becomes its line again
- A line the app writes into a day it has not read - quick add, an event shared in, todos carried over, `planetxt-cli append` - first grows the chapter it belongs to, when that day lost it: only the headers the folder's own template and pattern agree on, at the level the template holds them, and in the template's order; the line then lands among its own kind instead of at the end of the file, where the readers count it as prose
- The day editor speaks of chapters only when one is gone: a day that lost a header shows a row over the text, one chip per chapter naming the line its header stands on or that the day holds none, beside a "Fix headers" button that writes into the text the headers it lost - seen before any of it is saved, and offered only for the chapters the settings can answer for; once the text holds them the row is gone again, so a day in order hears nothing of its own shape. The Settings dialogs of the template and of the four patterns say the same while they are typed, naming the template line a pattern answered with, so a chapter a day cannot be grown is said where it is mended rather than where it is missed
- `planetxt-cli config check` reads the day a folder's words add up to and says, chapter by chapter, whether a program may write it, naming the template line each pattern answered with; it writes nothing and ends on 0 when the four chapters stand where the patterns look for them, 3 when some do not
- The settings that describe the files travel with the files, in a config folder of their own - `planetxt/conf.json` and `planetxt/templates/daily.md`, or the same under a dotted `.planetxt/`, which readers try first and the app never creates: Android hides a dotted folder from its storage, and a setting no sync tool carries is no setting worth having. The conf says where the days live, how their files are named, which headers name the chapters and whether unmarked lines are notes only in the notes chapter; the template of a fresh day is prose among prose. They answer for every device and the cli alike, unknown keys included and kept where they sit; Settings edits write them, and where the folder has no config folder the device's own settings still stand, until a first edit gives the folder its voice
- Plain text files under `notes/` join the notes list and the search when the config's `notes.includeReadOnly` asks for them, gitignore-style - `mindmaps/`, `*.txt`, `!drafts/` to take a pattern back; each opens read-only in a plain viewer that keeps its indentation, and the app never writes in one. Renaming, archiving and deleting are the folder's own business rather than the file's, so those three work on a text file as on a note of the app's own: a rename edits the whole name as it stands on disk, extension included, though within the file's own kind - a text file keeps an extension that is not `.md`, since that would hand it to the editor. A name no pattern asks for leaves the file on disk and out of the list, which the app says out loud as it renames. Hidden files and folders never show, whatever their extension
- The carry-over dialog offers a third choice, "Copy and hide": the todos arrive on the selected day and their lines are put aside behind `>>` where they were, kept in the file to read and shown nowhere
- A line put aside behind a `>`, `> - [ ] Book tickets`, is out of the day: no row, no count, no dot on the calendar, no carry-over - it stays in the file to read there and find by a search, and shows as a quotation everywhere else; `>>` puts its whole block aside, the items indented under it included
- Settings: a Custom Dailies Folder, to keep the day files anywhere inside the storage folder - even within `notes/`, where they then read as notes in the list and the search too
- The cli has no config file: it hears what a folder of files *is* from the folder itself - `planetxt/conf.json` and `planetxt/templates/daily.md` - and asks the machine for one fact only, the root it works in: `--root`, else the `PLANETXT_ROOT` environment for the cron line no desktop app ever ran on, else the root the desktop app was told to keep (`--no-app-prefs` leaves that unread). The days are found wherever the folder's conf says they live, wherever the app's Custom Dailies Folder put them
- `planetxt-cli replace --notes` makes one part of a day hold exactly what the shell hands in, and `--clear` empties it - the chapters around it stand untouched
- `planetxt-cli append --todos` and its part flags let the shell hand a day its lines - a todo, an event, a log, a note - and they land in the day's own chapters, described lines under the item above; `--force` first writes a missing day from the app's template
- `planetxt-cli agenda` prints a day the way the day view shows it - the hour and its events, the todos with their boxes, the logs and the notes - from any shell, reading the very files the app writes; `--date` picks the day and the part flags which parts of it
- `planetxt-cli`, a command line built on the very logic the app follows; for now `planetxt-cli version` says which PlaneTxt it speaks
- An event's description holds several paragraphs: whatever is indented under `- @09:30 Team standup` belongs to it, empty lines and all
- A task, or another event, written inside a description is a todo or an event of the day besides, and keeps what is indented under it
- `- !` says a line is a log and `- &` that it is a note, wherever the line sits: in the open, or inside the description of an event
- A todo, an explicit log or a note keeps whatever is indented under it and shows it under its line, the way an event always did
- A todo that is carried to another day takes its description with it, and the refill dialog shows it
- An event with no time, `- @ Birthday of Sam`, that runs the whole day
- The events of a day stand in the order they were written, the ones with no time above the timed ones, in the day, the week review and the widget alike
- Quick add: an "All day" box for an event of the whole day, which leaves the hour alone
- Settings: the morning hour that reminds of the events of a whole day, or none at all
- An all-day event shared from a calendar comes in as an event with no time, rather than one starting at midnight
- In the editor, pressing Enter after an event line carries its `- @` marker on to the next line
- Settings: a pattern for the notes chapter, and a switch that keeps the lines with no marker in it alone, so the rest of the day is prose rather than a note

### Changed
- The quick add's log writes its hour the way a day reads one. It wrote `- 14:32 plumber came and went`, which is a log only for as long as the chapter it stands in says so: the hour was prose the reader was asked to trust, the logs list showed a number nobody typed, and a day whose Logs chapter the pattern no longer names lost the line to the notes. It writes `- @14:32 plumber came and went` now, which says what it is by the mark the parser reads an hour by, so the day lists the thing among its events at the hour it happened while the file keeps it in the logs chapter, where a thing that happened is kept. That pair is the choice the shape was made for and not an oversight: a line of a day is read by its mark and not by the chapter it stands in - a rule with a test of its own - so the file is a log and the screen is an agenda, both true of the same line, and a person who wants the thing in the day's logs list unticks the hour and gets `- ! text`, the mark for a thing that happened whose hour nobody wrote down. Which hour is never asked: the box offers an hour, not a picker, because the person is writing down a thing that happened rather than arranging one, and the hour wanted is the one on the clock as the line is written. A log with no hour is left without one rather than given an invented one, which is why unticking the box writes `!` and no time rather than the hour of ten lines ago
- A long description under an event or a todo in a day is shown as its first line with the rest behind a mark that opens on a tap anywhere on it - a paragraph under an event used to push the todos below it a screenful down, which is the part of the day a person was at the day to see. A day folds later than the pile does, at four lines rather than two: a day is six lines someone came to read, and the tail of a short description is the part worth reading, so a description of a line or two stands exactly as it did and says nothing about folds. A description long enough to fold answers to itself, so tapping it opens it rather than ticking the todo it describes; a short one is no target and still ticks the row it stands in, exactly as it did. The row, the checkbox and the long press are untouched
- Settings: a **Backlog File** field, beside the Custom Dailies Folder, for the file the lines with no day wait in. The word is kept in the folder's own config, as every word that describes the files is, and nowhere on the device - not even a copy: the pile is one file that other programs write to, not one file per device looking at it, so a folder whose config could not be written has not been told at all and the app says the pile stayed where it was rather than letting a word that went nowhere look like a move. A file outside the days' folder is allowed and marked, with the reason said while it is still being typed: the app watches the days' folder, so a line another program writes further out is heard of when the app next looks, not at once
- The backlog file ends with a line break, whatever the app did to it: quick add, a line made a todo, a delete, an Undo. Not for tidiness - this is a file other programs append to, and a shell's `>>` writes after the last byte rather than after the last line, so a last line left without a break of its own would take the piped line into itself, and one thought swallowed into another is the one thing a shape every program can read exists to avoid
- The day logic - parsing a day, editing its items, naming its files - now lives in `packages/planetxt_core`, a plain Dart package that a command line can build on as the app does; nothing a day holds or shows changed
- The tab bar is Material 3's own widget now: the chosen tab sits in a pill of the theme's primary, the rest keep the palette's dimmed foreground, and every label is still shown beside its icon - which is the point of the change, since the Material 2 bar hides the labels of the tabs nobody is on as soon as four ask for room, and a tab that carries the count of waiting things needs both the room and the label. What the new widget would have taken from a theme - `secondaryContainer` for the pill, `onSecondaryContainer` for the icon, tones none of the ten palettes name - the app now names itself
- Notes' "Add Note" button floats in the corner of the list instead of standing in a row of its own above the tab bar, which gives the list the 88dp that row used to hold: a row and a half of notes that used to need a scroll
- A chapter now holds the chapters written under it, so a line under `## Yesterday`, itself under `# 📝 Logs`, is a log where it used to be a note

### Fixed
- A note filed as `2024.md.notes.md` was called *2024notes*: `NoteFile.fileName` took out every `.md` in the name rather than the one at its end, which is the only one that was ever the extension
- The month calendar and the date pickers no longer disagree about where a week starts: the grid was given Monday hard, while a picker asks the language it is drawn in - Sunday for English - so the week in the grid and the week in the picker were not the same seven days. The week review, which found a Monday by hand, counts the same seven as both now.
- Opening a page from the app's screen no longer throws `There are multiple heroes that share the same tag within a subtree`, once per frame of the movement: the pile and the notes both float a `+`, both were left the framework's default tag - which is one tag for every button left that way - and the tabs are mounted together, so the two buttons stand in the one screen. Nothing is heard while the screen only sits there: a button is looked for by its tag when a page begins to move, which is why it came out on opening the editor from the pile rather than on drawing the pile
- The day's text is no longer cut off a finger's width above the tab bar: the padding that held it off the bar stood around the scroll view rather than inside it, so the band below it stayed bare on every day, however full - now the day runs down to the bar and the same 16dp waits at the end of the scroll, where clearing the last line is the point
- The app starts on a Linux without `xdg-user-dirs`: no documents directory no longer stops the storage folder from opening - the support directory, then the storage folder itself, hold the caches
- Sharing, importing or quick-adding an item lands at the end of its chapter, no longer between an item and the lines written under it, and sharing nothing leaves the file as it was

## [2.4.0] - 2026-12-08

### Added
- Todos, logs and notes show their Markdown rendered - bold, italic, code - and their links open in the browser, in the day view, the week review and the carry-over dialog. A done todo keeps its links struck through ([#5](https://github.com/brvier/PlaneTxt/issues/5))
- The interface speaks the device's language: English and French for now, dates and the home screen widget included. Its texts live in `lib/l10n/*.arb`, ready for more languages ([#6](https://github.com/brvier/PlaneTxt/issues/6))

### Fixed
- Text in Persian, Arabic or Hebrew reads right to left, mixed with English words in the right order: each line of the day view, the notes list, search and quick add follows its first letter, and the editor follows the language most of the text is written in ([#7](https://github.com/brvier/PlaneTxt/issues/7))

## [2.3.0] - 2026-10-25

### Added
- The conflict banner now resolves conflicts: both versions of a file changed in two places at once are compared line by line, and the current one, the copy, or both are kept ([#3](https://github.com/brvier/PlaneTxt/issues/3))

## [2.2.0] - 2026-10-23

### Added
- Settings: the name given to each day's file, from a template such as `YYYY-MM-DD-Agenda`. The days that already have a file keep it ([#1](https://github.com/brvier/PlaneTxt/issues/1))
- Events show their Markdown rendered - bold, italic, code, lists - and a link in an event or its description opens in the browser ([#2](https://github.com/brvier/PlaneTxt/issues/2))

## [2.1.0] - 2026-10-11

### Added
- Search across all days and notes, ignoring accents
- Week review: todos done, still open and carried over, and the week's events
- Each morning, an offer to carry over the todos left open on previous days, grouped by day, moved or copied
- Swipe between days, a Today button, an empty day with "Start the day", and the selected tab kept
- Tick or untick a todo with one tap in the day view
- Notes: collapsible folders, sharing, and archiving to `archives/` with undo
- Save a shared text as a new note
- Reminders: adjustable delay or off, and tapping a reminder opens its day. On Linux, event reminders while the app is open
- Widget text size setting
- Edits made outside the app are detected before saving, with a choice to keep either version or both
- Conflict copies left by Syncthing, Nextcloud or Dropbox are reported
- The first launch offers to pick a synced folder, and an unreachable storage folder is reported until it is selected again

### Changed
- Event reminders no longer ask for exact alarm access, and the notification permission is asked once
- Logs no longer contain the user's text (event titles, todos, shared content): counts, dates and ids only
- Android backup is disabled: files live in your folder, or in the app's private storage by choice
- Debug tools are hidden behind a long press on the version, and widget settings only show on Android
- Store icon, screenshots and feature graphic now show the PlaneTxt name

### Removed
- Unused `USE_FULL_SCREEN_INTENT` permission
- Unused files from `assets/` (about 800 KB) are no longer bundled in the APK

### Fixed
- Creating a note no longer overwrites an existing one, and accented letters are kept in note and folder names
- The last keystrokes are saved when closing the editor or leaving the app
- An unreadable file is no longer treated as missing and overwritten with the template
- Todos and events are recognized in files with CRLF line endings, and `[X]` counts as done
- Writes to a SAF folder are atomic, and interrupted writes are recovered
- Carry-over writes the target day before removing the todos from the source days
- ICS import: descriptions stay under their event, no duplicates on re-import, TZID time zones, folded lines, VALARM ignored, and the import is saved after the dialog closes
- A shared text that is not a calendar opens quick add instead of "Invalid ICS", and the imported day opens
- Editor: Bold button, new todo unchecked after Enter, a list ends on an empty bullet, markers at line start, readable hints
- Event descriptions are no longer repeated in notes
- The widget reads the default storage where the app writes it (`app_flutter/Org`)
- Quick add places an event after the last event's description, and dates outside 2000-2100 are ignored
- Tapping a reminder shows its day even with an editor open
- Ticking a todo shows at once, and writes to the same day are queued

## [2.0.1] - 2026-09-17

### Fixed
- `pubspec.lock` matches the pinned Flutter 3.44.6 again, so builds with `--enforce-lockfile` (F-Droid) succeed. CI and releases now enforce the lockfile.

### Added
- Release workflow builds the Play Store app bundle (AAB) as a workflow artifact.

## [2.0.0] - 2026-09-17

### Changed
- Renamed from Planova to PlaneTxt, as the Planova name was already used by a similar product. The application id is now `fr.rvier.planetxt` on Android, iOS and Linux, so existing Android installs do not upgrade in place: install PlaneTxt, then point it at the same storage folder. On Linux, preferences are copied from `~/.local/share/fr.rvier.planova/` on first launch.

## [1.4.4] - 2026-09-13

### Changed
- Split APKs now carry a per-ABI versionCode (base code x 10 + 1 for armeabi-v7a, + 2 for arm64-v8a, + 3 for x86_64), as required by F-Droid. The AAB keeps the base code.

## [1.4.3] - 2026-09-12

### Fixed
- App label is now "Planova" instead of "planova"
- The APK no longer embeds the Play Store dependency metadata signing block, which F-Droid rejects

## [1.4.2] - 2026-09-11

### Added
- Fastlane metadata, description and phone screenshots for the F-Droid and IzzyOnDroid listings
- GitHub Actions release workflow: builds signed per-ABI APKs on every version tag and attaches them to the GitHub release
- Screenshot generation script with demo data (`tool/screenshots/`)

### Changed
- README rewritten with screenshots, feature list, build instructions, updated roadmap and a link to the Omarchy shell plugin
- MIT license added, Android build artifacts untracked

### Fixed
- Android build: pin androidx.work to 2.9.1 so home_widget compiles again (JVM target mismatch with newer WorkManager releases)

## [1.4.1] - 2026-07-15

### Fixed
- Refill now saves reliably by using the view's context instead of the dialog's, which unmounts before the async saves complete

## [1.4.0] - 2026-07-13

### Added
- Progress banner while the app builds its cache on first launch or after changing the storage folder

### Changed
- Custom storage folder on Android now uses the system folder picker (Storage Access Framework): syncing with Syncthing, Dropbox, etc. works without any special permission
- Files on SAF folders are read in bulk (one directory query per batch): full startup goes from about a minute to under 3 seconds on a 300-file folder
- Notification review reuses in-memory content instead of re-reading every daily file
- INFO logs are enabled in release builds to allow on-device diagnostics
- Repository caches moved to app-private storage, so they are no longer synced along with your notes
- File monitoring falls back to periodic polling on SAF folders (native events are used elsewhere)

### Removed
- "All files access" (MANAGE_EXTERNAL_STORAGE) and legacy storage permissions, per Play Store policy

## [1.3.2] - 2026-07-13

### Fixed
- **Data loss on Android restart**: the startup disk cache is now flushed after every save (debounced) and when the app goes to background, so edits to past days survive a process kill; the editor and day selection re-read files from disk before use, so a stale cache can no longer overwrite newer file content
- Atomic file writes (temp file + rename) — a crash mid-write can no longer truncate a markdown file
- Repository cache revalidates file mtime, so edits made by external tools are picked up instead of being silently overwritten on the next save
- File monitor notifies the UI of external changes and deletions (including past dates), not only the notification scheduler
- "Saved" confirmation is now only shown after the write actually succeeded; save/autosave failures show an error and keep the content marked as unsaved
- ICS import: UTC timestamps (`...Z`) are now correctly converted to local time
- ICS import: merging events into a day no longer drops the day's existing events

### Changed
- Release builds are signed with a dedicated upload key via key.properties (Play Store)
- Refill dialog now offers undone todos from all previous days (was limited to the last 30), sorted from most recent to oldest
- Calendar cells and daily sections use the provider's memoised parse cache instead of re-parsing markdown on every rebuild
- Event notifications and home-widget updates are debounced after saves instead of running on every 500ms autosave
- Saving a note updates the list in memory instead of re-scanning the whole notes directory

### Added
- Unit tests for markdown parser, ICS parser, daily content helpers and storage service
- GitHub Actions CI (analyze + tests)

### Removed
- Dead code: unused FileProvider, EventProvider and embedded DailyEditor

## [1.3.1] - 2026-07-04

### Changed
- Add builtInKotlin and newDsl Gradle flags (Flutter migrator)

## [1.3.0] - 2026-07-04

### Added
- Today-priority startup load with per-file parse caching
- Adaptive launcher icons (Android)
- Native file-system watching for daily files (inotify), with polling fallback

### Changed
- Faster startup: notification init and permission request deferred after first paint
- Theme and settings load synchronously (no more loading spinner)
- Disk cache JSON encoding/decoding moved off the UI isolate
- File scanning uses async I/O instead of blocking sync calls
- Event notifications are only scheduled for today and future dates
- Refactor daily content helpers
- Upgrade Flutter plugins (file_picker 12, flutter_local_notifications 21, flutter_timezone 5, device_info_plus 13, home_widget 0.9, timezone 0.11, package_info_plus 10)

## [1.2.0] - 2026-04-27

### Added
- Android widget with auto-refresh via boot receiver
- ICS intent sharing
- Event notifications
- Themes, styles and application icon
- Auto-indent in text editor and quick-add modal
- Sort notes by modification date (most recent first)
- Linux platform support

### Changed
- Extract preferences screen into dedicated sections (debug, header patterns, storage)
- Introduce base repository shared by daily and note repositories
- Improve daily loading and ensure file is loaded before use
- Refactor text editor, file provider and preferences screen
- Improve notifications

### Fixed
- Remove duplicate bullet on android widget tasks
- Widget refresh and android alarm updates
- Todo handling in editor
- Custom storage path loading timing issue

### Removed
- PlanovaSAAS backend + frontend prototype
