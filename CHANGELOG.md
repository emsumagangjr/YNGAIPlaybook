# Changelog

All notable changes to YNGAIPlaybook are documented here. The version in `VERSION` and in the header of `guides/epic-workflow.md` is kept in sync with the latest entry.

---

## [1.21.0] — 2026-12-05

The grouped Spaces sidebar installs on Herdr app 0.1.20, whose sheet layout draws its sidebar differently: `yngorch` now works out which shape the app's own layout has and applies the grouping to it (emsumagangjr/YNGAIPlaybook#196).

### Added
- `templates/herdr/yng-sheet-side/`: a whole clone of Herdr app 0.1.20's `sheet-side` mod (`agents.js`, `main.js`, `menus.js`, `sidebar.js`, `spaces.js`), its `mod.json` carrying `cloned_from` `sheet-side` `0.1.20`. Only `spaces.js` is changed: the project grouping `yng-spaces` adds (`ordered`, `bareRoot`, `projectHead`, `headed`, the folding, the header's letter mark) is ported into its `SpaceList`. The 0.1.20 look stays: the Spaces heading, "+ New space", the search row, and the rail when narrow. The space menu still opens from Herdr's own `sheet-side`.

### Changed
- `yngorch` (`.ps1` and `.sh`), step 7: on every install and reinstall, it reads which shape `<app home>/layouts/main.json` has before writing anything. A block of Herdr's own `spaces` mod (the app up to 0.1.18) works as before: `yng-spaces` installed, that block pointed at it. The sheet layout (0.1.20), a block whose content is `"mod": "sheet-side"` with `"props": {"part": "spaces"}`, gets `yng-sheet-side`, and `yng-main.json` is the app's `main.json` with **only that block** pointed at it; the `top`, `agents` and `foot` parts stay on Herdr's `sheet-side`. Any other shape is a `warning` naming the file, and nothing is written, the mod included (before, the mod was copied anyway). The switch to `yng-main` and its `note` follow as before. Spec R63.4 and R63.6.
- The "Herdr has moved on" note compares the app's version with the `cloned_from` of the mod that was actually installed, and names it.
- A machine counts as having a sidebar, for re-asking a kept `spaces-view:` (R63.2), when either `mods/yng-spaces/main.js` or `mods/yng-sheet-side/spaces.js` is in the app's home.
- Guide section 26, INSTALL, the config template's `spaces-view` comment and the root folder's README template describe both shapes.

### Decisions
- Recorded in `docs/specs/yngorchestrator/decisions.md`: pointing the 0.1.20 Spaces block at `yng-spaces` was refused because it would lose the sheet look; pointing the whole sidebar at the clone was refused because it would freeze the `top`, `agents` and `foot` parts at 0.1.20.

### Notes
- Checked: both installers' step 7 run against four app homes (the old shape, the real 0.1.20 `main.json`, a third shape, and no `main.json`), reporting the same words; for both shapes the two installers write byte-identical `yng-main.json` files, each differing from the app's own by exactly the one `"mod"` line, with CRLF line endings kept (and, for the sheet shape, a missing final newline). The ported `SpaceList` was driven in Node with Herdr's modules stubbed: projects gathered under headers with the root first, the moves it asks Herdr for, folding with the active space kept, and the rail drawing rows only. On YNGDev (Herdr app 0.1.20), the branch's `yngorch.ps1 -SpacesView project` from `F:\YNGAIPlaybook` installed `yng-sheet-side` and wrote `yng-main.json`; `herdr-app do layout.switch '{"name":"yng-main"}'` answered ok, `herdr-app status` showed `"layout": "yng-main"`, and `herdr-app shot` showed project headers with their letter marks. Not checked: `yngorch.sh` end to end on macOS/Linux.

---

## [1.20.0] — 2026-12-04

