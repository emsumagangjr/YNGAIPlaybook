# YNG Resume: Requirements

Epic: #198 · Branch: `epic/198-yngresume`

## Purpose

A reboot, a logout or a core crash kills herdr-core's **holder**, and
every terminal it was keeping dies with it. Herdr restores the spaces,
their tabs and their folders, then recovers each kept terminal *"using
its OSC 7577 resume command, if available, or a shell"* (`hc run
--help`). Claude Code announces no such command — `7577` does not occur
anywhere in the 2.1.268 binary — so every pane comes back a bare shell.
The spaces are right, the folders are right, and the agents are gone.

This is documented behaviour: not a Herdr bug, and not a playbook bug.
Nothing is lost either, because a **session** survives the **agent**
that was reading it. But there is no way back to one except finding its
id by hand, once per space.

Measured on 2026-12-17 08:00:31:

``` text
core: holder pid=27008 instance=055f50bb…: stopped_by_restart, live terminals lost=17, unexpected
core: holder pid=22916 instance=53547b4d…: EOF, live terminals lost=0, expected drain
```

Ten sessions were open, and **none of them were playbook runs** — they
were hand-started agents in `opsportal`, `ERP_Django`, `Spotit` and
`PythonScripts`. The loss is machine-wide and has nothing to do with
Epics; a recovery scoped to this playbook's runs would have recovered
none of the ten.

This feature adds **`yngresume`**: a local, machine-wide command that
offers back the agents a holder's death took, and puts them back in the
panes they were taken from.

``` text
   holder dies ──► Herdr restores spaces, tabs, folders ──► every pane a bare shell
                                                                      │
   yngresume ─────────────────────────────────────────────────────────┘
        │
        ├─ hc ls --json ──────────► local live panes whose argv is a bare shell  (R3)
        │                                        │
        ├─ ~/.claude/projects/ ───► the substantive sessions for each pane's folder  (R4)
        │                                        │
        ├─ print the whole proposal ─────────────┘  one row per pane (R5)
        │
        ├─ ask, one pane at a time, default no  (R6)
        │
        └─ hc send <address> "claude --resume <id> --name …"  into the pane already there  (R7)
