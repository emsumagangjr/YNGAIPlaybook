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
were hand-started agents in four unrelated repositories, none of them
this one. The loss is machine-wide and has nothing to do with Epics; a
recovery scoped to this playbook's runs would have recovered none of
the ten.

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
        └─ hc send --if idle <address> "claude --resume <id> --name …"  into the pane already there  (R7)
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
guides/epic-workflow.md                       section 27: a lost terminal, why agents do not come back, yngresume; section 25 counts the installed commands (R14)
README.md, INSTALL.md                         yngresume in the scripts list, the install step, the PATH note, jq on macOS and Linux (R14)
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
    anything is read, and exits 2. `yngresume.ps1` takes
    `--remote-control` as well as `-RemoteControl`, because the
    `yngresume.cmd` shim passes its words through untouched and the pair
    is then spelled the same way from either shell (R2.1).
3.  Exit codes:

    | Code | When |
    |------|------|
    | 0    | the proposal was printed, and every confirmed resume was sent — including when nothing was confirmed |
    | 0    | nothing was lost: one line saying so (R5.5) |
    | 1    | `hc` is not on PATH, or its server is not running, or the sessions folder does not exist, or (`yngresume.sh` only) `jq` is not on PATH |
    | 2    | an argument it does not take |

    Nothing lost is a **good** outcome, not a failure: it exits 0.
    `yngresume.sh` reads JSON with `jq`, which macOS and most Linux
    installs do not carry by default, so a missing `jq` is named in its
    own line and is the same kind of answer as a missing `hc`:
    something to install, with nothing read and nothing written in the
    meantime. `yngresume.ps1` uses PowerShell's own `ConvertFrom-Json`
    and needs neither.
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

3.  **`argv` is the test, not `agent`**, and what it tests is the
    payload, not the number of elements. An argv is a **bare shell** —
    it **lost its program**, and the two phrases mean this one thing
    wherever this spec and the glossary use them — when both of these
    hold:

    - its **leader is a shell**: the file name of `argv[0]`, without its
      extension and folded for case, is one of `pwsh`, `powershell`,
      `cmd`, `bash`, `zsh`, `sh`, `fish`;
    - **nothing after the leader names a program**: every later element
      is either an **option** (R3.9) or the **payload** of a command
      switch (`-Command`, `-c`, `/c`, `/k`) that begins with one of
      herdr-core's prompt shim prefixes:

      | Prefix                | Shell      | Recorded in                 |
      |-----------------------|------------|-----------------------------|
      | `$global:__hc_prompt` | PowerShell | `hc 0.1.23`, R3.7's fixture |

    A pane whose program herdr-core could not bring back comes back as
    a shell carrying that shim and nothing else. A pane that kept its
    program carries the program: as a `-Command` payload
    (`& 'claude' '--name' …`), as a script after `-File`, or as a bare
    argument (`bash run.sh`) — each of which this rule reads as a
    program, because it is neither an option nor the shim. The rule is
    written that way round, rather than as a list of the switches a
    shell takes, so that a switch nobody here has thought of cannot
    turn a live pane into a candidate.

    **The shim is matched by prefix, never in full.** The shim is
    herdr's to change between versions, and a literal match would
    quietly stop recognising lost panes after a herdr upgrade: the
    failure would be silent and in the direction that loses agents —
    `yngresume` would propose nothing, and the person would read that
    as nothing to bring back. The prefix is the shim's first statement,
    which names herdr-core's own `__hc_` variable: the narrowest thing
    that survives a rewrite of the shim's body. A shim recorded for
    another shell is added to the table with the version it was seen
    in; until one is, a pane of that shell is a candidate only when its
    argv carries no payload at all.