An install asks about the Spaces sidebar again when the machine it is running on has none, so a second machine is grouped without anyone having to know the flag (emsumagangjr/YNGAIPlaybook#191).

### Changed
- `yngorch` (`.ps1` and `.sh`): a kept `spaces-view:` is **put as a question again** when the machine shows the value did not take — no flag given, the Herdr app on PATH, a console to ask in, the value not `project`, and no `mods/yng-spaces/main.js` in the app's home. That is the second machine, and the install that had no console and so wrote nothing: the config said one thing and the app's home another, and nothing in the output led anywhere except a `kept` line. A kept `project` is never asked about, because step 7 installs it anyway. Spec R63.2.
- **Enter keeps the kept value** on such a question, rather than answering `herdr` as a first ask does (R63.3). Declining a second time therefore leaves the config byte-identical, and a hand-typed value that is neither `project` nor `herdr` is not lost by pressing Enter; typing `herdr` still answers `herdr` outright. The question says what the config holds and that this machine has no sidebar, so it reads as a repair and not as the installer forgetting an answer.
- Keeping the value reports `kept … (yours, asked again)` — distinct from a plain `kept`, so the output says a question was put. A changed answer reports `wrote … (your choice, was <old>)`.
- `<app home>` and whether it holds a sidebar are now read once, beside the `herdr-app` detection, and used by both step 3's question and step 7's install, so the two cannot disagree about what is installed.
- Why: 1.19.0 made `-SpacesView` override a kept value, which fixed the second machine only for someone who already knew to pass the flag. A reinstall still said `kept` and asked nothing, which is what it had always done and what it had just been told to keep doing.

### Decisions
- `launcher:` keeps the older rule on both counts — never overridden by its flag, never asked again. It changes where every run opens, and nothing on the machine can show that a kept launcher did not take, so there is no equivalent of a missing sidebar to notice. Recorded in `docs/specs/yngorchestrator/decisions.md`.
- The question returns on every install that meets the five conditions, so a person who means `herdr` and keeps the Herdr app installed is asked once per install until they are not. Enter is one keypress and writes nothing; an explicit `--spaces-view herdr` silences it only until the next install. A value that stops the question for good was considered and left out: it is a third value for the key, and the one documented command already puts a grouped sidebar back.

### Notes
- Checked on both installers across nine cases (a declined value with no sidebar answered both ways; a declined value with the sidebar present; a kept `project` with no sidebar; no Herdr app; no console; the flag given; a first ask; and an invalid kept value answered with Enter), with the question function driven through its own inputs to confirm Enter keeps `herdr`, `project` and an invalid value alike while `herdr`, `y` and `project` answer outright. Both installers print the same words, ask in the same cases, and leave the same config. Not checked: a full install run end to end on either platform.

---

## [1.19.0] — 2026-12-04

`-SpacesView` / `--spaces-view` writes over a `spaces-view:` already set, so a machine that declined the grouped Spaces sidebar once can be grouped by running the install again (emsumagangjr/YNGAIPlaybook#191).

### Changed
- `yngorch` (`.ps1` and `.sh`): the flag now **overrides a kept `spaces-view:` value**. Given and differing, it is written over and reported as `wrote`, naming what the value was (`spaces-view: project (from -SpacesView, was herdr)`); given and agreeing, or absent, the value is `kept` and nothing is written, as before. A value that is neither `project` nor `herdr` still stays with a warning when no flag is given, and is now written over like any other when one is — so a config a person hand-edited into a typo is repaired by the flag instead of needing the file opened. Spec R63.2.
- Writing `herdr` over a `project` adds a `note` that an installed sidebar is left where it is, with `herdr-app do layout.switch '{"name":"main"}'` to go back. The value only ever stopped the reinstall (R63.4) and still removes nothing; the note says so at the moment a person would otherwise expect the sidebar to disappear.
- Why: `spaces-view:` is written once and never changed by a later install, which is right for an install that did not ask — but it left no way to change the key except editing `.yngaiplaybook/yngorchestratorconfig.yml` by hand. A reinstall on a second machine, where the question was declined or never asked (an agent or script install writes nothing and prints a note), reported `kept` and ignored the flag, so the sidebar never arrived and the output said so only in passing.
- INSTALL (both the agent's install notes and the `spaces-view` setting), guide section 26 and the config template's `spaces-view` comment say the flag overrides, and that this is the one key where it does. README is unchanged: its one mention of the key never stated the older rule.

### Decisions
- `launcher:` deliberately keeps the older rule and is **not** overridden by `-Launcher` / `--launcher`: it changes where every run opens, which is a person's standing choice about their machine, not a display setting that can be looked at and changed back with one command. Recorded in `docs/specs/yngorchestrator/decisions.md`.

### Notes
- The branch is checked on both installers across seven cases (no value with and without the flag, a kept value the flag agrees with, a kept value it differs from in each direction, a kept value that is neither, and no value with no flag and no console), with `set_config_value` / `Set-ConfigValue` confirmed to replace an existing `spaces-view:` line rather than add a second one, and to keep each line's own ending. Both report the same words in the same cases. Not checked: a full install run end to end on either platform.

---

## [1.18.0] — 2026-12-04

The Herdr app's Spaces sidebar can gather every run under the project it belongs to, and `yngorch` offers it during the install (emsumagangjr/YNGAIPlaybook#191).

### Added
- `spaces-view: project`: the Herdr app's Spaces sidebar draws one header per project — that project's own mark and its name — with its spaces under it, the project's root leading them when they are first gathered and in whatever order they are dragged into afterwards — so a person running Epics across several projects reads which project each run belongs to, instead of one flat list of worktree names. Click a header to fold its project away; the count says how many are hidden. `spaces-view: herdr`, and an absent or empty key, leave the app exactly as it ships. No run reads the key: it is the installer's, and shapes nothing the orchestrator does.
- `templates/herdr/yng-spaces/` (`main.js`, `mod.json`): a clone of the app's shipped `spaces` mod, changed in four places, each named in its header comment. Herdr's own rule nests a worktree space only under its **main checkout's**, which never fires on this pattern — `<project>/.bare` beside its worktrees has no main checkout, so every space in it is a linked worktree. So: every space in a repository goes under that repository's header, main checkout or not; a space at a project root, which Git calls no repository, is keyed to its worktrees' project through `<root>/.bare`; a header is drawn per project and folds on click, the space in use staying shown even when its project is folded; and a project showing only its own root keeps its single row, with no header to say its name twice.
- `yngorch` (`.ps1` and `.sh`): `-SpacesView` / `--spaces-view project|herdr`. While the config has no `spaces-view:` value, it writes the flag's value, or else asks — only when the Herdr app is found and it runs in a terminal it can ask in. **Enter declines**: the install writes outside the project being installed, into the app's own home, and changes what the person is looking at. Run by an agent or a script, it asks nothing, writes nothing, and prints a note naming the flag. A value already set is never changed; one that is neither value is kept with a warning.

### Changed
- Step 7 of both installers, which already installs `yngv` and `yngboard` per user, also installs the sidebar when `spaces-view: project`: `templates/herdr/yng-spaces/` into `<app home>/mods/yng-spaces/`, and `<app home>/layouts/yng-main.json` built from the app's **own** `layouts/main.json` with its one `"mod": "spaces"` reference changed. `<app home>` is `HERDR_APP_HOME`, else `~/.config/herdr-app`. Without `herdr-app` on PATH, or before the app has ever run and written its home, it writes nothing and reports `skipped`, naming what to do. Per user and not per project, so every project opened in the app is grouped, whichever project the install ran from.
- The install sends `herdr-app do layout.switch '{"name":"yng-main"}'` and does not check it, then prints that command as a note. `herdr-app` answers the console it was started from: a script capturing its reply gets nothing, or a panic on the closed pipe, whether or not the window is open — so the install says the command that always works rather than claiming an outcome it cannot see.
- Herdr replaces its own mods and layouts on every start and never touches a clone, which cuts both ways: the sidebar survives every Herdr update, and does not gain what Herdr adds to its own sidebar afterwards. Where the installed app's version differs from the mod's `cloned_from.version`, the install prints a note saying so.
- `yngorch`'s Herdr app `found` line names `spaces-view: project` beside `launcher: herdr-app`. The config template's `spaces-view` setting and its placeholder (`# spaces-view: project | herdr`), INSTALL (including what an agent doing the install asks the person), README and the new guide section 26 describe the two values, what is installed and where, the question, and the one command that goes back. The spec gains R63 and R64.

### Decisions
- Refused, in `docs/specs/yngorchestrator/decisions.md`: one space per project with a tab per run, which is the app's own model for it, because it would change what every run opens and mean consolidating the spaces a person already has; shipping the `yng-main` layout as a file, which would go stale against the Herdr it is installed beside; patching a freshly cloned `main.js` instead of shipping a whole one, which fails silently between versions; reading `herdr-app do`'s reply to report whether the layout was shown; installing without asking; and a `spaces-view: herdr` that removes an installed sidebar.

### Notes
- Nothing of Herdr's is changed or removed, so going back is one command: `herdr-app do layout.switch '{"name":"main"}'`. Setting `spaces-view: herdr` afterwards stops the reinstall and removes nothing — another project's install may have put those files there, and they are the person's once written.
- The layout is written with `awk`, not `sed`, each line's own ending put back — the idiom `set_config_value` already uses. GNU sed on Git Bash reads in text mode and drops every CR, which would have rewritten the whole of the app's file as well as the one reference it was asked to change.
- Checked on Windows against Herdr 0.1.18: both installers fresh and on a reinstall, with the flag, with a kept value, with a flag contradicting a kept value, with a bad flag, with `HERDR_APP_HOME` pointing elsewhere, and with the app home absent; both writing byte-identical files, each differing from the app's own layout by exactly the one `"mod"` line; and the sidebar itself in the running app, grouped, and folded with its count. The interactive question, the version-mismatch note, and both installers on macOS/Linux are for a person to run.

---

## [1.16.0] — 2026-11-25

The hand-back page becomes the **run board**: the same file, written at every run-log event instead of once at the end, showing every slice of the Epic — where each one is, what each needs from you, and the latest line each working agent has reported — and opened at any time by typing `yngboard` (emsumagangjr/YNGAIPlaybook#155).

### Changed
- `skills/yngorchestrator/board.md` replaces `handback.md`: gather, rank, build the payload, render, write, and open. It writes `<root>/.yngaiplaybook/yngboard-<n>.html`, one board per run log (`<n>` is the run log's number, so a slice run writes its Epic's board and never one of its own), overwritten whole because the run log is the history. Every judgement stays here and none reaches the template: the order of the rows, each row's attention value, the merge path, and a label and a report that disagree. **Run board** is the term from here on — in the skill, the guide, the config and the command — and "hand-back page" is retired as a name for this file.
- **A board is rewritten at every run-log event.** The rule is stated once, in the *Run log* section of `skills/yngorchestrator/SKILL.md`, as a property of appending a line — whatever appends a line rewrites that log's board afterwards — so `plan.md`, `dispatch.md`, `track.md`, `merge.md` and `scoped.md` never restate it, no step added later can forget it, and the board cannot drift from the log. Two runs it does not reach, both of which did nothing to the Epic: one that stops with a reason before its first logged event, and one that hands on to its own instance, whose instance writes the board from the same reads. A line swept to *another* log leaves that log's board alone, because the reads it would need are about an Epic this run is not running.
- **Writing and opening are separate acts.** A board write is a local file write: silent, printing no line of its own, appending no run-log line, and nothing in the run waits on it. A write that fails — a failed provider operation, or a placeholder not met exactly once — leaves the board on disk as it is, names what failed once, and stops nothing. At every event the run gathers only what it does not already hold: the step that logged the line holds the reads it made and the values it has just written, and a provider read is made only where the run holds nothing current.
- `skills/yngorchestrator/web/template.html` renders **one table**, first at every width: one row per slice, with the board's own issue as the first row — so the `epic-to-main` pull request has a row, and a standalone issue's board is that one row — and the columns *Slice*, *State*, *PR*, *Attention* and *Blocks*. `Attention` takes the six values 1.15.0 shipped (`merge`, `held`, `human`, `promote`, `decision`, `conflict`) plus `none`, one value per row, the most specific where more than one applies, with its `why` and the provider address where the person acts. A table in which no row needs attention is not hidden: it renders, with one line above it saying nothing needs a person. The *State* column is the one `workflow:*` label and, beneath it, what the run last learned — a slice in flight shows its dispatch instant and its latest interim report, and any other row its completion report where one has arrived. The bare word "status" stays banned as a heading.
- The template may now **do arithmetic on a value the run supplied, and still never make a judgement the run makes**, which narrows the "computes nothing" rule of 1.15.0: the elapsed figure on an in-flight row is derived on render from the instant the run baked in, and `generated` may show an age beside it. The absolute instant is always shown, since an age alone cannot say when the data was true, and an instant that does not name its zone is shown as the run wrote it, with no age beside it. Deriving the figures again when the page is looked at is arithmetic on the payload already in the page, not a refresh of the board.
- **The payload is schema 2.** Each slice gains `attention`, `why`, `actionUrl`, `blocks`, `dispatchedAt` (the instant of its last `dispatched` or `re-dispatched` line, null where an older log carries only a date) and `progress` (the latest readable interim report of this attempt, null until one arrives); `issue` gains the same row fields, because the board's own issue is the table's first row. `issue.pr` stays null until the run holds that pull request. A template reading a schema it does not know still renders the table, and says which way the mismatch runs. The element the run substitutes its payload into keeps the id 1.15.0 gave it, so the substitution and its read-back are untouched by the rename.
- **The default is `write`, where 1.15.0's was `open`.** A board is now written from the start of a run, so `open` would raise a browser window near the start of every run, including one that turns out to have nothing to do. `open` still opens the board, once, at that run's first write; `no` writes none. The workflow the board serves is a tab left open and reloaded, or `yngboard`.
- **The config key is `run-board`, and `handback-page` is honoured as its former name.** Step 3 of `skills/yngorchestrator/locate.md` reads `run-board:`, and where there is no such key reads `handback-page:` in its place, by the same three values; where both are there, `run-board` wins; the orchestrator rewrites neither. The fall-back turns on the key, not on its value, so a `run-board:` key with nothing after it is the setting's own default. `templates/yngorchestratorconfig.yml` carries `run-board: write`, and keeps the `handback-page` block, commented out as `agent`'s is, saying what it is the former name of and that it is still read.
- `scripts/yngorch.ps1` and `scripts/yngorch.sh` add `run-board`, at `write`, only when a file carries **neither** key as an active key, never change a value of either, and say so as a note where they skip it. A template block that is another setting's former name is reported as that and never as new — `handback-page (the former name of run-board)`, where both installers would otherwise say `(new in the template)` — so nobody is told a deprecated setting has arrived. Both scripts carry the same rename list, in the same shape.
- `scripts/yngboard.ps1` and `scripts/yngboard.sh` (both 1.0.0), installed per user beside `yngv` in the step of `yngorch` that already copies it, honouring `-BinDir` / `--bin-dir` and left out by `-SkipViewer` / `--skip-viewer`, since `yngboard` opens a board with `yngv`. Run with no argument, it opens this worktree's board: a branch that names an issue takes that log's board (`epic/<n>-`, `slice/<n>-` its Epic's, `fix/<n>-`); the project root or `main` takes the most recently written one; and a log with no board gets one line saying so and naming `/yngorchestrator <n>`. A branch that names an issue never falls back to another log's board — a board of the wrong Epic is worse than no board. It opens a file and nothing else: no provider call, no gather, no ranking, no regeneration, no write. It finds a slice's Epic in the run logs rather than from the provider, matching `#<n>` whole, because the log holding a slice's events is its Epic's. It reads `YNGV_HTML_BROWSER` itself, and that value decides whether a board is opened at all — off names the board and opens nothing, because a board's source in a terminal is no use to anyone — while the opening itself is `yngv`'s, found beside it or on PATH. It takes no argument but `-h` / `--help`: a board named or opened exits 0; no board, no project or no `yngv` prints one line on standard error and exits 1; an argument exits 2.
- **A slice worker now reports progress while it works.** `agents/slice-worker.md` sends an **interim report** as each of its steps 1 to 6 finishes, and when it stops early — step 7 is the completion report itself — carrying four things and no more: the UTC instant, the issue's full reference, the step just finished, and one line of what that step did or found. Never an estimate, a percentage, a count of what is left or a time to completion: the worker reports what it has done, never a fraction of what remains, and the board shows the last thing it actually said and how long ago it said it, with nothing in between. An interim report never replaces the completion report, which stays the worker's whole hand-off and the only thing the orchestrator acts on.
- The carrier is the **progress channel**: step 4 of `skills/yngorchestrator/dispatch.md` opens one scratch file per dispatch, outside every worktree and outside `.yngaiplaybook/`, and names it to that worker in the prompt's new `PROGRESS:` field; that worker alone appends to it, and the dispatcher alone reads it. The dispatcher drains every open channel each time a worker's message reaches it, and before it appends any line of its own, so a slice's interim reports reach the log, and the board, ahead of the report that ends them, and the slices still out get theirs logged while their workers are still working. `skills/yngorchestrator/track.md` opens a fresh channel on a re-dispatch — what the first attempt reported is not this one's — and deletes an attempt's channel once it has acted on that slice's completion report. A worker whose prompt carries no `PROGRESS:` field sends nothing and works as it did before, and nothing about the channel can stop a slice's work.
- The run log gains one line per interim report, under its own event word, `progress`: `<date> #<issue> progress <instant> | <step> | <one line>`. `reported` stays the completion report's, so the log keeps news and hand-off apart. A channel line the dispatcher cannot read is logged as it arrived, marked `unreadable`, built into nothing, and never fails the slice or changes its state. `skills/yngorchestrator/report.md` becomes *Worker reports*, holding the interim report's four fields beside the completion report's.
- The `dispatched` and `re-dispatched` run-log lines carry the UTC instant, not the date alone: an in-flight row's elapsed figure needs better than a date to tell a slice dispatched minutes ago from one dispatched before breakfast. Every other event keeps its bare date, and `report.at` stays the date of its run-log line.
- Step 5 of `SKILL.md` and step 8 of `skills/yngorchestrator/scoped.md` keep their prose list first and whole — it is what reaches the person over Remote Control, where a `file://` path is useless — and add one line below it naming the run's board, left out where no board was written. The label-versus-report disagreement of `track.md` is now the slice's `conflict` value on the board.
- `guides/epic-workflow.md`: the section 25 subsection is rewritten as *Run board*, covering the write at every event, the one table, run-only and `yngboard`; section 20's first rule names the one exception the progress channel creates — a worker may append to the channel its dispatcher opened for it, and to nothing else outside its worktree; and section 6's *What `in-review` means* names which board it means, so the agent's own review has no column on the tracker and a line on the run board. README, INSTALL, `templates/yngaiplaybookreadme.md` and `templates/yngorchestratorconfig.yml` carry the board, the setting, the file and the command, and every place that says what a run leaves the person says the board is an addition to the printed list, never a replacement, and that it is run-only.
- **Run-only, deliberately.** No hook, no watcher, no scheduled refresh, no daemon: a board changes only while a run is executing, because a run is the only thing that moves a slice. A label a person applies, a check that goes red and a pull request someone else merges reach the board at the next run that reads the provider, never before, and a board is current as of the last event of the last run, which is what its timestamp says.
- `docs/specs/yngboard/`: the feature's requirements (R1 to R14), each naming the ynghandback requirement it amends, and its dated decisions.

### Removed
- **The project index**: `skills/yngorchestrator/web/index.html` and the `ynghandback.html` it wrote, with the per-row staleness rules it needed. It answered a question this project does not ask, every run paid to write it, and `yngboard`'s branch rule covers the case it was built for. A board write also deletes the stale files it replaces for its own run log — `ynghandback.html` and `ynghandback-<n>.html` — because a file nothing updates is worse than one that is either current or absent, which is the reasoning that deleted the index.
- The `handback page written` and `handback page skipped <reason>` run-log lines. A rule that fires on every line must not write a line, and a derived file is not a change to issue state; where no board is written, the reason is named to the person, and not in the log of what the run did to the Epic.
- The separate ranked waiting list, and with it `waiting[]` from the payload and the scope rule that kept what was not waiting on a person off the page. The ranking survives as the table's sort order — rows needing attention first, those holding up the most slices ahead of the rest — which is where it was always doing its work; and a slice that needs nothing now has a row, with its state, because *where has everything got to* is the question the board exists to answer. That departure is why `schema` rises to 2: 1.15.0 shipped a payload in the field, so a reader can hold a page carrying `waiting[]`.

### Decisions
- Refused, in `docs/specs/yngboard/decisions.md`, which dates each with its reason: keeping the hand-back page's waiting-only scope; a second page beside it; writing the board once per run; restating the write rule in five step files; logging the board write as a run-log event; a ranked attention list kept beside the table; a new vocabulary for the attention column; a progress bar, a percentage or a phase on an in-flight slice; an elapsed figure without the absolute instant; reading 1.15.0's "computes nothing" rule to forbid arithmetic; renaming the config key outright, and migrating the former name with the installer; keeping `open` as the default; keeping the project index, and leaving the files it indexed on disk; `yngv <path>` as the only way in; a `yngboard` that regenerates a board, one that opens a stale board from another Epic, and one that asks the provider which Epic a slice belongs to; a positional verb on `yngorch`; `yngstatus` as the name; renaming `docs/specs/ynghandback/`, or the branch, worktree or Epic of #135; a hook, a watcher or a scheduled refresh; keeping `schema` at 1; `dispatchedAt` as a date; 2.0.0; hiding the table when nothing needs attention; and `yngboard` carrying its own copy of the platform opener. The file carries the rest, the readings settled while the Epic ran among them.
- Taken back, in the same file: making the worker report progress, which had been refused as out of this feature, because an in-flight row that can only ever say *nothing reported yet* answers *where has everything got to* with silence for the longest part of a slice's life; and `yngboard` reading no browser variable of its own, because someone who turns the browser off wants it to open nothing and name the board, not to be handed a page's source.

### Notes
- Not 2.0.0: the former name keeps every existing config working, and the renamed step file and the deleted `web/index.html` are internal to the skill.
- A reinstall (`yngorch`) adds `run-board`, at `write`, only to a config that carries neither `run-board` nor `handback-page`. A config that still carries `handback-page` is left exactly as it is and goes on working, with its value read in `run-board`'s place — read by `run-board`'s table, so a value other than `open` or `no` now means `write` where 1.15.0 read it as `open`.
- `yngboard` ships at **1.0.0** in both scripts. `yngv` is unchanged by this release and stays at 1.2.0. The `YNGV_HTML_BROWSER` matching rule now lives in four scripts rather than two: all four state it in the same words, and the function that applies it is character for character the same in each pair, so a `diff` proves it.
- `docs/specs/ynghandback/` is **not renamed**: it is the record of what 1.15.0 shipped, and nine closed slice issues cite its requirements. "Hand-back page" is retired as a name for this file and stays only there and in the `[1.15.0]` entry below.
- An end-to-end run through `/yngorchestrator` — a board rewritten at each event of a real run, a worker's interim reports arriving on its rows, and `yngboard` opening a board from a worktree, the project root and `main` — is for a person to run.

---

## [1.15.0] — 2026-11-24

Every run now hands back a **hand-back page** as well as its printed list: one self-contained HTML file per Epic or standalone issue, listing what is waiting on you in the order the run ranked it, opened in your default browser (emsumagangjr/YNGAIPlaybook#135).

### Added
- `skills/yngorchestrator/handback.md`: the hand-back step — gather, rank, render, open, and one run-log line. It writes `<root>/.yngaiplaybook/ynghandback-<n>.html` for the run's own log (`<n>` is the run log's number, so a slice run writes its Epic's page and never one of its own) and the project index `ynghandback.html`, then opens the page with `yngv`. The page is a rendering of step 5's hand-back list, not a second source of truth: the run ranks the waiting items once and the template renders them in the order given, so the printed list and the page cannot disagree. That printed list stays first and stays whole — it is what reaches you over Remote Control, where a `file://` path is no use to you — with one line added naming the page's path and the index's.
- `skills/yngorchestrator/web/template.html`: the shipped page, its markup and style versioned with the skill. The waiting list is first and largest at every width — a pull request open for review, a merge held by a condition, a slice handed to a person, a slice waiting for Gate 1, an open review decision, and a label that disagrees with its last report — each row carrying the provider address where the person acts and the slices it holds up. Beside it, an Epic's page shows four things and no fifth: the slices with their `workflow:*` labels, the pull requests, the dependency edges from each `Depends on:` line, and the open review decisions. The run log and the worktrees sit in a *run detail* section, closed when the page opens, and the spec folder is a link. Light and dark palettes from `prefers-color-scheme`, readable at phone width, every asset inline: no CDN script, web font, external stylesheet or remote image, and no `fetch`, `XMLHttpRequest`, `WebSocket`, form or request of any kind.
- The page's data is a JSON payload, schema 1, which the run substitutes into the template's one empty `<script type="application/json" id="handback-data"></script>`: `issue` (the issue the page is about, which gives it its heading and its identity), `epic`, the ranked `waiting`, `slices` with each slice's `label`, `report` and `pr`, `mergePath`, `runlog` and `worktrees`. The run authors no markup, and the page computes nothing the run computed. Every `<` in a payload is written `\u003c`, which JSON reads back as the same character, so an issue title or a review record holding `</script>` cannot end the element early.
- `skills/yngorchestrator/web/index.html`: the shipped project index, one row per run log — its number, its title, how many items wait on you, and the instant its own page was written, so no field of a row outlives the timestamp beside it. A run refreshes its own row from the payload it has just built and reads every other row from the payload inlined in that Epic's own page, parsed as JSON: it makes no provider call about an Epic it is not running, and never reads a page's markup. A row with no page, or one whose payload is absent, unparseable or of a schema the run does not know, says so and carries no counts, never a guess. The index has its own schema-1 payload in its own `handback-index` placeholder. Either both files are written or neither: a page refreshed beside an index still carrying the old instant for it would say two things about one run.
- Config setting `handback-page: open | write | no`. `open` writes the page and the index and opens the page in your default browser; `write` writes both and opens nothing, for a machine you work on over SSH or a run you follow from your phone; `no` writes no page at all. Default `open`: an absent key, an empty value or any other value means `open`, and never stops a run. It is read in step 3 of `skills/yngorchestrator/locate.md` with the rest of the config and held to the run's end, so an edit counts from the next run. `yngorch` adds it to an existing config as an active key at its default, the way `auto-promote` and `remote-control` are added, and never changes a value you set.
- `scripts/yngv.ps1` and `scripts/yngv.sh` (both 1.2.0): `.html` and `.htm` open in the default browser as they are, with no conversion and no extra tool — `Start-Process` on Windows, `open` (macOS) or `xdg-open` (Linux) — so a page is opened outside a run with `yngv <root>/.yngaiplaybook/ynghandback.html`. `YNGV_HTML_BROWSER` persists the default per person, as an environment variable rather than project config, because `yngv` is installed per user outside any project: `0`, `no`, `false` or `off` print the file's own source instead, and unset, empty or any other value means the browser. Both scripts match the value the same way, with surrounding whitespace stripped and case folded first, so `no`, `NO`, `no ` and ` no ` all read alike, and an unknown value never stops the call. `-Raw` / `--raw` and `-Console` / `--console` still win per call, each showing the file's source, since HTML has no console renderer of its own. Each script's help names the two extensions, the variable, and how its value is matched.
- `skills/yngorchestrator/track.md`: *A label and a report that disagree*. It names, pair by pair, a slice's last `reported` line, the line that follows it when a run acts on that report, and the label that then agrees with both; they disagree when the follow-up line is missing or the label names a different state. The label wins — it is the provider's record and the gate's audit trail — and the report is shown beside it as a dated note, neither silently dropped nor silently preferred. The disagreement is itself a `conflict` row in the page's waiting list, because it means a run stopped mid-write and only a person can say which state is right.
- `docs/specs/ynghandback/`: the feature's requirements (R1 to R18) and its dated decisions.

### Changed
- `skills/yngorchestrator/SKILL.md`: step 5 hands on to `handback.md`, after its list and before the lock is deleted; *Run log* names the new event. `skills/yngorchestrator/scoped.md`: step 8 does the same for a standalone or slice run. A run that stops with a reason reaches neither, and writes no page: the page says what is waiting at a hand-back, and there was none.
- The payload is gathered from the live provider operations step 5 already makes (*list children*, *read issue*, *list prs*, *pr status*), with the run log as the narrative spine for `runlog` and for each slice's last report — and from all of them or none. When one fails (a rate limit, an expired login, an outage), the page and the index on disk are left exactly as they are and the run names the operation that failed: an honestly dated page from yesterday beats a freshly dated page that is wrong where you cannot see it. A slice run writing its Epic's page may make the reads that page needs.
- Each run appends one line to its run log, `handback page written` or `handback page skipped <reason>`, before the lock goes.
- `templates/yngorchestratorconfig.yml`: the `handback-page` setting, and "hand-back page" in *Words used below*. `templates/yngaiplaybookreadme.md`: a row for the setting, and the two page names in the folder's layout and its file table. README, INSTALL and a *Hand-back page* subsection of guide section 25 describe the page, the setting and the `yngv` line; every place that says what a run leaves you says the page is an addition to that printed list, never a replacement.
- The spec amends yngorchestrator *The project root*: `ynghandback.html` and `ynghandback-<n>.html` are the only paths this feature adds under `.yngaiplaybook/`, and it reads and writes nothing else there.

### Decisions
- Refused, in `docs/specs/ynghandback/decisions.md`, which dates each with its reason: a local web server; a published Claude Artifact; buttons that promote or merge; one self-contained file for the whole project; an Epic page with no project index; relative ages on index rows; the run log alone as the data; a degraded or partial page when the provider cannot be reached; the orchestrator authoring the page's markup; the payload as a file beside the page; the template deriving the waiting list, its ranking, the merge path or a pull request's number; an index mode inside `template.html`; reading a row's data back out of a page's markup; the run opening the browser itself; `yngorch handback`, and any new command or flag; regenerating a page outside a run; pages kept as history, or committed to a branch; a second, cut-down template for standalone issues; a new section 26 in the guide; a root `GLOSSARY.md`; a `branch` of its own on the payload's `epic` object, declared and never read, where `issue.branch` already carried it; and, as names, "status page", "dashboard" or "web interface" for the page, "related items" for a heading, and `report.status` for the payload's key. The file carries the rest, the readings settled while the Epic ran among them.

### Notes
- A reinstall (`yngorch`) adds the `handback-page` setting to an existing config, at `open`. Both installers merge settings from the template by its `# --- Setting: <name> ---` headers, so neither script changed for it.
- `report.at` in the payload is the date of that report's run-log line, as the log writes it, not an instant: a run-log line carries a date and nothing finer. `generated`, which the run writes itself, is a UTC instant.
- `yngv` moves to 1.2.0 in both scripts with this release, which is its first release since 1.1.0; the `.ps1` and the `.sh` carry the same version.
- An end-to-end run through `/yngorchestrator` — a page and an index written at a hand-back and opened in the browser, and one Epic's row read back out of another Epic's page — is for a person to run.

---

## [1.14.1] — 2026-11-18

A merged run no longer tries to remove the worktree its own instance sits in: it defers the removal, and the next run started outside that worktree removes it (emsumagangjr/YNGAIPlaybook#124).

### Fixed
- After a slice or standalone merge, a run whose session sits in the worktree it would remove (its own instance, which stays open after the hand-back) no longer attempts the removal, which Windows refused while the instance held the folder. It logs `worktree removal deferred <path>` and tells the person a later run removes it. A run whose session is elsewhere removes the worktree at once, as before.

### Added
- `skills/yngorchestrator/track.md`: *Sweep deferred removals*. Every `/yngorchestrator continue`, bare `/yngorchestrator` and Epic run, from any folder outside the worktree, removes each deferred worktree and its local branch whose run log has no lock, taking that lock while it writes the log, and logs `worktree removed`. A removal the system still refuses is reported and stays deferred for the next sweep; the sweep never forces one.

### Changed
- `skills/yngorchestrator/track.md`: step 4 of *On a merge* checks whether the session sits in the worktree (`git rev-parse --show-toplevel`) before removing it.
- `skills/yngorchestrator/scoped.md`: step 7 defers the removal from inside; the hand-back says the worktree is removed by a later run.
- `skills/yngorchestrator/locate.md`: every `continue` sweeps first, in step 2. `skills/yngorchestrator/SKILL.md`: an Epic run sweeps in step 1, after *On a merge*. `skills/yngorchestrator/merge.md` points to the deferral.
- Guide section 25 describes the deferral and the sweep. The spec gains R61 and R62; R5.2, R19.3 and R20.3 point to R61.

### Decisions
- Refused, in `docs/specs/yngorchestrator/decisions.md`: removing at once and leaving the refusal to the person; deferring only on Windows; closing the instance or forcing the removal.

### Notes
- Checked on Windows in a throwaway bare-repo project: the inside check from the worktree, a folder below it and the root; the sweep's log reading; `git worktree remove` refused while a process held the folder. That refusal unregisters the worktree and leaves its empty folder, so the sweep also removes a leftover empty folder Git no longer lists. An end-to-end run through `/yngorchestrator` is for a person to run.

---

## [1.14.0] — 2026-11-18

Launched runs start with Claude Code's Remote Control on, and a run grills the person, one question at a time, when it needs information only they have (emsumagangjr/YNGAIPlaybook#132).

### Added
- Config setting `remote-control: yes | no`, `yes` by default: every instance a run launches (Herdr app, herdr CLI, terminal window) starts `claude --name "<name>" --remote-control "<name>"`, so the run can be followed and answered from claude.ai or the Claude app. `no` or `false` starts it as before. A session you start yourself is not changed.
- `skills/yngorchestrator/SKILL.md`: *Asking the person*. When a run needs information only the person has (a spec gap, a criterion it cannot check, conflicting signals), it grills them: one question per message, each with its recommended answer, the next built on the last, until nothing is open or the person says to go on; then it sums up and carries on. Built into the skill: no plugin needed.

### Changed
- `skills/yngorchestrator/plan.md`: a new step 3, *Ask*, settles the plan's open questions one by one before the table is shown, recutting on each answer; they are no longer listed under the table. Present, Create and Hand to Gate 1 are now steps 4 to 6.
- `skills/yngorchestrator/locate.md`: reads `remote-control:`; conflicting kind signals are one question, with the recommended kind.
- `skills/yngorchestrator/launch.md`: every launcher command passes `--remote-control "$name"` when `remote-control` is `yes`.
- The config template, the folder's README template, INSTALL and guide section 25 describe `remote-control:` and how a run asks. The spec gains R58 to R60.

### Decisions
- Refused, in `docs/specs/yngorchestrator/decisions.md`: loading Matt Pocock's `grilling` skill; listing the plan's questions under its table; Remote Control always on with no setting; turning it on in the session the person started.

### Notes
- A reinstall (`yngorch`) adds the `remote-control` setting to an existing config, at `yes`.
- Checked on Windows: a Herdr app space started with `--remote-control` runs its first prompt and shows Remote Control active with its claude.ai session link.

---

## [1.13.0] — 2026-11-18

Each run can open in the Herdr desktop app, and `yngorch` asks which launcher to use on an install that has none yet (emsumagangjr/YNGAIPlaybook#129).

### Added
- `launcher: herdr-app`: each run opens in a new Herdr app space on its worktree, named `<project> · <folder>`, with `claude --name "<name>"` started and `/yngorchestrator <n>` as its first message (`herdr-app do space.new`). `launcher: herdr` keeps meaning the herdr CLI, so existing configs behave as before.
- `yngorch` (`.ps1` and `.sh`): `-Launcher` / `--launcher herdr-app|herdr|terminal`. While the config has no `launcher:` value, it writes the flag's value, or else asks which launcher to use when it finds herdr or the Herdr app and runs in a terminal it can ask in. Run by an agent or a script, it asks nothing, writes nothing, and prints a note naming the flag. A value already set is never changed; one that is not a launcher is kept with a warning.

### Changed
- `skills/yngorchestrator/launch.md`: with no `launcher:`, detection is the Herdr app when its window is open, else the herdr CLI when its server runs, else a terminal window. The lock check also brings a Herdr app space on the locked run's worktree to the front (`hc ls`, its `herdr.space` label, `space.select`). A failed app launch closes any space it created. The log line is `launched herdr-app <space id> "<name>"`.
- `yngorch` prints one `found` line per herdr product (Herdr app, herdr CLI), each naming its `launcher:` value.
- The config template's `launcher` setting and its placeholder (`# launcher: herdr-app | herdr | terminal`), the folder's README template, INSTALL (including what an agent doing the install asks the person), README and guide section 25 describe the three values, detection and the question. The spec gains R55 to R57; R47.1 and R51.1 point to them.

### Decisions
- Refused, in `docs/specs/yngorchestrator/decisions.md`: a separate `herdr:` key; renaming `herdr` to `herdr-cli`; the CLI first in detection; asking on every install; asking when the install cannot take an answer; finding an app space by its name.

### Notes
- A config written before 1.13.0 keeps its `launcher` setting's old comment text: a reinstall adds missing settings and never rewrites lines. The new values work in it all the same.
- Checked on Windows: both installers fresh, interactive (an invalid answer, a number, Enter), with the flag, with a kept and an unknown value, and with a bad flag; and the Herdr app calls (`space.new` with the trust question, `space.select`, `space.close`, an error reply). An end-to-end run through `/yngorchestrator` in the app, and the installers on macOS/Linux, are for a person to run.

---

## [1.12.2] — 2026-11-15

The README says how to install the playbook and the YNG Orchestrator, and how to upgrade, without opening INSTALL.md first.

### Changed
- `README.md`: a new *Install* section, between *Prerequisites* and *Quick start*. It covers asking your agent, the three steps by hand (clone the playbook to `~/.yngaiplaybook`, put the project in the bare-repository layout, run `yngorch`), a check with `/yngorchestrator continue`, and upgrading. It links to INSTALL.md for every option. *Quick start* step 6 points to it.

---

## [1.12.1] — 2026-11-15

A launched instance is named after its project and its worktree, so herdr's sidebar, the terminal tab and `/resume` say which project each run works on (emsumagangjr/YNGAIPlaybook#125).

### Changed
- `skills/yngorchestrator/launch.md`: the instance's name is `<project> · <folder>`, the project root's folder name and the worktree's folder name (`YNGAIPlaybook · epic98-yngproviders`). It is the herdr workspace's label, the Windows Terminal tab's title, and the Claude session's name, through `claude --name` in every launcher (herdr, Windows Terminal, Terminal.app, `$TERMINAL`). It replaces 1.12.0's `#<n> <name>`. A session that runs in place keeps its own name.
- The `launched` log line records the name: `launched herdr <workspace_id> "<name>"`, `launched terminal <program> "<name>"`.
- The spec gains R53 (the name) and R54; R47.2 to R47.4 point to R53. The guide's section 25, INSTALL, the folder's README template and the config template's `launcher:` setting show the new name.

### Decisions
- Refused, in `docs/specs/yngorchestrator/decisions.md`: a two-line herdr label (`<project>`, a line break, `<folder>`): herdr 0.9.0 keeps the line break, but its sidebar draws the two lines joined, so herdr uses the one-line form too.

---

## [1.12.0] — 2026-11-14

Each orchestrator run opens its own agent instance in its issue's worktree, and `/yngorchestrator continue` resumes a run without its number (emsumagangjr/YNGAIPlaybook#122).

### Added
- `skills/yngorchestrator/launch.md`: an Epic, slice or standalone run started outside the issue's own worktree finds or creates that worktree, opens a new instance there with `/yngorchestrator <n>` already sent, logs `launched`, and the launching session ends. In a herdr workspace named after the issue (`#98 yngproviders`) when herdr is installed and its server is running; otherwise in a new terminal window (Windows Terminal, Terminal.app, `$TERMINAL`). The workspace or window stays open after the hand-back. Slice workers stay `slice-worker` subagents in the dispatcher's instance.
- The launcher never takes the lock; it checks it first: no lock, it launches; a lock and a herdr workspace on the locked run's worktree, it focuses that workspace; a lock and no workspace, it stops with the lock message. A slice run checks its Epic's lock.
- A launch that fails gives the reason in one sentence, logs `launch-failed <reason>`, and the run goes on as the dispatcher in the current session.
- `/yngorchestrator continue`, and a bare `/yngorchestrator`: in an issue's worktree it takes the issue from the branch (`epic/<n>-`, `fix/<n>-`, `slice/<n>-`) and resumes in place from the run log's last line; from the root or `main/` it lists the active runs (open issues with a run log: number, running or idle, kind, title, last log line, running first) and goes straight to the only one. It replaces the bare command's old meaning, the Epic recorded on the branch.
- Config keys `launcher: herdr | terminal` (absent: detected) and `agent:` (absent: `claude`; any other value stops the run until emsumagangjr/YNGAIPlaybook#61). The template carries both as settings with their keys commented out; `yngorch` writes neither key.
- `yngorch` (`.ps1` and `.sh`) prints one line saying whether it found herdr, and its closing lines name `continue`. INSTALL lists herdr as optional.
- The spec gains R46-R52.

### Changed
- A session already in the issue's own worktree runs as the dispatcher there; anywhere else, the run launches. This replaces the rule that the session stays where it started (R18.1). `locate.md` gains step 5, *Run here or launch*; its old steps 5 and 6 are now 6 and 7.

### Decisions
- Refused, in `docs/specs/yngorchestrator/decisions.md`: sending the command with `herdr agent prompt` after start (a trust question at startup would reject it); finding the workspace by its label; leaving the two keys out of the template; holding the lock while the launching session sets up the worktree.

### Not yet done
- The end-to-end verify of emsumagangjr/YNGAIPlaybook#122 (a throwaway project run from the root with herdr and with `launcher: terminal`, the focus path, `continue` from a worktree and from the root, a forced launch failure, on Windows and a POSIX shell) is for a person to run; this release checked the herdr and Windows Terminal calls and both installers on Windows.

---

## [1.11.0] — 2026-10-23

The git provider is a setting: the orchestrator and its installer work with GitHub, GitLab and Bitbucket Cloud, and more providers will follow.

### Added
- `skills/yngorchestrator/providers/` holds one file per provider: `github.md` (`gh`), `gitlab.md` (`glab api` on REST v4, with `jq`) and `bitbucket.md` (Bitbucket Cloud's REST API with `curl` and `jq`). Each implements the same named operations, listed once in `providers/README.md` with their inputs and outputs: *read issue*, *set state*, *mark epic*, *list children*, *read parent*, *link child*, *provenance*, *comment*, *close / reopen*, *create issue*, *edit body*, *create pr*, *pr status*, *list prs*, *merge pr*, *create repo* and *setup states*. The README also has *Adding a provider* and the smoke-run checklist.
- The config gains top-level `provider:` (`github | gitlab | bitbucket`) and `host:` keys. Absent, they mean `github` and the provider's cloud host, so every existing install runs unchanged; a reinstall adds both. The orchestrator reads them fresh at the start of every run and loads that provider's file only; a provider with no file, or a `host:` with a scheme or a path, stops the run before the lock.
- `yngorch` (`.ps1` and `.sh`) detects the provider: from the config, else from `origin`'s host (`github.com`, `gitlab.com`, `bitbucket.org` by name; any other host by whether exactly one of `gh` and `glab` is logged in to it). When it cannot tell, it stops before writing anything and asks for `-Provider` / `--provider`. It writes `provider:` and `host:` only when they have no value, with one `wrote` or `kept` line each. A Bitbucket host other than `bitbucket.org` (Data Center) stops it as planned, not supported.
- The installer checks only the configured provider's tool: `gh` or `glab` logged in to the host, or for Bitbucket `curl` and `GET /2.0/user` with `BITBUCKET_EMAIL` and `BITBUCKET_API_TOKEN`. GitLab and Bitbucket need `jq`; without it the install stops before writing anything. Bitbucket credentials are read from the two environment variables only, handed to `curl` on its standard input, and never written or printed.
- A new project's repository is created with a first commit on `main` on every provider (*create repo*): `gh repo create --add-readme`, `glab repo create --readme`, or on Bitbucket a `POST /2.0/repositories/<workspace>/<repo>` and its first README committed through `POST .../src`, so no git sign-in is needed to create it.
- README and INSTALL carry a **Supported providers** table, a **Planned** list (Azure DevOps, Bitbucket Data Center, Jira as an issue tracker, Gitea/Forgejo, an issues repo on a different provider from the code) and the line that more providers will be added. INSTALL gains the Bitbucket API token's scopes, how to set its two variables in PowerShell and bash, and per-provider setup.

### Changed
- The step files and `agents/slice-worker.md` name operations, never commands; no `gh`, `glab` or `curl` call is left in them. The dispatch prompt gains a `PROVIDER:` field (provider, host and the provider file's path), so the worker loads the same file; a prompt without it is read as `github` on `github.com`.
- The workflow states keep one set of names on every provider. GitHub and GitLab hold them as plain labels (single colon, no scoped labels); Bitbucket holds them in the issue's component, without the `workflow:` prefix, with Epics in an `epic` milestone. Bitbucket's API cannot create components or milestones, so the installer names each missing one in a `warning`, and a `note` when the repository uses components for anything else, since the workflow takes them over.
- Parent and child: GitHub keeps native sub-issues; on GitLab and Bitbucket a slice's body holds one `Parent: #<n>` line, and on GitLab a `relates_to` link too.
- Gate 1 provenance is defined per provider: GitHub's timeline `labeled` event by a `User`; GitLab's label event by a user with `bot: false`, not a Ghost User, and `active`; Bitbucket's change record by an author of `type: user` whose account is active. Access tokens, bots and apps fail on every provider, and the orchestrator still never sets `ready-for-agent` itself.
- `issues:` names a project on the same provider and host, in the provider's path form (GitLab's nested groups included). Fix and Epic pull requests use the provider's closing reference; where the provider does not close the issue on merge (a Bitbucket issues repo apart from the code, GitLab with auto-close off), the orchestrator closes it and logs it.
- `yngorch` (`.ps1` and `.sh`) checks `-IssuesRepo` / `--issues-repo` and the config's `issues:` against the configured provider's path form, once the provider is settled: a GitLab nested group path passes on GitLab, and a path in any other form stops the install before anything is written (#110).
- `locate.md` reads a Bitbucket issue URL that ends in a title slug (`/issues/39/fix-the-login-page`), as Bitbucket's browser address shows it (#111).
- `auto` merges check *pr status* on every provider (GitLab's head pipeline and `detailed_merge_status`; Bitbucket's commit statuses and diffstat conflicts). *Merge pr* always makes a merge commit and deletes the head branch; a GitLab project set to fast-forward or always-squash stops it, naming the setting.
- `guides/epic-workflow.md` describes the workflow by operation, provider-neutral, with provider commands only as named examples. Section 6 names the workflow states (single colon) and how each provider holds them, and section 25 gains *Providers*: the supported and planned providers, the `provider:` and `host:` keys, and the operations. INSTALL's Bitbucket new-project steps create the first README through *create repo* instead of a local commit and `git push`.

### Decisions
- Refused, in `docs/specs/yngproviders/decisions.md`: commands worked out at runtime (Gate 1 cannot rest on improvised commands); Azure DevOps, Bitbucket Data Center, Jira and cross-provider issues repos in the first set (planned, behind the same seam); raw REST for every provider (`gh` and `glab` are what the person has logged in); GitLab scoped labels, child Tasks and Premium epics; a `yngprovider` wrapper script and per-step command tables; making `provider:` required; Bitbucket credentials from a credential manager or file; pushing a new Bitbucket repository's README with git; and trusting the command references without a live run.

### Not yet done
- The smoke runs (one end-to-end run on each of GitHub, GitLab and Bitbucket in a `yngsandbox` repository, emsumagangjr/YNGAIPlaybook#107) are still pending. Until they pass, the GitLab and Bitbucket files are written from each provider's API reference, and the open checks in `bitbucket.md`'s *Smoke run checks* stand.

---

## [1.10.0] — 2026-10-14

A worktree's folder names its issue, and a slice's folder names its Epic too; the issue records its branch and worktree.

### Added
- When the orchestrator creates a branch for an issue, it adds a ``Branch: `<branch>` `` line to the end of the issue body, unless the body has one, so later runs find the branch by name. A branch that already existed adds nothing.
- Each dispatch to a worker comments ``Dispatched: branch `<branch>`, worktree `<folder>` `` on the issue, once per dispatch.

### Changed
- A worktree the orchestrator creates is named for its issue: `epic<n>-<name>` for an Epic, `epic<e>-slice<n>-<name>` for a slice, with `<e>` its parent issue's number, and `fix<n>-<name>` for a standalone issue. Numbers are the issues repo's, unpadded, as the branch writes them; a tracker with keyed IDs puts the key in as written. Branch names are unchanged. `worktree.md` (Epic, slice and standalone runs) and step 2 of `dispatch.md` both use these names.
- Existing worktrees keep their folders: branches and worktrees are found by branch, so a folder named the older way (`epic-<name>`, `slice-<epic>-<name>`, `fix-<name>`) works as before. Nothing renames or moves a worktree.
- The guide, INSTALL and README use the new names in every section, example, tree, table and command, and the guide's examples use plain issue numbers (`epic/100-authentication` in `epic100-authentication`, `slice/101-oauth` in `epic100-slice101-oauth`, `fix/140-login-redirect` in `fix140-login-redirect`). Section 3 describes the naming, keeps one note for trackers with keyed IDs, and says older folders still work. The spec gains R43-R45.

---

## [1.9.0] — 2026-10-14

A reinstall keeps every setting in your config and adds the new ones.

### Added
- When `.yngaiplaybook/yngorchestratorconfig.yml` exists, `yngorch` (`.ps1` and `.sh`) brings it up to date with its template: each setting the template has and the file lacks is added whole, with its comments, just above the worked examples (at the end of a file without them), and each missing key under a setting active in the file is added after that block's last key, with the template's trailing comment. Nothing already in the file is changed, removed or reordered, and its line endings stay as they are. A setting kept with its key commented out stays so; one deleted, header and key, comes back at its default. Re-running adds nothing.
- Before its first change, `yngorch` copies the config to `yngorchestratorconfig.yml.bak` beside it, replacing an older backup; with nothing to add it writes none. It prints a `backed up` line and one `added` line per setting or key, or `kept ... (yours, nothing new)`.
- A key it cannot add line by line (its parent's value on the parent's own line, the parent set twice, or the keys under it indented with a tab or unevenly) is a `warning` naming the reason and the exact line to paste by hand. An active key the template does not have stays as it is, with a `note` that the orchestrator ignores it.
- The upgrade is one routine per script over a list of template and config pairs, so a config file added later needs no new upgrade code. Every config template keeps one `# --- Setting: <name> ---` header per top-level key and its worked examples below a `# ====` banner.

### Changed
- When an old `.yngorchestrator/` or `.orchestrator/` stops the migration, the config is not upgraded either, and a `skipped` line says so.
- The config template's header, each setting's *Changed by* line, the folder's README (its layout now shows `yngorchestratorconfig.yml.bak`), INSTALL and guide section 25 describe the upgrade and the backup. The spec gains R39-R42.

---

## [1.8.0] — 2026-10-13

A person can give Gate 1 by approving an Epic's plan, when the config says so.

### Added
- The config gains a top-level `auto-promote: yes | no` key, Gate 1's advance decision, beside the `merge:` rules for Gate 2. Absent, or any value other than `yes` or `true` (any case), it is `no`, and every project without the key works as before. The orchestrator reads it fresh at the start of every run.
- With `auto-promote: yes`, approving an Epic's plan promotes the slices it routes to an agent: they are created `workflow:ready-for-agent` and dispatched in the same run, with no second invocation. The plan table says so above it. On a re-plan, only the new slices the person approved are promoted.
- Each slice promoted by plan approval gets a comment (`Promoted by plan approval (auto-promote: yes), <date>. ...`) and a run-log line (`<date> #<n> promoted by plan approval`).

### Changed
- Dispatch's Gate 1 check passes a slice by either route: a person applied the last `workflow:ready-for-agent`; or `auto-promote:` is `yes` now, the slice is a sub-issue of the Epic being run, and the Epic's run log has its plan-promotion line. The label the orchestrator set at creation never counts as a person's, and a plan promotion is used once: a slice labelled again later needs a person's label. A pass by plan approval logs `gate 1 by plan approval`.
- Plan approval never promotes a slice on the guide's *Never promoted to `ready-for-agent`* list (it is created `workflow:ready-for-human` and listed in the hand-back ahead of what it holds up), a standalone issue, or a slice created by hand. Switching back to `no` withdraws every plan promotion.
- `templates/yngorchestratorconfig.yml` documents every key (what it decides, its values, default, when it is read, who changes it), glosses its terms, and ends with two worked examples: the default and hands-off. The folder's README template gives every key the same facts as a table.
- `yngorch` describes the `workflow:ready-for-agent` label as set by a person or by plan approval, and its closing lines name `auto-promote` beside the merge rules.
- Guide section 6 gains *Gate 1 by plan approval*, beside *Gate 2 by policy*; section 25 gains *Auto-promote*. README and INSTALL mention `auto-promote:` where they mention `merge:`, and `templates/agents.md` names plan approval as the second way a person promotes. The spec gains R33-R38.

---

## [1.7.0] — 2026-10-13

A project can keep its issues in a separate GitHub repository from its code.

### Added
- The config gains a top-level `issues: <owner>/<repo>` key naming the project's **issues repo**; code, branches and pull requests stay in `origin`'s repository, the **code repo**. Absent, empty, or naming the code repo, the two are one repository, as before. `templates/yngorchestratorconfig.yml` documents it, commented out, and `templates/yngaiplaybookreadme.md` gives it a line.
- `yngorch` takes `-IssuesRepo <owner>/<repo>` (`.ps1`) and `--issues-repo <owner>/<repo>` (`.sh`). It writes the `issues:` key only when the config has no value yet, and reports an existing value without overwriting it. Any other form, a URL included, stops the install before anything is written.

### Changed
- `yngorch` creates the labels in the issues repo: the flag's value, else the config's `issues:` value, else `origin`'s repository. A malformed config value, with no flag, skips the labels with a warning.
- `/yngorchestrator` reads the `issues:` key at the start of every run and stops before the lock on a value that is not `<owner>/<repo>`. Every issue command targets the issues repo and every code command the code repo, each `gh` call naming its repository with `-R`. A URL argument must name the issues repo.
- Issues are named by full reference, `<owner>/<repo>#<n>`, wherever the code repo's side names them, with or without the `issues:` key: the dispatch prompt's `ISSUE` field, commits, and pull requests. A slice's pull request says `Implements <owner>/<repo>#<n>`; a fix pull request and the Epic's pull request into `main` say `Closes <owner>/<repo>#<n>`.
- README, INSTALL and guide section 25 describe the issues repo: when to use one, the key, the install flag, and full references across the two repositories. The spec gains R28-R32.

---

## [1.6.0] — 2026-10-12

Agents tell specs from context, and flag spec decisions that should become project rules.

### Added
- `templates/agents.md` gains a **Specs and Context** section. `context.md` is the project's standing brief; `docs/specs/<feature>/` (`requirements.md`, `decisions.md`) is one feature's contract, and only an Epic needs one. Agents never edit `context.md`: a decision that should hold project-wide ends its `decisions.md` entry with `→ context` and is listed under **Promote to context** in the pull request, for the owner to promote at the Epic's spec-level review.

---

## [1.5.0] — 2026-10-09

The playbook's files in your project root live in one folder, `.yngaiplaybook/`.

### Added
- `<root>/.yngaiplaybook/` holds every playbook file kept in the project root, beside `.bare/` and never committed: `yngorchestratorconfig.yml` (merge rules) and `yngorchestratorruns/` (run logs and locks). Each item is named `<tool><purpose>`, so tools sharing the folder cannot collide.
- `templates/yngaiplaybookreadme.md`: `yngorch` writes it as `<root>/.yngaiplaybook/README.md` on every install, with the playbook version filled in. It explains each file, who owns it, whether the installer overwrites it, and the merge keys.
- `yngorch` (`.ps1` and `.sh`) moves an older `.yngorchestrator/` (1.2.0-1.4.0) or `.orchestrator/` (1.1.0) into `.yngaiplaybook/`: `config.yml` becomes `yngorchestratorconfig.yml`, `runs/` becomes `yngorchestratorruns/`, other files keep their names, one line per item. When `.yngaiplaybook/` already exists, or both old folders do, it moves nothing and warns.

### Changed
- `/yngorchestrator` reads and writes only the `.yngaiplaybook/` paths. A run on a root that still has `.yngorchestrator/` or `.orchestrator/` and no `.yngaiplaybook/` stops before taking the lock and names `yngorch` to run; the skill never migrates.
- `templates/orchestrator-config.yml` is renamed `templates/yngorchestratorconfig.yml`.
- README, INSTALL and guide sections 6 and 25 name the new paths and link to the folder's README. The spec gains R23-R27.

---

## [1.4.0] — 2026-10-09

`/yngorchestrator` runs from anywhere in the project, on any issue.

### Added
- `skills/yngorchestrator/locate.md`: `/yngorchestrator <issue>` takes a number, `#<n>` or the issue's URL, from the project root, any worktree or any folder below one. It finds the root, checks the issue is in `origin`'s repository, tells its kind (Epic, slice or standalone), and offers to reopen a closed issue. With no argument inside a worktree, it takes the Epic recorded on the branch.
- `skills/yngorchestrator/worktree.md`: finds the issue's branch (a `Branch:` line in the issue, else `*/<n>-*`, locally then on `origin`) and brings it and its worktree to a known state: fast-forwards a branch behind `origin`, creates a missing worktree or branch, and links a new worktree through `yngshared`. A new Epic branch is created only once the person confirms its name; an Epic run stops when its spec is missing. A `fix/` branch records no `epicid`.
- `skills/yngorchestrator/scoped.md`: a run on a slice handles that slice only (Gate 1, its dependencies, one worker, the `slice-to-epic` merge, closing it) and names the slices its merge unblocked. A run on a standalone issue uses `fix/<n>-<name>` from `origin/main`, one worker with `PR BASE: main` and no spec, and the `fix-to-main` merge rule. Both check Gate 1 before creating any branch, and resume from the pull request on an issue at `workflow:in-review`.
- A run holds `.yngorchestrator/runs/<n>.lock` while it writes issue state, and stops when it finds one held. A slice run logs to, and locks, its Epic's log.
- `scripts/yngshared.ps1`, `scripts/yngshared.sh` (1.2.0): `-link` / `--link` also links `.shared/.claude/` into the project root's own `.claude/`, so a session started at the root finds the skill and worker. `yngorch` links the root along with every worktree.

### Changed
- Every command of a run names its target by absolute path (`git -C`, `git --git-dir`, `gh -R`), so the session stays where it started.
- `dispatch.md` hands a standalone issue's worker `PR BASE: main`; `slice-worker` accepts `SPEC: none`.
- README, INSTALL and guide section 25 say the command runs from anywhere in the project and takes an Epic, a slice or a standalone issue; INSTALL starts an Epic through the orchestrator instead of by hand. The spec gains R14-R22.

---

## [1.3.0] — 2026-10-09

One install command also gives you `yngv`.

### Added
- `scripts/yngorch.ps1`: installs `yngv` per user, as `yngv.ps1` plus a `yngv.cmd` shim in `$HOME\.local\bin`, and adds that folder to your user PATH only when it is missing (existing `%VAR%` entries are kept unexpanded). `-BinDir` changes the folder; `-SkipViewer` leaves `yngv` out.
- `scripts/yngorch.sh`: installs `yngv` as `~/.local/bin/yngv`, executable. When that folder is not on PATH it prints the `export PATH=...` line to add and edits no startup file. `--bin-dir` changes the folder; `--skip-viewer` leaves `yngv` out.

### Changed
- README, INSTALL, guide section 25 and `templates/agents.md` say the installer sets up `yngv`; the spec gains R13.

---

## [1.2.0] — 2026-10-09

The orchestrator carries the YNG brand.

### Changed
- The orchestrator is now **YNG Orchestrator**: run it as `/yngorchestrator` (was `/orchestrate`), from `skills/yngorchestrator/`.
- `SKILL.md` identifies itself: `license` and a `metadata` block (display name, version, author, company, homepage) in its frontmatter, and a YNG Orchestrator banner under its title.
- Config and run logs live in `<root>/.yngorchestrator/` (was `<root>/.orchestrator/`).
- `scripts/yngorch.ps1`, `scripts/yngorch.sh` upgrade a 1.1.0 install in place: they move `.orchestrator/` to `.yngorchestrator/` with its config and run logs (warning, and leaving both, when both exist), and remove the old skill folder, its links in every worktree and its exclude line.
- README, INSTALL, guide section 25 and the config template use the new names; the spec moves to `docs/specs/yngorchestrator/`. The README's CC BY 4.0 line now names skills and agents.

### Fixed
- `scripts/yngorch.ps1`: run from the project root under Windows PowerShell 5.1, it no longer aborts on git's "not a git repository".

---

## [1.1.0] — 2026-10-08

The dispatcher, as an agent.

### Added
- `skills/orchestrate/` — the orchestrator skill (`/orchestrate`): plans an Epic into outcome-titled slices, dispatches only slices a person promoted to worker subagents in their own worktrees, acts on each completion report, and closes slices after a person merges. Steps in `plan.md`, `dispatch.md`, `track.md`; the report format in `report.md`.
- `agents/slice-worker.md` — the worker agent: carries one slice from its worktree to an open pull request into the Epic branch and ends with a completion report.
- `templates/orchestrator-config.yml` and `skills/orchestrate/merge.md` — merge rules: per path (`slice-to-epic`, `epic-to-main`, `fix-to-main`), `required` (a person merges, the default) or `auto` (the orchestrator merges once the work is done, checks pass and no decision is open).
- `docs/specs/orchestrator/` — the feature's requirements and decisions.
- `guides/epic-workflow.md` section 25 — running the dispatcher as an orchestrator: merge rules, install and run.
- Standalone install: the orchestrator, its config and its run logs live in the project root beside `.bare/` (`.shared/.claude/`, `.orchestrator/`), linked into worktrees by `yngshared` and hidden by `.bare/info/exclude`. Nothing is committed to the project.
- `scripts/yngorch.ps1`, `scripts/yngorch.sh` — install or upgrade the orchestrator with one command, from anywhere inside a project; also creates the workflow labels.
- `INSTALL.md` — installing the orchestrator two ways: by hand, or by pointing your agent at this repository; includes the procedure the agent follows.

### Changed
- Gate 2 reworded from "a person merges" to "a person decides the merge, by hand or by config" across the guide, README and agent template; the guide gains *Gate 2 by policy* (section 6), and rules 8 and 12 match.

---

## [1.0.0] — 2026-10-05

First public release. Carried over from the author's private onboarding repository, generalised for anyone to use.

### Added
- `guides/epic-workflow.md` — Epic Workflow: Epics, slices and specs on a bare repository + Git worktrees layout, with the two people-only gates (a person promotes, a person merges).
- `templates/agents.md` — agent onboarding template: placeholders for the orchestrator profile and rules, with the author's profile as a marked example and the playbook's default guidelines.
- `templates/context.md` — per-project context template, read after `agents.md`.
- `templates/claude.md` — entry point for Claude that defers to `agents.md`.
- `scripts/yngv.ps1`, `scripts/yngv.sh` — CLI file viewer (rendered markdown in the browser, plain text otherwise).
- `scripts/yngshared.ps1`, `scripts/yngshared.sh` — link or copy shared private files from `.shared/` into worktrees.
- `README.md`, `LICENSE` (CC BY 4.0, guides and templates), `LICENSE-CODE` (MIT, scripts), `VERSION`.