```

It is **not** an orchestrator command. Machine-wide recovery is not the
dispatcher's business: it has no `/yngresume`, no step in `SKILL.md`,
and no R-number under
[yngorchestrator](../yngorchestrator/requirements.md). The words this
spec uses for a session, an agent, a space, a terminal, a holder and a
lost terminal are fixed in [GLOSSARY.md](../../../GLOSSARY.md), and
this spec does not redefine them.

## Deliverables

``` text
scripts/yngresume.ps1, scripts/yngresume.sh   find, propose, confirm, resume (R2-R9)
scripts/yngorch.ps1, scripts/yngorch.sh       step 7 installs yngresume beside yngv and yngboard (R10)
docs/specs/yngresume/requirements.md          this file
docs/specs/yngresume/decisions.md             the options refused (already on the branch)
docs/specs/yngresume/fixtures/                the recorded lost panes R3.4 and R12 are checked against (R3.7)
GLOSSARY.md                                   candidate terminal, substantive session, proposal (R13)
guides/epic-workflow.md                       section 27: a lost terminal, why agents do not come back, yngresume (R14)
README.md, INSTALL.md                         yngresume in the scripts list, the install step, the PATH note (R14)
VERSION, CHANGELOG.md, guide header           1.22.0 (R15)
```

------------------------------------------------------------------------

## R1 What a holder's death costs

1.  Three things fail independently, and `yngresume` exists because
    only the middle one fails here: the **space** comes back, the
    **agent** does not, and the **session** was never lost. A message
    that says only "the session didn't start" does not say which one is
    missing, which is why [GLOSSARY.md](../../../GLOSSARY.md) fixes the
    three words and every message below uses them.
2.  A **lost terminal** keeps its address, its space, its tab and its
    `cwd`. What it loses is the program that was running in it. Herdr
    replaces that program with a shell, so the pane is live, usable and
    sitting at a prompt in exactly the right folder — which is why
    recovery sends a command into it rather than building anything new
    (R7).
3.  Stopping the holder before a planned restart (`hc server stop`)
    makes the loss **deliberate** — `EOF, expected drain, lost=0` in the
    core log, against the `stopped_by_restart, unexpected` case — and
    restores **no agents**. It is hygiene, not a fix, and R14.4 requires
    it to be said that way wherever it appears.

## R2 The `yngresume` command

1.  `yngresume`, run with no argument, proposes the agents this machine
    lost and resumes the ones confirmed. It is `scripts/yngresume.ps1`
    and `scripts/yngresume.sh`, a matched pair that behave alike,
    message for message, as `yngv` and `yngboard` do.
2.  It takes **no positional argument**. Its flags are:

    | Flag                                    | What it does |
    |-----------------------------------------|--------------|
    | `-h`, `--help` (`-Help` in PowerShell)  | print the script's own header and exit 0 |
    | `--remote-control` (`-RemoteControl`)   | resume with Remote Control on (R8.3) |

    Anything else is refused with the usage on standard error, before
    anything is read, and exits 2.
3.  Exit codes:

    | Code | When |
    |------|------|
    | 0    | the proposal was printed, and every confirmed resume was sent — including when nothing was confirmed |
    | 0    | nothing was lost: one line saying so (R5.5) |
    | 1    | `hc` is not on PATH, or its server is not running, or `~/.claude/projects/` does not exist |
    | 2    | an argument it does not take |

    Nothing lost is a **good** outcome, not a failure: it exits 0.
4.  It runs from any folder. Nothing about it is per-project: it does
    not look for `.bare/`, it does not read a project config, and it
    works the same from the home directory as from a worktree.
5.  It may be run again at any time. A pane that now holds a live agent
    is no longer a candidate (R3.5), so a second run proposes only what
    is still lost, and a run on a fully recovered machine is R2.3's
    second row.

## R3 Which terminals are candidates

1.  The terminals come from `hc ls --json`, whose `terminals` array
    gives each one's `address`, `agent`, `cwd`, `state` and `where`;
    `hc get <address> --json` gives one terminal's `argv` and `labels`.
2.  A terminal is a **candidate** when all four hold:

    | Test              | Rule |
    |-------------------|------|
    | local             | `address` holds no `/`; a `<machine>/<id>` address is another machine's (R9.2) |
    | live              | `state` is `live` |
    | lost its program  | `argv` is a bare shell (R3.3) |
    | not this pane     | its address is not the terminal `yngresume` is itself running in |

3.  **`argv` is the test, not `agent`.** An argv is a bare shell when it
    holds exactly one element whose file name, without its extension and
    folded for case, is one of `pwsh`, `powershell`, `cmd`, `bash`,
    `zsh`, `sh`, `fish`. An argv with more than one element kept the
    command it was created with and was therefore never replaced.
4.  The `agent` field **cannot** carry this test, and the Epic body's
    "`hc ls` reports the difference directly" holds only where a pane
    was created with `claude` as its program. Measured on 2026-12-21, on
    the machine of the Purpose's log:

    | Terminal                         | `argv`                                            | `agent`       | `status` |
    |----------------------------------|---------------------------------------------------|---------------|----------|
    | `t77`, live orchestrator run     | `pwsh.exe -NoExit -Command & 'claude' '--name' …` | `pwsh.exe`    | `null`   |
    | `t5t`, `t60`, `t66`, `t6n`, lost | `pwsh.exe`                                        | `pwsh.exe`    | `null`   |
    | `machine-b/t1r`, live run        | —                                                 | `claude-code` | `done`   |

    A pane running a live orchestrator run on Windows reports
    `agent: pwsh.exe` and `status: null`, exactly like a lost one,
    because the launcher starts the agent *inside* a shell
    (`launch.md`, *The Herdr app*). Testing on `agent` alone would offer
    a live run as lost, and `hc send`-ing a resume into it would start a
    second agent inside a running one. `argv` separates them on every
    platform, and separates them for a pane created as `claude` directly
    as well.
5.  `agent` is still read, as an **exclusion only**: a terminal whose
    `agent` is `claude-code` is never a candidate, whatever its argv.
6.  Each candidate carries forward its `address`, its `cwd`, and its
    space name — the part of `where` before ` / `, the tab index being
    the part after. A candidate with no `where` uses its `cwd`'s folder
    name.
7.  **The fixture.**
    `docs/specs/yngresume/fixtures/lost-panes-2026-12-21.json` is the
    machine of the Purpose's log, recorded four days after the holder
    died and before a single lost pane had been closed or reused: one
    run of `hc ls --json` and `hc get <address> --json` over all 29
    terminals, 26 of them local, 25 of those lost. It exists because
    the state cannot be made again — `hc server stop` drains with
    `lost=0` and leaves no lost terminal behind (R1.3) — so **R3.4's
    table and R12's three measurements are checked against this file**,
    not against whatever the machine happens to hold on the day. It is
    a recording and not a test: nothing in the build reads it, and the
    README beside it says what was captured, when, and what the machine
    had just been through. It carries addresses, argv, cwd, labels,
    state and status, and no session content:
    `~/.claude/projects/` was not opened to make it, so R4 has no
    fixture and is measured on a live machine. It is **anonymised**,
    and this repository is public: every path, user name, space name
    and machine name in it is a stable pseudonym, and the mapping back
    is not in the repository. What anonymising had to preserve is what
    the requirements test on — the argv element count and its
    `-Command` payload, the `<machine>/<id>` address shape R9.2 reads,
    the ` / <n>` suffix R3.6 parses, and one folder sitting below
    another for R4.3 — so a pseudonym is never a reason a measurement
    cannot be made. The file and its README both carry the account of
    what was replaced; a later recording is anonymised the same way
    before it is committed.
8.  The recording does not bear out R3.3 **as written**. Every local
    pane on it has a four-element argv — the shell, `-NoExit`,
    `-Command`, and a payload — so the one-element test matches none of
    the 29, the 25 lost included. What separates them is the payload:
    the prompt shim herdr-core installs on a replaced pane, against the
    command a live pane was created with. The rule R3.2 tests on is to
    be settled against the fixture before R3 is built; until it is,
    R3.4's `argv` column, which abbreviates a lost pane to `pwsh.exe`,
    is read as the leader of that argv rather than the whole of it.

## R4 Which sessions a candidate has

1.  Claude Code keeps sessions at
    `~/.claude/projects/<slug>/<session id>.jsonl`, one JSON record per
    line. Every record carries `cwd`, `sessionId`, `gitBranch`,
    `version` and `timestamp`.
2.  A candidate's sessions are found by its `cwd`, and **the match is
    made on the `cwd` in the data, never on the folder name**. `<slug>`
    is Claude Code's own encoding of a path and is not this project's to
    depend on: it is used only as a fast path, and every file it finds
    is confirmed by reading `cwd` out of the file's head. With no slug
    match, every folder under `~/.claude/projects/` is scanned the same
    way. Reading a session's head is enough for this, so the scan stays
    cheap across files of any size.
3.  Paths are compared after normalising separators, a trailing
    separator, and, on Windows, case — the same normalisation
    `launch.md` applies when it matches a lock's worktree against a
    terminal's `cwd`.
4.  A session is **substantive** when it holds at least one user message
    that is not a local-command caveat — the wrapper Claude Code puts
    around a slash command's output. **Size is not the test.** In
    `epic177-yngboardcommand` the newest session is a 2.8 KB `/clear`
    stub and the real one is 1.6 MB from five days earlier; `claude -c`
    resumes the stub. A folder whose sessions are all stubs has nothing
    to resume and is not offered.
5.  A candidate with no substantive session is **dropped**, not shown.
    After the 2026-12-17 loss all 25 local terminals were bare shells,
    including the ones that are meant to be shells; offering them all
    turns the confirm step into something to click through.

## R5 The proposal

1.  Every candidate that survives R4 gets one row, and **the whole
    proposal is printed before a single question is asked**, so the
    person sees the scale before deciding anything.
2.  A row names the space, the address, the folder, the branch, and the
    one session proposed for it:

    ``` text
    YNGAIPlaybook · epic177-yngboardcommand            t6k
      C:\Work\Repos\YNGAIPlaybook\epic177-yngboardcommand   epic/177-yngboardcommand
      [1] 1cc51876  1.5 MB  2026-11-26  "confinue"
    ```

    The session line is its short id, its size, the date of its last
    record, and its **opening line**: the first substantive user message
    (R4.4), on one line, whitespace collapsed, trimmed with an ellipsis
    past 70 characters. `gitBranch` from the session's head gives the
    branch; a session that records none leaves the field out.
3.  The session proposed is the **largest substantive** one for that
    folder, not the newest, for the reason R4.4 measures. Recency is
    shown, never obeyed.
4.  A folder with more than one substantive session lists the others
    under the proposed one, numbered `[2]`, `[3]`, …, newest first, so a
    person who recognises a different conversation can choose it (R6.3).
    At most five are listed, with a line naming how many more there are.
5.  With no candidate at all, or none with a substantive session, it
    prints one line — `nothing to bring back: no terminal on this
    machine lost an agent` — and exits 0 (R2.3).
6.  Rows are ordered by folder, so several panes on one worktree sit
    together.

## R6 Confirming, one at a time

1.  Nothing is sent before the person answers, and nothing is confirmed
    in bulk. Each candidate is asked for separately, in the order
    proposed.
2.  The answer is `y` to resume, `n` to skip, `q` to stop asking and
    resume what was already confirmed. **Enter is `n`.** A default of
    yes would make a held-down Enter relaunch every agent on the
    machine, which is the thing R9.1 exists to prevent.
3.  A number picks a different session from that row's list (R5.4) and
    confirms it in one answer.
4.  An unrecognised answer re-asks the same candidate. The question is
    never skipped past.
5.  With no terminal to ask in — standard input is not a terminal — it
    prints the proposal, says that confirming needs a terminal, and
    exits 0 without sending anything. It never falls back to resuming
    unasked.

## R7 Resuming into the pane that is already there

1.  A confirmed candidate is resumed by sending the command into its own
    pane:

    ``` bash
    hc send <address> "claude --resume <session id> --name \"<name>\""
    ```

2.  It is **always `hc send`, never `hc run`**. The pane survived the
    holder's death in the right space and the right folder; adopting a
    fresh terminal would leave the space holding two where one was
    wanted (`decisions.md`, 2026-12-18).
3.  One send per confirmed candidate, in the order proposed, each
    followed by one line naming the space, the address and the short
    session id.
4.  A send that fails is reported with `hc`'s own message and the run
    goes on to the next candidate. One failure never stops the others,
    and a run with any failure still exits 0: the proposal was made and
    the rest were sent.
5.  It sends and does not wait. `--wait` would hold the terminal for
    every resumed agent in turn, and nothing here needs the turn's
    result.

## R8 The name, and Remote Control

1.  `--name` carries the candidate's space name (R3.6), so the prompt
    box, the terminal tab and `/resume` all say which worktree the
    resumed conversation belongs to — the same name `launch.md` gives an
    instance it starts.
2.  A name containing a `"` or `\` is escaped for the shell the send
    lands in. The names this playbook creates
    (`YNGAIPlaybook · epic198-yngresume`) contain neither, but a space
    renamed by hand may.