4.  The `agent` field **cannot** carry this test, and the Epic body's
    "`hc ls` reports the difference directly" holds only where a pane
    was created with `claude` as its program. Measured on 2026-12-21, on
    the machine of the Purpose's log:

    | Terminal                              | `argv`                                                              | `agent`       | `status` |
    |---------------------------------------|---------------------------------------------------------------------|---------------|----------|
    | `t77`, live orchestrator run          | `pwsh.exe -NoExit -Command "& 'claude' '--name' … '/yngorchestrator 198'"` | `pwsh.exe`    | `null`   |
    | `t5t`, `t60`, `t66`, `t6n` and 21 more, lost | `pwsh.exe -NoExit -Command "$global:__hc_prompt = $function:prompt; …"` | `pwsh.exe`    | `null`   |
    | `machine-b/t1r`, live run elsewhere   | `powershell.exe -NoLogo -NoExit -Command "& 'claude'"`              | `claude-code` | `done`   |

    Every local pane's argv is the shell, `-NoExit`, `-Command` and a
    payload, whether it lost its program or not: the **payload** is the
    whole of the difference, which is why R3.3 tests it and why this
    column shows it in full. An earlier version of this table
    abbreviated a lost pane's argv to `pwsh.exe`, and that abbreviation
    is how "exactly one element" survived review once already (R3.8).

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
    a recording and not a test: no build step reads it, and the README
    beside it says what was captured, when, and what the machine had
    just been through. What it does support is being read *instead of*
    the machine — `YNGRESUME_RECORDING=<file> yngresume` lists and
    proposes against the recording, calling `hc` not at all — which is
    how R3.3's rule is checked against the 25 lost panes by anyone, on
    any machine, long after that state is gone. It carries addresses, argv, cwd, labels,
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
8.  **The recording settled R3.3, by refuting it.** R3.3 first read
    "exactly one element whose file name is a shell". Every local pane
    on the recording has a four-element argv — the shell, `-NoExit`,
    `-Command` and a payload — so that test matched none of the 29, the
    25 lost included, and R3 as written would have recovered nothing.
    What separates them is the payload: the prompt shim herdr-core
    installs on a replaced pane, against the command a live pane was
    created with. R3.3 above is what replaced it, decided by the person
    on 2026-12-21 and dated in `decisions.md`. Checked against the
    recording, the rule now in R3.3 selects **the 25 panes the fixture
    marks lost and nothing else**: not the live local pane (`t77`), and
    not the three on `machine-b`. That check is repeated by running
    `yngresume` against the recording, as the fixture's README says.
9.  **An option and a cmd switch are two tests, not one character
    class.** R3.3's *option* reads:

    | Element begins with | Is an option when |
    |---------------------|-------------------|
    | `-`                 | always — every shell in R3.3's list spells its options this way |
    | `/`                  | the leader is `cmd`, **and** the element has a cmd switch's shape: `/` then one letter or `?`, optionally `:` or `=` and more — `/c`, `/k`, `/q`, `/?`, `/v:on` |

    Anything else beginning with `/` **names a program**. The first
    version of this rule read "it begins with `-` or `/`" and was
    written on Windows, where `/c` and `/k` are how `cmd` spells a
    switch. On macOS and Linux a leading `/` is an **absolute program
    path**, so a pane whose argv names its program that way —
    `/bin/bash -l /usr/local/bin/run.sh` — read as carrying no program
    and a **live agent was selected as lost**. R3.4 exists to stop
    exactly that, and while `yngresume` only printed a proposal the
    fault only mis-printed; with R7 it becomes a resume typed into a
    running agent.

    Checked both ways, as R3.8's rule is: against the recording, where
    the rewritten test still selects **the 25 panes it marks lost and
    nothing else**; and against synthetic argvs, where
    `/bin/bash -l /usr/local/bin/run.sh`, `/bin/sh -c /usr/bin/claude`
    and `cmd.exe /c "claude --name x"` read as **live**, while
    `/bin/bash`, `/usr/bin/zsh -i`, `/opt/homebrew/bin/fish` and
    `cmd.exe /k` read as **lost**.

