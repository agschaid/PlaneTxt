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