3.  **Remote Control is off unless `--remote-control` is passed.** It
    makes a session reachable from outside the machine; nothing on disk
    records which runs had it, and guessing it on for ten sessions at
    once is not a default. With the flag, `--remote-control "<name>"`
    follows `--name "<name>"`, as `launch.md` places it. The flag
    applies to every resume in the run, not per candidate.

## R9 Local only, manual only, no state of its own

1.  **It never fires by itself.** Not from `yngorch`, not from a shell
    profile, not from the Herdr app's start, not from the orchestrator.
    Relaunching several agents that will then act on repositories is a
    person's decision, and the moment it would fire is the moment they
    are still logging in.
2.  **Other machines are not offered.** `hc` can reach them, and a
    second machine's holder can die the same way, but a tool that
    relaunches agents onto a repository nobody is watching is not what a
    person reaches for while their own machine is coming back. Remote
    terminals are counted in one line after the proposal — `3 terminals
    on machine-b not offered: yngresume is local only` — so their
    absence is visible rather than silent.
3.  **It writes no state.** No config key, no run log line, no file of
    its own, nothing under `.yngaiplaybook/`. It reads `hc ls`, `hc get`
    and `~/.claude/projects/`, and its only write of any kind is
    `hc send` (R7.1).
4.  It mints no session id. Minting a UUID at launch and recording it
    with the run would make recovery exact, and was adopted and then
    dropped: once every pane is proposed and confirmed, it buys
    exactness for playbook runs alone, at the price of a second path
    through recovery and a change to the orchestrator's launch. Additive
    later if proposing proves tiresome.