## R4 Which sessions a candidate has

1.  Claude Code keeps sessions at
    `~/.claude/projects/<slug>/<session id>.jsonl`, one JSON record per
    line, under `$CLAUDE_CONFIG_DIR` where that is set — Claude Code's
    own variable, which `yngresume` reads rather than inventing one of
    its own. A conversation record carries `cwd`, `sessionId`,
    `gitBranch`, `version` and `timestamp`; the housekeeping records a
    file opens with (`mode`, `last-prompt` and the like) carry none of
    them, so what is read out of a head is the **first record that
    carries the field**, not the first record.
2.  A candidate's sessions are found by its `cwd`, and **the match is
    made on the `cwd` in the data, never on the folder name**. `<slug>`
    is Claude Code's own encoding of a path and is not this project's to
    depend on: it is used only as a fast path, and every file it finds
    is confirmed by reading `cwd` out of the file's head. A slug that
    matches no folder, and a slug folder that confirms nothing, both
    fall back to every folder under the sessions folder, scanned the
    same way. Reading a session's head — its first hundred records for a
    `cwd`, its first two hundred for what it holds (R4.4) — is enough
    for both, so the scan stays cheap across files of any size, and the
    fallback reads each file's head once for the whole run rather than
    once per candidate.

    **Nothing reads a session end to end.** The one field that is not in
    the head is R5.2's date, which is the *last* record's: it is read
    from a bounded **tail** — the file's last 64 KB — so it costs a seek
    and one read whatever the session's size. The first version read
    every line of every session to find it, which cost **96 s on a
    110-file tree** and defeated this rule in the one place a person
    would notice. A file whose last record somehow falls outside the
    window falls back to a whole-file scan, so the window is a cost
    bound and never a correctness one.
3.  Paths are compared after normalising separators, a trailing
    separator, and, for a drive-rooted path, case — the same
    normalisation `launch.md` applies when it matches a lock's worktree
    against a terminal's `cwd`. A drive letter is what marks a path
    whose case does not matter, so a recording of a Windows machine
    read on any machine compares the same way.
4.  A session is **substantive** when its head holds at least one user
    message that is more than local-command machinery: either **prose**
    — text left once the caveat Claude Code wraps a slash command's
    output in, the `<command-…>` wrappers, `<local-command-stdout>`,
    `<local-command-stderr>`, a session reminder and a hook's output
    have been stripped — or a **tool result**, which says a turn ran in
    that session. A session that is only a slash command and its output
    is a **stub**. **Size is not the test.** In
    `epic177-yngboardcommand` the newest session is a 2.8 KB `/clear`
    stub and the real one is 1.6 MB from five days earlier; `claude -c`
    resumes the stub. A folder whose sessions are all stubs has nothing
    to resume and is not offered.
5.  A candidate with no substantive session is **dropped**, not shown.
    After the 2026-12-17 loss all 25 local terminals were bare shells,
    including the ones that are meant to be shells; offering them all
    turns the confirm step into something to click through. A candidate
    left with no session of its own once its folder's sessions have been
    dealt out (R5.3) is dropped the same way and for the same reason.
6.  A session's **id is its file name**, and that id is typed at a shell
    prompt (R7.1). A file under the sessions folder whose name is not
    one of Claude Code's session ids — anything outside
    `[0-9A-Za-z][0-9A-Za-z._-]*` — is **dropped rather than passed on**.
    Every session id is a UUID, so nothing a person would want is lost,
    and nothing that is not an id reaches a command line.

## R5 The proposal

1.  Every candidate that survives R4 gets one row, and **the whole
    proposal is printed before a single question is asked**, so the
    person sees the scale before deciding anything. One line above the
    rows gives the scale in figures: how many local terminals lost
    their program, of how many, and how many of those have a session to
    resume.
