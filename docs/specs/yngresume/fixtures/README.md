# YNG Resume: fixtures

A **recording**, not a test. Nothing in this folder runs, and no build
step reads it. It is the state of one machine at one moment, kept
because that moment cannot be made again: a deliberate
`hc server stop` drains with `lost=0` and leaves no lost terminal
behind (R1.3), so the only way back to this state is another unplanned
reboot.

It is also **anonymised**. Every path, space name and machine name in
it is a pseudonym. Read *What was replaced* below before you read any
path in it as somewhere that exists.

## `lost-panes-2026-12-21.json`

**Captured** 2026-12-21 09:56 +11:00 (2026-12-20T22:56:23Z), with
`hc 0.1.23`, in one run: `hc ls --json`, then `hc get <address> --json`
for every terminal that listing named.

**The state of the machine.** Four days after the holder death of
2026-12-17 recorded under *Purpose* in
[../requirements.md](../requirements.md) — `stopped_by_restart, live
terminals lost=17, unexpected` — and before any of the lost panes had
been closed or reused. It holds:

| What                        | Count |
|-----------------------------|-------|
| terminals listed            | 29    |
| local                       | 26    |
| local, lost their program   | 25    |
| local, still running theirs | 1 (`t77`, the orchestrator run for emsumagangjr/YNGAIPlaybook#198) |
| on another machine          | 3 (`machine-b`, not offered, R9.2) |
| finished and hidden         | 0     |

The 25 is the same 25 R4.5 names: every local pane came back a bare
shell, including the ones that are meant to be shells.

## What was replaced

The capture was taken on a working developer machine, and this
repository is public, so **no real path, user name, machine name or
space name is in the file**. The mapping back to the real values is
**not in this repository**, and nothing in the file recovers it.

| Class of value | Replaced with | Shape kept, and why |
|----------------|---------------|---------------------|
| the Windows user folder and user name | `C:\Users\dev` | still a home folder below `C:\Users`, so a `cwd` that is the home folder still reads as one |
| every project and worktree path | `C:\Work\Repos\project-a` … `project-h`, and `C:\Work\Repo\project-j` on the second machine | one pseudonym per real path, used the same way throughout, and folder-below-folder preserved — `project-f\fix-02` really is below `project-f` — so R4.3's normalisation still has something to exercise. The two roots differ by one letter, as the real ones did |
| space names, in `where` and in `labels` | `project-<x>`, `epic-01`, `fix-02`, `epic-03`, `space-01`, `space-02` | the ` / <n>` tab-index suffix is kept, because R3.6 parses the part before ` / `; so is the `<a> · <b>` composite this playbook builds for a worktree space |
| the second machine's name | `machine-b` | the `<machine>/<id>` address shape is kept, because R9.2 tests on it |

Kept exactly as recorded, because R3 is tested on them and the fixture
is worthless without them:

- `address` values (`t5t`, `t60`, …): they name nothing outside a
  machine state that no longer exists.
- The argv **element count and structure**: shell leader, `-NoExit`,
  `-Command`, payload.
- The `-Command` **payload itself**, which is the whole point of the
  recording (see *What the recording shows about R3.3*). It is
  herdr-core's own PowerShell, not anybody's data, and it was checked
  for embedded personal values before being kept — it has none.
- The shell **basename** in `agent` (`pwsh.exe`, `powershell.exe`), so
  `claude-code` still stands apart from a shell even though the
  directory in front of it is a pseudonym.
- `state`, `status`, `turn`, the lost-or-live verdict with its reason,
  and every count.
- The opaque `herdr.space` and `herdr.tab` ids, which are random and
  name nothing.

The file carries the same account in its own `anonymised` block, so a
copy of it separated from this README still says what it is.

## What it supports

| Requirement | What the file settles |
|-------------|------------------------|
| R3.3        | whether the argv rule separates a lost pane from a live one on a real machine |
| R3.4        | the measured table, re-derivable from this file alone |
| R3.5        | that `agent: claude-code` appears only on panes that are running one |
| R9.2        | the remote terminals, present and countable, so the "not offered" line can be written against real data |
| R12.1       | that a shell pane reports `status: null` and `turn: 0`, which is what made it worth measuring whether `hc send --if idle` matches one |

On R12.1, what this file shows is the **question**, not the answer. A
shell pane reporting `status: null` and `turn: 0` is why `--if idle`
looked as though it might match nothing. It was measured on the machine
on 2026-12-28 and it **does** match, so the send is gated on it
(`../decisions.md`, and R12.1). Nothing in this recording settles that
either way: `hc ls`'s summary of a shell is not the whole of what the
server knows.

Each terminal carries a `verdict` block giving `lost_or_live` and the
reason, so R3.4's table re-derives from the file with no second look
at the machine.

**`verdict.offered` is not a candidacy signal.** It records whether the
terminal is one `yngresume` would consider at all — it is `true` for
every local terminal and `false` for the three on `machine-b`, so it
mirrors `scope` and R9.2's exclusion and nothing else. It is `true` on
`t77`, which is **live** and must never be offered a resume. The field
that says whether R3.3 selects a terminal is
`verdict.bare_shell_by_r3_3`, and the plain verdict is
`verdict.lost_or_live`. Nothing in `yngresume` reads any of them: they
are here so R3.4's table re-derives from the file.

## What it holds, and what it does not

Kept, and nothing else:

| From            | Fields |
|-----------------|--------|
| `hc ls --json`  | `address`, `agent`, `cwd`, `state`, `turn`, `where` |
| `hc get --json` | `address`, `argv`, `cwd`, `labels`, `state`, `status` |

Dropped: `title`, because a pane's title carries the subject line of
the session inside it; `foreground`, `pid`, `parent` and every
timestamp, because no requirement reads them. The file holds **no
session content**, and **nothing under `~/.claude/projects/` was
opened** to make it — R4's half of the feature is not recorded here at
all.

Nothing was sent. No `hc send`, no `hc run`, no `hc server` anything:
the capture lists and reads, and the only file it wrote is the one
beside this README.

## What the recording shows about R3.3

**R3.3's rule as written matches nothing here.** It calls an argv a
bare shell when it holds *exactly one element* whose file name is a
shell. In this capture every local pane has a four-element argv, and
the count of panes matching the rule is **zero** — the 25 lost ones
included.

What separates them is not the length but the payload after
`-Command`:

| Panes    | Payload after `-Command` | Verdict |
|----------|--------------------------|---------|
| 25 local | `$global:__hc_prompt = $function:prompt; ...` — the prompt shim herdr-core installs when it replaces a pane's program | lost |
| `t77`    | `& 'claude' '--name' '...' '/yngorchestrator 198'` — the command the pane was created with | live |

The split is clean. R3.4's `argv` column used to abbreviate the lost
panes to `pwsh.exe`, which this file shows is the leader of a longer
argv rather than the whole of it; it now carries the payload, because
the payload is the whole of the difference. On the second machine the
same live case appears in a third shape —
`powershell.exe -NoLogo -NoExit -Command & 'claude'` — so the payload
test, not the element count, is what holds across panes.

**Settled on 2026-12-21**, by the person, against this file: R3.3 tests
the payload, and matches herdr-core's shim **by prefix**
(`$global:__hc_prompt`) rather than in full, because the shim is
herdr's to change between versions and a literal match would quietly
stop recognising lost panes after an upgrade. R3.8 in
[../requirements.md](../requirements.md) records the refutation, and
[../decisions.md](../decisions.md) carries the dated line.

## Checking R3.3's rule against this file

`yngresume` reads this recording instead of the machine when
`YNGRESUME_RECORDING` names it, so the rule can be re-checked by
anyone, on any machine, long after this state is gone. **A run that
reads a recording proposes and stops**: it calls `hc` not at all, asks
nothing and sends nothing (R9.3), so this check is safe to run on a
machine with live agents on it.

Point it at a sessions folder holding nothing for these pseudonymous
paths — an empty folder will do — and both scripts print exactly this:

``` bash
CLAUDE_CONFIG_DIR=/tmp/no-sessions \
  YNGRESUME_RECORDING=lost-panes-2026-12-21.json yngresume
```

``` text
nothing to bring back: 25 terminals lost their program, and no folder of theirs has a session to resume
3 terminals on machine-b not offered: yngresume is local only
```

The `25` is what R3.3's rule selected: the 25 panes this file marks
lost, without `t77`, which is live, and without the three on
`machine-b`, which are another machine's. Any other number is the rule
having drifted from the recording. Nothing is sent, `hc` is not called
at all, and the pane `yngresume` is itself running in is not excluded
from a recording — a recording is another machine at another moment.

**This recording cannot settle the rule on its own**, because every
pane in it is Windows, and R3.9's `/` case is a macOS and Linux one: an
absolute program path begins with `/` there, and the first version of
the rule read it as an option and selected a **live** pane as lost.
This file keeps the rewritten rule honest in the direction of *not
losing lost panes* — 25, still — and a recording of a macOS or Linux
machine, captured and anonymised the same way, is what would keep it
honest in the other. Until there is one, R3.9's synthetic argvs stand
in for it, and they are written out in R3.9 rather than kept here,
because they are invented and this folder holds recordings.
emsumagangjr/YNGAIPlaybook#213 carries the gap; it waits on a machine
losing a holder, not on anyone's time.

## Re-deriving R3.4's table

Four rows, one per shape, from the file and nothing else. `92` is the
backslash, so the leader of a Windows path reads as its file name:

``` bash
jq -r '.terminals
  | group_by([.verdict.lost_or_live, .scope,
              (.get.argv | join(" ") | if test("__hc_prompt") then "shim" else . end)])
  | map({ terminals: (map(.address) | join(", ")),
          agent: (.[0].ls.agent | split((92 | [.] | implode)) | last),
          status: (.[0].get.status | if . == null then "null" else .state end),
          verdict: .[0].verdict.lost_or_live,
          n: length })
  | .[] | [.verdict, (.n | tostring), .agent, .status, .terminals] | @tsv' \
  lost-panes-2026-12-21.json
```

## Adding another recording

Name it `lost-panes-<date>.json`, capture it the same way, **anonymise
it the same way**, and add a section here saying when it was taken and
what the machine had just been through. A recording whose
circumstances are not written down is not evidence of anything, and a
recording that was not anonymised does not belong in this repository
at all.