## R10 The install

1.  `yngorch` installs `yngresume` per user, in **step 7**, the step
    that already copies `yngv` and `yngboard`: a `.ps1` and a `.cmd`
    shim on Windows, the `.sh` on macOS and Linux, into `-BinDir` /
    `--bin-dir`, which goes on the user PATH when it is not there yet.
    Per user and not per project is what a machine-wide tool wants.
2.  **`--skip-viewer` does not skip it.** That flag leaves out `yngv`,
    and `yngboard` with it, because `yngboard` opens a board *with*
    `yngv` (yngboard R9.4). `yngresume` opens nothing in a browser and
    never calls `yngv`, so nothing about it depends on the viewer. Step
    7 prints its outcome on its own line, and prints it even when the
    viewer line says `skipped`.
3.  Step 7 checks for `hc` on PATH. Missing, it is a `warning` naming
    herdr-core and saying `yngresume` is installed but will exit 1 until
    `hc` is there — never a stop, since a machine without herdr has
    nothing for `yngresume` to recover and the rest of the install is
    unaffected.
4.  The installer's closing summary gains a line for it, beside
    `yngboard`'s: *To bring back agents a reboot lost: `yngresume`*.

## R11 What `yngresume` is not

Each of these was considered and refused; `decisions.md` beside this
file carries the reasoning and the date.