2.  A row names the space, the address, the folder, the branch, and the
    one session proposed for it:

    ``` text
    yngresume: 7 of 26 local terminals lost their program; 4 have a session to resume

    YNGAIPlaybook · epic177-yngboardcommand            t6k
      C:\Work\Repos\YNGAIPlaybook\epic177-yngboardcommand   epic/177-yngboardcommand
      [1] 1cc51876  1.5 MB  2026-11-26  "confinue"
      [2] 3f0a9b21  210.4 KB  2026-11-24  "/yngorchestrator 177"
      (2 more sessions in this folder)
    ```

    The session line is its short id, its size, the date of its last
    record as that record writes it, and its **opening line**: the
    first substantive user message (R4.4), on one line, whitespace
    collapsed, trimmed to 70 characters with an ellipsis. A session
    whose work was all done for a slash command has no such message,
    and shows the command that started it instead — `/yngorchestrator
    177` above — because a row with nothing in that field names no
    conversation at all. `gitBranch` from the session's head gives the
    branch; a session that records none leaves the field out.
3.  The session proposed is the **largest substantive** one for that
    folder, not the newest, for the reason R4.4 measures. Recency is
    shown, never obeyed.

    **Where several panes came back on one folder, its sessions are
    dealt out.** Rows are ordered so that a folder's panes sit together
    (R5.6), and the k-th of them is proposed the k-th largest of that
    folder's substantive sessions: the first pane the largest, the
    second the next, and so on. A pane the folder has run out of
    sessions for is dropped (R4.5).

    Five panes shared one folder in R3.7's recording, and proposing one
    session to all five would have offered to resume **one conversation
    into five panes** — five agents appending to one session file. The
    alternatives were refused: asking once per folder breaks R6.1's one
    question per pane, and leaving it for the person to skip makes the
    safe answer the one that takes the most work. Dealing keeps one
    question per pane, keeps every row truthful before a single question
    is asked (R5.1), and makes the common case — one pane per worktree —
    identical to what it was.
4.  A folder with more than one substantive session lists the others
    under the proposed one, numbered `[2]`, `[3]`, …, newest first, so a
    person who recognises a different conversation can choose it (R6.3).
    At most five are listed, with a line naming how many more there are.
5.  With nothing to propose it prints **one line** and exits 0 (R2.3),
    and the line says which of the two cases it is:

    - no candidate at all: `nothing to bring back: no terminal on this
      machine lost an agent`;
    - candidates, none with a substantive session: `nothing to bring
      back: <n> terminals lost their program, and no folder of theirs
      has a session to resume`.

    The second carries the count because a person who has just lost
    twenty-five panes is owed the difference between "nothing was lost"
    and "nothing can be brought back". R9.2's line still follows it
    where there are terminals on another machine.