| Not                                                             | Because |
|-----------------------------------------------------------------|---------|
| re-dispatching a lost run from durable state                    | resuming the conversation keeps the agent's in-flight reasoning |
| scoped to this playbook's runs                                  | none of the ten lost sessions was a playbook run |
| picking a session automatically, by recency or size             | the newest session in a worktree in daily use is routinely a stub (R4.4) |
| offering every shell with no agent in it                        | all 25 terminals qualified, including the ones meant to be shells (R4.5) |
| Remote Control on by default                                    | nothing on disk records which runs had it (R8.3) |
| firing on app start or first `yngboard`                         | the two-gate rule applies to a machine coming back (R9.1) |
| minting a session id at launch                                  | exactness for playbook runs only, at the price of a second path (R9.4) |
| `pwsh -NoExit -Command "claude --continue"` as a pane's program | a lost terminal's original command is never run again (R1.2) |
| adopting a fresh terminal (`hc run --keep`)                     | the pane is already in the right space and folder (R7.2) |
| recovering terminals on other machines                          | a repository nobody is watching (R9.2) |
| treating a clean shutdown as the fix                            | `expected drain` still restores no agents (R1.3) |

## R12 To settle before release

These are open measurements, not design questions. Each is settled by
running it on the machine of the Purpose's log, and its answer recorded
in `decisions.md` as a dated line. What that machine held is recorded
in R3.7's fixture, so a measurement made later still has the state it
was asked about to check itself against.

1.  **`hc send` into an idle shell.** A shell terminal reports
    `status: null` and `turn: 0` (R3.4), so `hc send --if idle`, whose
    values are `idle` and `working`, may match nothing for a candidate.
    Settle whether to send unconditionally or to gate on something `hc`
    does report for a shell, and state the choice in the script's
    header.
2.  **`--resume` composing with `--name`.** Both flags exist in 2.1.268.
    Confirm that a resumed session takes the new display name and keeps
    its own session id rather than forking a new one — a fork would
    leave the conversation on disk under two ids and make the next
    proposal ambiguous.
3.  **Whether a send reaches a pane whose space is not in front.**
    `launch.md` selects a space before working in it
    (`herdr-app do space.select`). If a send needs the space selected,
    recovering ten spaces would bring each to the front in turn, and
    R5.1's "print everything first" becomes the only warning the person
    gets. Settle it before R7.3's ordering is written.

## R13 Vocabulary

1.  [GLOSSARY.md](../../../GLOSSARY.md) already fixes **session**,
    **agent**, **space**, **terminal**, **holder**, **lost terminal**
    and **resume command**. This spec uses them as written and redefines
    none of them.
2.  It adds three, under *Losing them*:

    - **Candidate terminal**: a local, live terminal whose argv is a
      bare shell — one that lost its program and has not had another
      started in it (R3.2).
    - **Substantive session**: a session holding at least one user
      message that is not a local-command caveat. A session that is only
      a slash command is a stub (R4.4).
    - **Proposal**: the whole list `yngresume` prints before it asks
      anything: one row per candidate, with the session it would resume
      (R5).

3.  *Avoid* lines, as the glossary writes them: for candidate terminal,
    *dead pane*, *orphan*; for substantive session, *real session*,
    *big session*; for proposal, *menu*, *prompt*.

## R14 Documentation

1.  `guides/epic-workflow.md` gains **section 27**, after section 26's
    Herdr sidebar and outside section 25's orchestrator material, for
    the reason the Purpose gives: this is machine-wide, not the
    dispatcher's. It says what a lost terminal is, why the agents do not
    come back (the absent OSC 7577 resume command, with the
    `hc run --help` wording and the verified-absent marker in 2.1.268),
    and how `yngresume` proposes and confirms.
2.  `README.md`: `yngresume.ps1 / .sh` in the scripts tree beside `yngv`
    and `yngboard`, and one sentence where the install is described
    saying `yngorch` puts it on the PATH.
3.  `INSTALL.md`: `yngresume` in step 7's description, the note that
    `--skip-viewer` does **not** leave it out and why (R10.2), the `hc`
    warning (R10.3), and the PATH line that already names where `yngv`
    and `yngboard` went.
4.  Everywhere a clean shutdown appears — the guide section, the script
    header, `README.md` — it is said **plainly** to restore no agents
    (R1.3). Written any other way it will be read as the fix, and the
    person who reads it that way will stop their holder before a reboot
    and lose their agents anyway.
5.  Nothing in `skills/yngorchestrator/` changes. No step file mentions
    `yngresume`, and `SKILL.md`'s `metadata.version` stays at its
    current value (R15.2).

## R15 Version

1.  `VERSION` and the version in the header of `guides/epic-workflow.md`
    to **1.22.0**: additive, with no setting renamed, no file removed
    and no existing behaviour changed.
2.  `SKILL.md`'s `metadata.version` is **not** moved. It tracks the
    orchestrator skill, which this feature does not touch (R14.5); it
    already sits below `VERSION` for the same reason.
3.  A `## [1.22.0]` entry in `CHANGELOG.md` with an **Added** heading:
    the command, its proposal-and-confirm shape, the install in step 7,
    the guide section, and the three glossary terms. Its **Notes** say
    what was checked and what was not, as every entry does, and name
    R12's three measurements among what was checked — or the release
    waits.
4.  `decisions.md` beside this file carries the options refused, and
    gains one dated line per R12 measurement once it is made.

------------------------------------------------------------------------

## Upstream, and not a deliverable

The only fix that makes this automatic, in every repo, for everyone, is
Claude Code announcing an OSC 7577 resume command — then Herdr restores
agents with no tooling here at all. The case is complete: the core log,
the `--keep` semantics, and the marker verified absent from the current
build. Worth filing with Anthropic, and nothing in this Epic waits on
it. `yngresume` stays useful whether or not it ships.