6.  Rows are ordered by folder, so several panes on one worktree sit
    together — which is also what lets R5.3 deal a folder's sessions out
    across them; panes on the same folder are then ordered by address.
    The order is taken on the folder with separators and case folded, so
    the two scripts order alike.

    R2.1's *message for message* is a test the pair keeps failing in
    small ways, so the three places their languages differ by default
    are named here and each is made to match the other:

    | Where | `yngresume.sh` | `yngresume.ps1` must |
    |-------|----------------|----------------------|
    | the ordering key's case folding | `ascii_downcase`: `A`–`Z` and nothing else | fold ASCII only, not `ToLowerInvariant`, which folds the whole of Unicode |
    | the opening line's 70-character trim | jq counts **codepoints** | count codepoints, not .NET's UTF-16 code units, which also risks cutting a surrogate pair in half |
    | the bytes written out | UTF-8 | set its output encoding to UTF-8; Windows PowerShell writes the OEM code page, which turns the `·` in every space name this playbook builds into another character |
    | comparing one path with another | case-sensitive, R4.3 having already folded the only shape whose case does not matter | compare case-sensitively, and key its maps ordinally; both of PowerShell's defaults fold case |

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

    **One session is resumed at most once in a run.** A row's list is
    the folder's, so a number can still reach a session that dealing
    (R5.3) gave to another pane. One that was already confirmed is
    refused, with a line naming the pane holding it, and **the same
    candidate is asked again** — R6.4's shape, for the reason R5.3
    gives.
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
    hc send --if idle <address> "claude --resume <session id> --name \"<name>\""
    ```

    **The send is gated on `--if idle` and is never fired
    unconditionally** (R12.1), so a pane that is mid-command refuses the
    text rather than receiving it behind whatever is running. A pane
    that refuses is R7.4's case: reported, and the run goes on.

    Every candidate is asked about before anything is sent: the answers
    are collected first and the sends follow, in the order proposed, so
    `q` has a plain meaning (R6.2) and no pane is written to while the
    person is still answering about another.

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

    **The shell the send lands in is the pane's own**, read from its
    argv leader (R3.3) — not the shell `yngresume` happens to be running
    in, since either script can meet either kind of pane:

    | Pane's shell            | Escape character | Escaped |
    |-------------------------|------------------|---------|
    | `pwsh`, `powershell`    | backtick         | `` ` ``, `"`, `$` |
    | `cmd`                   | doubling         | `"` |
    | `bash`, `zsh`, `sh`, `fish` | backslash    | `\`, `"`, `$`, `` ` `` |

    `$` and the backtick are escaped beside `"` and `\` because the pane
    is at a **prompt**: text typed there is read by a live shell, and an
    unescaped `$` in a space name would expand instead of naming the
    worktree.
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
    absence is visible rather than silent. With panes on more than one
    machine the names are listed in that same line, comma separated.
    Another machine's terminal is never read either: `hc get` is asked
    only about local, live panes, so nothing on another machine is so
    much as inspected.
3.  **It writes no state.** No config key, no run log line, no file of
    its own, no temporary file, nothing under `.yngaiplaybook/`. It
    reads `hc ls`, `hc get` and the sessions folder, and its only write
    of any kind is `hc send` (R7.1).

    **A run that reads a recording proposes and stops.** Reading a
    recording instead of the machine (`YNGRESUME_RECORDING`, R3.7) is a
    read of a file, and `hc` is not called at all while it is set —
    which has to go on holding once there is a send. A recording is
    another machine at another moment, so its addresses are not this
    machine's: a run that read one prints the proposal, says so in one
    line, asks nothing and sends nothing. That keeps R3.3's check
    runnable by anyone, on any machine, with no pane on theirs at risk.
    The pane `yngresume` runs in is likewise excluded only when it is
    this machine that is being read.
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

    So the copy cannot sit inside the `--skip-viewer` branch, and
    neither can the two things it needs: making `-BinDir` /
    `--bin-dir`, and putting that folder on the user PATH. All of
    those sit outside the branch, which is left holding only `yngv`
    and `yngboard`'s own copy and `skipped` line. One consequence is
    worth stating: `--skip-viewer` now creates `-BinDir` /
    `--bin-dir` and touches the user PATH where before it wrote
    nothing at all. Where the PATH line names the commands it put
    there, it names the ones actually installed — `yngresume` alone
    when the viewer was skipped.
3.  Step 7 checks for `hc` on PATH. Missing, it is a `warning` naming
    herdr-core and saying `yngresume` is installed but will exit 1 until
    `hc` is there — never a stop, since a machine without herdr has
    nothing for `yngresume` to recover and the rest of the install is
    unaffected.

    `yngorch.sh` checks for `jq` the same way, and warns the same way.
    `yngresume.sh` reads `hc`'s JSON and Claude Code's sessions with
    it (R2), so without `jq` it exits 1 exactly as it does without
    `hc`; no other script here asks `jq` of a macOS or Linux user
    whose provider is GitHub, so the warning is the only place they
    would learn of it. `yngorch.ps1` has no such check:
    `yngresume.ps1` parses JSON with PowerShell's own
    `ConvertFrom-Json` and never calls `jq`. This is the only line of
    step 7's `yngresume` block that differs between the two
    installers, and it differs because the two commands it installs
    differ. The `hc` warning is word for word the same in both.

    Both warnings are a line apiece, so a machine missing both is told
    about both, and `yngresume` is installed before either is printed:
    nothing about a missing tool changes what lands in `-BinDir` /
    `--bin-dir`.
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

## R12 Settled before release

These were open measurements, not design questions, and all three were
made on the machine of the Purpose's log and recorded in
`decisions.md` as dated lines (2026-12-28). What that machine held is
recorded in R3.7's fixture. Each answer below is binding on the
implementation; none of them loosened a rule.

1.  **`hc send` into an idle shell: `--if idle` matches.** A shell
    terminal reports `status: null` and `turn: 0` in `hc ls` (R3.4),
    which suggested `hc send --if idle` — whose values are `idle` and
    `working` — might match nothing for a candidate. It matches. **The
    send is therefore gated on `--if idle`** and never fired
    unconditionally, so a pane that is mid-command refuses the text
    rather than receiving it behind whatever is running. The script's
    header states the gate and this reason.
2.  **`--resume` composes with `--name`.** A resumed session keeps its
    own id and takes the display name. Nothing forks, so a session is
    proposed once however many times it has been resumed, and R4 and
    R5 need no rule for choosing between a session and its fork. R8.1
    stands as written: the name is passed, and the prompt box, the tab
    and `/resume` each say which worktree the conversation belongs to.
3.  **A send reaches a pane whose space is not in front.** No
    `herdr-app do space.select` is needed first, unlike `launch.md`,
    which selects a space before working in it. Recovering ten spaces
    therefore does not bring each to the front in turn: the screen
    stays where the person left it, and R5.1's printed proposal
    remains their one view of what is about to happen. R7.3's ordering
    needs no warning about focus.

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
    saying `yngorch` puts it on the PATH. Its prerequisites table's
    `jq` row, which today names GitLab and Bitbucket only, also names
    `yngresume` on macOS and Linux (R10.3).
3.  `INSTALL.md`: `yngresume` in step 7's description, the note that
    `--skip-viewer` does **not** leave it out and why (R10.2), the `hc`
    and `jq` warnings (R10.3) said plainly to be warnings and not
    stops, the line saying a macOS or Linux user needs `jq` for
    `yngresume` whatever their provider, and the PATH line that
    already names where `yngv` and `yngboard` went, extended to name
    `yngresume`. Its *Report* step tells the person `yngresume` went
    there even when they passed `--skip-viewer`, so the agent running
    the install does not report it as skipped.
4.  Section 25 of `guides/epic-workflow.md` is the section 27 points
    at for the install, so it counts three commands in `~/.local/bin`
    rather than two, and says `--skip-viewer` never leaves out
    `yngresume`. Section 27's own install sentence says what step 7
    does and no more: it promised the PATH before step 7 delivered it,
    and the two are checked against each other whenever either moves.
5.  Everywhere a clean shutdown appears — the guide section, the script
    header, `README.md` — it is said **plainly** to restore no agents
    (R1.3). Written any other way it will be read as the fix, and the
    person who reads it that way will stop their holder before a reboot
    and lose their agents anyway.
6.  Nothing in `skills/yngorchestrator/` changes. No step file mentions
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
    one dated line per R12 measurement. All three were made on
    2026-12-28 and are already there; nothing further is owed to it.

------------------------------------------------------------------------

## Upstream, and not a deliverable

The only fix that makes this automatic, in every repo, for everyone, is
Claude Code announcing an OSC 7577 resume command — then Herdr restores
agents with no tooling here at all. The case is complete: the core log,
the `--keep` semantics, and the marker verified absent from the current
build. Worth filing with Anthropic, and nothing in this Epic waits on
it. `yngresume` stays useful whether or not it ships.
