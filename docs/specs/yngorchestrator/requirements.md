# YNG Orchestrator: Requirements

Epic: #1 · Branch: `epic/1-orchestrator`

## Purpose

The Epic Workflow guide names a **dispatcher**: the one writer of issue
state, which checks Gate 1, hands slices to agents and moves labels as
the work progresses. This feature delivers that role as an
agent-runnable **orchestrator** skill, plus the **slice worker** agent
it dispatches to.

The orchestrator runs in the main session of its own agent instance,
in the issue's own worktree (R46). Workers run as
subagents, one per slice, each in its own slice worktree. A worker's
final message is its report and returns to the orchestrator
automatically.

``` text
            Orchestrator (main session, the dispatcher)
                 │ plans · checks Gate 1 · dispatches · tracks
     ┌───────────┼───────────┐
     ▼           ▼           ▼
  Worker A    Worker B    Worker C     one per slice, own worktree
     │           │           │
     └─ report ──┴─ report ──┘         final message = completion report
```

Neither the orchestrator nor any worker passes a people-only gate: a
person promotes every issue (Gate 1), by its label or in advance by
approving the plan (R34), and a person decides every merge
(Gate 2), per pull request or in advance per merge path (R7).

## Deliverables

``` text
skills/yngorchestrator/SKILL.md     the orchestrator: role, two repositories, run log, the step sequence
skills/yngorchestrator/locate.md    step: locate the root and the issue; continue; run here or launch (R14, R15, R25, R29, R46, R50)
skills/yngorchestrator/launch.md    step: open the run's own instance, the Herdr app, herdr or a terminal window, named after its project and worktree (R46-R49, R53, R55)
skills/yngorchestrator/worktree.md  step: find or create the branch and worktree (R16, R17)
skills/yngorchestrator/scoped.md    step: run one slice or standalone issue (R19, R20)
skills/yngorchestrator/plan.md      step: planning (R3)
skills/yngorchestrator/dispatch.md  step: dispatch (R4)
skills/yngorchestrator/track.md     step: tracking; deferred worktree removals (R5, R61)
skills/yngorchestrator/merge.md     step: merge by rule (R7)
skills/yngorchestrator/report.md    the completion report format (R1)
agents/slice-worker.md              the worker (R2)
templates/yngorchestratorconfig.yml the project config template (R7)
templates/yngaiplaybookreadme.md    the root folder's README template (R26)
templates/herdr/yng-spaces/         the Herdr app's Spaces sidebar, grouped by project (R63)
templates/herdr/yng-sheet-side/     the same, for the sheet layout of Herdr app 0.1.20 (R63)
```

Each step lives in its own file, reached from `SKILL.md` only when that
step runs, so the entry file stays short and each step can change
without touching the others.

The orchestrator is user-invoked (`/yngorchestrator`): running an Epic is a
person's decision, so it carries no always-loaded description.

Installed per project without being committed to it (R8).

------------------------------------------------------------------------

## R1 Completion report

Slice: #2

1.  Every worker ends with one report in a single shared format:

    ``` text
    STATUS:        done | blocked | failed | needs-human
    SUMMARY:       what was delivered, in one or two sentences
    BRANCH:        slice branch name
    PR:            pull request URL, or "none"
    COMMITS:       short SHAs and subjects
    TESTS:         what ran and the result
    REVIEW RECORD: open decisions only, or "none"
    ISSUES:        new issues opened, or blockers and their cause
    ```

2.  The format is defined once, in `skills/yngorchestrator/report.md`. The
    worker and the orchestrator both reference it; neither restates it.
3.  Every field appears, in order, even when its value is "none".
4.  `needs-human` states its reason, so the orchestrator can hand the
    slice back without re-reading the work.

## R2 Slice worker

Slice: #3

1.  Works only in the worktree path and on the branch it is given.
    Checks `git status` and the current branch first and refuses on a
    mismatch: it reports `blocked`, names the mismatch, and leaves the
    worktree untouched.
2.  Runs the guide's chain inside `in-progress`: optional lead-in (a
    bug defaults to *diagnose*, a refactor to *design the seam*), then
    implement test-first, then code review last. Review uses the
    project's code-review skill when it has one, and otherwise checks
    the diff against the project's written standards and the acceptance
    criteria. Fixes what review finds that it can fix; puts only open
    decisions in the review record.
3.  Updates the spec on the Epic branch in the same change as the code
    it describes.
4.  Pushes the slice branch and opens a pull request into the Epic
    branch. Never merges. Never changes labels. Reads the issue, and
    names it in commits and the pull request, by the full reference
    the dispatch prompt carries (R29.5); a fix pull request into
    `main` opens with `Closes <owner>/<repo>#<n>`, a slice's with
    `Implements <owner>/<repo>#<n>` (R30).
5.  Stops with `needs-human` on anything in *Never promoted to
    `ready-for-agent`* that surfaces during the work. Unsure means
    human.
6.  Follows the guide's *Agent Safety Rules* (section 20).
7.  Ends with the R1 report.

## R3 Planning

Slice: #4

1.  Reads the Epic and its spec and proposes slices, each titled for
    its outcome, with acceptance criteria and a link to the spec
    section it implements.
2.  Marks for `workflow:ready-for-human` any slice touching production
    schema, authentication or authorisation, a human-only step, or
    anything it is unsure about.
3.  Records dependencies between slices, so that independent slices
    can run in parallel, and notes the files each slice edits: slices
    that run in parallel own separate files, or the overlap is named.
    Proposes a lead-in only when it differs from the default.
4.  Shows the plan to the person as one table. Only after approval does
    it create the slice issues, as sub-issues of the Epic, at
    `workflow:needs-triage`, and logs each to the run log. It never sets
    `workflow:ready-for-agent`; it tells the person which slices are
    ready to promote, and to which label.

## R4 Dispatch

Slice: #5

1.  Dispatches only issues labelled `workflow:ready-for-agent`, and
    only after reading the issue timeline and confirming a human
    account applied that label (the guide's provenance check). Refuses
    and reports otherwise. A human account is a timeline `labeled`
    event whose actor has type `User`, no `[bot]` login, and no
    `performed_via_github_app`. A label applied through the person's
    own token passes this check, so the orchestrator never applies
    `workflow:ready-for-agent` itself.
2.  Creates the slice worktree from the Epic branch, following the
    guide's naming, and records the Epic on the branch:

    ``` bash
    git --git-dir=.bare worktree add -b slice/<n>-<name> slice-<epic>-<name> <epic branch>
    git --git-dir=.bare config branch.slice/<n>-<name>.epicid <epic n>
    ```

3.  Links `.shared/` files into the worktree with `yngshared` when the
    project has a `.shared/` folder.
4.  Launches one slice worker per slice. Independent slices launch in
    parallel; a dependent slice waits for its inputs to merge into the
    Epic branch. Each prompt is self-contained: the issue's full
    reference (R29.5) and acceptance criteria, worktree path, branch,
    spec section.
5.  Sets `workflow:in-progress` when it hands the slice out.

## R5 Tracking

Slice: #6

1.  Acts on every report:

    | Report STATUS | Orchestrator action                                         |
    |---------------|-------------------------------------------------------------|
    | `done`        | Confirms the PR is open into the Epic branch; sets `workflow:in-review`; comments the open decisions |
    | `blocked` / `failed` | Re-dispatches once with the added context; on a second failure sets `workflow:ready-for-human` and comments the report |
    | `needs-human` | Sets `workflow:ready-for-human`; comments the reason        |

2.  After a person merges a slice PR into the Epic branch: pulls the
    Epic worktree, closes the slice issue with a note naming the Epic
    branch, then removes the slice worktree and its local branch, or
    defers the removal while the run's session sits in that worktree
    (R61).
3.  Keeps one run log per Epic at
    `<root>/.yngaiplaybook/yngorchestratorruns/<epic>.md` (R8), so an interrupted run can resume where it stopped and the log
    outlives the Epic worktree. `SKILL.md` defines the log's location and line format;
    `track.md` says what each report adds to it.
4.  Is the only writer of issue state during the work. Merges only on
    an `auto` path (R7).

## R6 Documentation

Slice: #7

1.  README lists the skills and agents and how to install them.
2.  `guides/epic-workflow.md` gains section 25 on running the dispatcher
    as an orchestrator, linked from *Who moves the labels*.
3.  CHANGELOG entry; `VERSION` and the guide header move to 1.1.0.

## R7 Merge rules

Slice: #14

1.  A project sets who merges each kind of pull request in
    `<root>/.yngaiplaybook/yngorchestratorconfig.yml` (R8):

    ``` yaml
    merge:
      slice-to-epic: required   # required | auto
      epic-to-main: required
      fix-to-main: required
    ```

    `required`: a person merges. `auto`: the orchestrator merges.
2.  `templates/yngorchestratorconfig.yml` ships with every path
    `required`. A missing file, missing key, or any value other than
    `auto` means `required`.
3.  The config belongs to no branch, so no branch or pull request can
    grant itself `auto`. The orchestrator reads it fresh at every merge.
4.  On `auto`, it merges only when the report is `done` (for
    `epic-to-main`, every slice is closed), the pull request is open
    and mergeable from the expected branch into the expected base,
    every check passed, and the review record is "none". Otherwise the
    pull request stays with the person, with the held condition
    commented on it.
5.  It merges with a merge commit and deletes the head branch, then
    runs the post-merge path of R5.2.
6.  Workers never merge. `fix-to-main` governs the pull request of a
    standalone run (R20).

## R8 Standalone install

Slice: #16

1.  Nothing of the orchestrator is committed to the project that uses
    it. Everything lives in the project root `<root>`, the folder
    holding `.bare/`, outside every worktree:

    ``` text
    <root>/.shared/.claude/skills/yngorchestrator/  the skill
    <root>/.shared/.claude/agents/slice-worker.md   the worker
    <root>/.yngaiplaybook/README.md                 the folder explained (R26)
    <root>/.yngaiplaybook/yngorchestratorconfig.yml merge rules (R7)
    <root>/.yngaiplaybook/yngorchestratorruns/<epic>.md  run log per Epic (R5)
    ```

2.  `yngshared` links the skill and worker into each worktree, one
    symlink per file; `<root>/.bare/info/exclude` hides them from Git
    in every worktree, with no `.gitignore` change.
3.  The orchestrator finds `<root>` from inside any worktree with
    `git rev-parse --git-common-dir`.
4.  Upgrading is re-copying into `<root>/.shared/`: every linked
    worktree sees the new files at once.
5.  One command installs or upgrades it: `scripts/yngorch.ps1` (Windows)
    or `scripts/yngorch.sh` (macOS/Linux), run from anywhere inside the
    project. It performs 1-4, links every worktree through `yngshared`,
    and creates or updates the workflow labels when `gh` is available.
    Re-running is safe; it never overwrites the config, and only adds
    the settings it lacks (R39). (Slice #18.)
6.  `INSTALL.md` gives the whole path two ways: by hand, or by a person
    pointing their agent at this repository. The agent's procedure
    checks the machine and the layout, proposes any layout change and
    waits for approval, installs, and reports; it never commits to the
    project or moves an existing folder.

------------------------------------------------------------------------

## R9 Skill name

Slice: #22

1.  The skill is invoked as `/yngorchestrator`. It lives in
    `skills/yngorchestrator/`, and its frontmatter `name` is
    `yngorchestrator`.
2.  Every path that names the skill folder (the worker, the dispatch
    prompt's `REPORT` field) points at `skills/yngorchestrator/`.

## R10 Skill identity

Slice: #23

1.  `SKILL.md` frontmatter identifies the skill: `name`,
    `description`, `license` (CC-BY-4.0, as the playbook's guides and
    templates), and a `metadata` block with its display name
    (YNG Orchestrator), version, author, company and homepage.
2.  Under its title, the body opens with one line naming it: YNG
    Orchestrator, part of YNGAIPlaybook, by YNGSoftware.
3.  The frontmatter `version` moves with `VERSION`.

## R11 Run-state folder

Slice: #24

1.  The person's config and the run logs live in `<root>/.yngaiplaybook/`
    (`yngorchestratorconfig.yml`, `yngorchestratorruns/<epic>.md`; R23).
2.  The installer writes there. An older `<root>/.orchestrator/` or
    `<root>/.yngorchestrator/` moves there as R24 says.
3.  On upgrade, the installer removes what the old name left behind:
    `<root>/.shared/.claude/skills/orchestrate/`, the links to it in
    every worktree, and its `.bare/info/exclude` line.

## R12 Documentation naming

Slice: #25

1.  README, INSTALL, guide section 25, the config template and the
    specs name the product **YNG Orchestrator**, the command
    `/yngorchestrator`, the folders `skills/yngorchestrator/` and
    `<root>/.yngaiplaybook/` (R23). "The orchestrator" stays as the role's
    name in running text.
2.  The spec folder is `docs/specs/yngorchestrator/`.
3.  CHANGELOG entry; `VERSION` and the guide header move to 1.2.0.

------------------------------------------------------------------------

## R13 The yngv viewer

Slices: #32 (Windows), #33 (macOS/Linux), #34 (docs)

1.  The installer also installs `yngv`, the playbook's file viewer, for
    the person running it, in the user folder `~/.local/bin`, which its
    own help names as the install location:
    -   `yngorch.ps1`: `$HOME\.local\bin\yngv.ps1` and a `yngv.cmd` shim
        beside it, so a bare `yngv` resolves from cmd, PowerShell and
        bash;
    -   `yngorch.sh`: `~/.local/bin/yngv` (from `yngv.sh`), executable.
2.  Re-running overwrites only those files: it is the upgrade path.
3.  `yngorch.ps1` adds the folder to the user's PATH when it is
    missing, and says to open a new terminal. `yngorch.sh` edits no
    shell startup file: when the folder is not on PATH it prints the
    `export PATH=...` line to add.
4.  `-SkipViewer` / `--skip-viewer` skips this step.
5.  Nothing inside the project changes for `yngv`; it is per user, not
    per project.

------------------------------------------------------------------------

## R14 Invocation from anywhere

Slices: #41 (items 1-3)

1.  `/yngorchestrator <issue>` runs from a session started in the
    project root, in any worktree, or in any folder below a worktree.
2.  `<issue>` is a number (`39`), `#39`, or the issue's URL.
3.  The orchestrator finds `<root>` from any of those places: from
    `git rev-parse --git-common-dir` inside a worktree, and from the
    folder holding `.bare/` when the session started at the root,
    which is outside Git.
4.  `yngshared` (`.ps1` and `.sh`) `-link` / `--link` also links every
    file of `<root>/.shared/.claude/` into `<root>/.claude/`, one
    relative symlink per file, by the same rules as a worktree, so a
    session started at the root lists the skill and the worker:
    -   only `.claude/` goes to the root; `.env` and other items do not;
    -   re-running keeps existing links, and a real file is kept unless
        `-Force` / `--force` backs it up and links over it;
    -   `-Name` / `--name` and `-WhatIf` / `--what-if` apply as they do
        to worktrees; `-copy` and `-unlink` leave the root alone;
    -   `<root>/.claude/` is outside every worktree, so no exclude line
        is written for it.

    `yngorch` (`.ps1` and `.sh`) runs `yngshared -link -All`, so it
    links the root along with every worktree.
5.  Claude Code's docs do not say how it finds skills in a folder
    outside Git. 4 is accepted only once a person has started a
    session at the root and seen `/yngorchestrator` listed. If it is
    not listed, the root gets a `yngorch <issue>` launcher instead,
    which starts Claude Code in the target worktree with the command.

## R15 Issue check and kind

Slice: #41

1.  The issue must exist in the issues repo (R28, R29), which is
    `origin`'s repository unless the config names another. A URL to
    another repository, or a number with no issue, stops the run with
    the reason; so does a pull request's number or URL.
2.  The orchestrator classifies the issue:
    -   **Epic**: it carries the `epic` label, or has sub-issues;
    -   **slice**: it has a parent issue;
    -   **standalone**: neither.

    When the signals conflict (an `epic` label or sub-issues, together
    with a parent), it stops and asks the person which it is.
3.  A closed issue is not refused. The orchestrator shows its state
    (closed, its pull request and branch if any) and asks whether to
    reopen it and continue; it reopens only on the person's yes. A
    closed Epic with open slices is shown as inconsistent, with those
    slices listed.
4.  The run stays within the issue's boundary: an Epic run drives the
    Epic (R3-R7), a slice run that slice (R19), a standalone run that
    issue (R20).

## R16 Branch lookup

Slice: #43

1.  A `Branch:` line in the issue body names the branch, and wins.
2.  Otherwise the branch is the one matching `*/<n>-*`, looked up in
    local branches first, then on `origin` (fetched first), which is
    consulted only when no local branch matches.
3.  The prefix must fit the kind: `epic/` for an Epic, `slice/` for a
    slice, `fix/` for a standalone issue. A mismatch stops the run.
4.  More than one match stops the run with the matches listed.
5.  A slice's Epic is its parent issue; the Epic branch is found the
    same way.

## R17 Branch and worktree setup

Slice: #43

The procedure is `skills/yngorchestrator/worktree.md`, reached from
`locate.md` for an Epic run. Slice (R19) and standalone (R20) runs
reach it from `scoped.md`, only after their Gate 1 check.

1.  Per the branch's state:
    -   **local, with a worktree**: fetch, and fast-forward it when it
        is behind `origin`. A branch that has diverged is reported and
        left as it is, as is one ahead of `origin` or one a
        fast-forward cannot reach for uncommitted changes;
    -   **local, no worktree**: create the worktree;
    -   **only on `origin`**: fetch it, create a local tracking branch
        and its worktree;
    -   **nowhere**: for a slice, create it from the Epic branch; for a
        standalone issue, from `origin/main`. For an Epic, propose
        `epic/<n>-<name>` (or the `Branch:` line's name) from
        `origin/main` and create it only once the person confirms the
        name. A slice whose Epic has no branch stops the run.

    A new branch is created with `--no-track`, so it does not track
    its start point; its first push sets its upstream.
2.  Worktree directories follow the guide's naming, which names each
    folder's issue and a slice's Epic (R43): `epic<n>-<name>`,
    `epic<e>-slice<n>-<name>`, `fix<n>-<name>`. `<name>` is a short
    kebab-case form of the issue's title, or, for a branch that
    already exists, the branch's name after `<prefix><n>-`. A folder
    already at that path stops the run.
3.  Every branch created records its Epic in
    `branch.<branch>.epicid`; an Epic branch records its own number.
    A standalone `fix/` branch has no Epic and records nothing.
4.  A new worktree gets the skill and worker linked in through
    `<root>/yngshared` (`-link <worktree>` / `--link <worktree>`).
    When `<root>/.shared/` or `yngshared` is missing, the project was
    never installed: the run stops, before creating anything, and names
    `yngorch` to run once.
5.  An Epic run stops when `docs/specs/<feature>/requirements.md` is
    missing on the Epic branch: planning (R3) has nothing to cut. The
    orchestrator does not write the spec. `<feature>` comes from the
    Epic body's `Spec:` line, or else from the one spec on the Epic
    branch whose header reads `Epic: #<n>`; neither stops the run too.

## R18 Working from any session

Slice: #41

1.  Every command on the target runs by absolute path (where the run
    itself runs is R46's: in the issue's own worktree): `git -C <worktree>` or
    `git --git-dir=<root>/.bare`, the spec read from
    `<worktree>/docs/specs/...`, `WORKTREE:` given to workers as an
    absolute path. Every `gh` command names the repository with
    `-R`: the issues repo or the code repo (R29).
2.  No command depends on the session's own folder, so a run started
    at the root, in `main/`, or in the target worktree reaches the
    same result. The session's folder decides only whether the run
    goes on there or in its own instance (R46.2), and what
    `continue` resumes (R50).

## R19 Slice run

Slice: #45

The procedure is `skills/yngorchestrator/scoped.md`, reached from
`locate.md` for a slice or a standalone issue. It runs that one issue
to its hand-back; the Epic run's planning and dispatch rounds do not
run.

1.  A run on a slice handles that slice only: Gate 1 provenance (R4),
    its `Depends on:` issues closed, one `slice-worker` dispatched,
    its report tracked (R5), and its pull request merged by the
    `slice-to-epic` rule (R7). Both checks run before `worktree.md`
    (R17), so no branch is created for a slice that fails them.
2.  A failed Gate 1 check or an open dependency stops the run with the
    reason, naming who applied the label or each open dependency. The
    orchestrator never applies `workflow:ready-for-agent`; a slice left
    at `workflow:in-progress` by an ended run fails Gate 1 until a
    person promotes it again.
3.  After the merge it closes the slice and removes its worktree and
    local branch (R5.2; R61 defers the removal), for that slice only.
    It then names the slices the merge unblocked (the Epic's open
    slices whose
    `Depends on:` names it and whose dependencies are now all closed),
    and does not dispatch them: that is an Epic run.
4.  A run on an issue at `workflow:in-review` resumes from its pull
    request: an open one goes to the merge rule, a merged one to the
    post-merge step. A `required` path or a held merge ends the run at
    `workflow:in-review`; once a person has merged, a new run on the
    issue closes it.

## R20 Standalone run

Slice: #45

1.  A run on a standalone issue checks Gate 1 (R4), uses
    `fix/<n>-<name>` from `origin/main` and its worktree, and
    dispatches one `slice-worker` with `PR BASE: main` and
    `SPEC: none`: the issue's acceptance criteria are the whole
    contract, and the worker edits no spec.
2.  Its pull request merges by the `fix-to-main` rule in
    `<root>/.yngaiplaybook/yngorchestratorconfig.yml`: `auto` through `merge.md`,
    otherwise a person merges. A missing key means `required`, as for
    every path (R7).
3.  After the merge it closes the issue, if no closing keyword already
    did, naming `main`, and removes the `fix/` worktree and local
    branch, or defers the removal as R61 says. R19.4's resume applies
    the same way.

## R21 Run log and lock

Slice: #44

1.  An Epic run and a slice run append to the Epic's log,
    `yngorchestratorruns/<epic>.md`, so a later Epic run resumes from
    what a slice run did. A standalone run logs to
    `yngorchestratorruns/<n>.md`.
2.  A run holds `yngorchestratorruns/<n>.lock` for the log it writes, holding the
    time it started and the session's folder, and deletes it when it
    ends: at hand-back, and on every stop after taking it. A slice run
    takes its Epic's lock. The lock is taken once the issue's kind is
    known, before the run can write issue state (reopening a closed
    issue included), and created only when absent, so two runs
    starting together cannot both hold it.
3.  A run that finds the lock present stops and shows its contents:
    one writer of issue state at a time. A lock left by a crashed run
    is deleted by the person; the orchestrator never deletes a lock it
    did not create.

## R22 Documentation and version

Epic: #39 · Slice: #46

1.  Every script change lands in both `.ps1` and `.sh`.
2.  README, INSTALL and guide section 25 say the command runs from
    anywhere in the project and takes an Epic, a slice or a
    standalone issue.
3.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.4.0.

------------------------------------------------------------------------

## R23 The playbook's root folder

Epic: #54 · Slice: #55

1.  Every YNGAIPlaybook file kept in the project root lives under
    `<root>/.yngaiplaybook/`, beside `.bare/` and outside every
    worktree. Nothing in it is committed. `.shared/` stays where it is.
2.  Each item in it is named `<tool><purpose>`, with no separator, so
    tools sharing the folder cannot collide:

    ``` text
    <root>/.yngaiplaybook/
    ├── README.md                       the folder explained (R26)
    ├── yngorchestratorconfig.yml       merge rules (R7)
    └── yngorchestratorruns/
        ├── <epic>.md                   run log (R5, R21)
        └── <n>.lock                    run lock (R21)
    ```

3.  A future feature that keeps files in the root puts them here,
    named by 2, and gets a section in the README (R26).

## R24 Migration

Epic: #54 · Slice: #55

1.  `yngorch` (`.ps1` and `.sh`) moves an older folder into the new
    layout, keeping every file's contents:

    | Found                                  | Moves to                                      |
    |----------------------------------------|-----------------------------------------------|
    | `.yngorchestrator/config.yml` (1.2.0-1.4.0) | `.yngaiplaybook/yngorchestratorconfig.yml` |
    | `.yngorchestrator/runs/`               | `.yngaiplaybook/yngorchestratorruns/`         |
    | `.orchestrator/config.yml` (1.1.0)     | `.yngaiplaybook/yngorchestratorconfig.yml`    |
    | `.orchestrator/runs/`                  | `.yngaiplaybook/yngorchestratorruns/`         |

    Any other file in the old folder moves to `.yngaiplaybook/` as it
    is. The emptied old folder is removed.
2.  When `.yngaiplaybook/` already exists, or both old folders exist,
    it moves nothing, leaves every folder as it is, and warns, naming
    them: the person moves what they need by hand. It then creates and
    writes nothing in `.yngaiplaybook/` either (no config, runs folder
    or README) and carries on with the rest of the install.
3.  It says what it moved, one line per item.
4.  Re-running after a migration is safe: it finds only
    `.yngaiplaybook/` and keeps the config (R8.5).

## R25 Unmigrated root

Epic: #54 · Slice: #56

1.  `/yngorchestrator` reads and writes only the R23 paths: the config
    in `merge.md`, the run log and lock in `SKILL.md`, and every other
    step or prompt that names them.
2.  A run that finds `<root>/.yngorchestrator/` or
    `<root>/.orchestrator/` and no `<root>/.yngaiplaybook/` stops
    before taking the lock or touching anything, and names `yngorch`
    to re-run: it migrates (R24). The skill never migrates, and never
    reads the old paths. The check is the end of `locate.md` step 1,
    once `<root>` is found: it tests only that the folders exist. A
    root with none of the three folders is a fresh install and runs.

## R26 The folder's README

Epic: #54 · Slice: #55

1.  `yngorch` writes `<root>/.yngaiplaybook/README.md` from
    `templates/yngaiplaybookreadme.md` on every install, overwriting
    it, with `{{VERSION}}` replaced by the playbook's `VERSION`, except
    when R24.2 holds. It is the playbook's file, not the person's.
2.  Its first lines say it is generated by `yngorch` and that edits
    are replaced on the next install.
3.  It says, briefly:
    -   what the folder is: the playbook's files for this project,
        beside `.bare/`, never committed;
    -   the layout tree (R23.2), one line per item;
    -   the `<tool><purpose>` naming rule for future files;
    -   one section per feature with files here (today
        `yngorchestrator`): each file's purpose, its owner (the person
        or the playbook), whether `yngorch` overwrites it, and how to
        change it (every config key, as R37.4 sets out);
    -   links to the playbook's INSTALL and guide section 25;
    -   the installed playbook version.

    It does not repeat how the orchestrator works: it links.
4.  The README and its install step land in the same slice as the
    layout and migration (R23, R24).

## R27 Documentation and version

Epic: #54 · Slice: #57

1.  Every script change lands in both `.ps1` and `.sh`.
2.  `templates/orchestrator-config.yml` is renamed
    `templates/yngorchestratorconfig.yml`; its header names the new
    path.
3.  README, INSTALL, guide section 25 and its root-layout tree name
    the R23 paths, and link to the folder's README (R26) through its
    template, `templates/yngaiplaybookreadme.md`. Guide section 6
    (*Gate 2 by policy*) names the config's R23 path too. INSTALL
    tells the project's `.yngaiplaybook/` apart from the per-machine
    playbook copy in `~/.yngaiplaybook`.
4.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.5.0. Earlier CHANGELOG entries are history
    and keep their paths.

## R28 The issues repo setting

Epic: #66 · Slices: #69 (items 1-3), #67 (item 4)

1.  A project may keep its issues in a separate GitHub repository, its
    **issues repo**, while code, branches and pull requests stay in
    `origin`'s repository, its **code repo**.
2.  The config (R23) names it with a top-level key:

    ``` yaml
    issues: <owner>/<repo>    # absent or empty: origin's repo
    merge:
      ...
    ```

    Absent, empty, or naming the code repo itself, the issues repo is
    the code repo: every project without the key behaves as before.
3.  The orchestrator reads the key fresh at the start of every run,
    as `merge:` is read at every merge (R7). A value that is not
    `<owner>/<repo>` (two non-empty parts of letters, digits, `-`,
    `_` and `.`, joined by one `/`) stops the run before the lock,
    naming the value.
4.  The config template documents the key, commented out, and the
    folder's README (R26) gives it a line: its purpose, its owner (the
    person), and that `yngorch` writes it only when absent.

## R29 Two repositories in a run

Epic: #66 · Slice: #69

The procedure is *Two repositories* in `skills/yngorchestrator/SKILL.md`
and step 3 of `locate.md`.

1.  Every issue command targets the issues repo: reading an issue, its
    parent and sub-issues, labels, comments, closing and reopening,
    creating slice issues and attaching them (R3), and the Gate 1
    timeline (R4).
2.  Every code command targets the code repo: fetching, branches and
    worktrees, pull requests, their checks, and merges (R7).
3.  Each `gh` call names its repository with `-R`: `<issues repo>` or
    `<code repo>`, never left to `gh`'s default. Locate (R15) resolves
    both before the lock and holds them for the run.
4.  A URL argument must name the issues repo (compared without case).
    A URL naming any other repository, the code repo included when it
    differs, stops the run, naming both.
5.  The dispatch prompt's `ISSUE` field carries the full reference,
    `<owner>/<repo>#<n> <title>`, and the worker reads the issue with
    `-R` from it (R2). Commits and pull requests refer to the issue
    by the full reference, so a link never lands on the code repo's
    own `#<n>`.

## R30 Linking across repositories

Epic: #66 · Slice: #69

1.  A fix pull request (R20) and the Epic's pull request into `main`
    name their issue as `Closes <owner>/<repo>#<n>`, the full
    reference, so merging into the default branch closes it in the
    issues repo.
2.  Slice issues stay closed explicitly after their merge (R5), as
    today: closing keywords fire only on the default branch.
3.  Branch names keep the issue's number (`slice/<n>-<name>`,
    `fix/<n>-<name>`, `epic/<n>-<name>`); the number is the issues
    repo's. Branch lookup (R16) is unchanged.

## R31 Install with an issues repo

Epic: #66 · Slice: #67

1.  `yngorch` takes `-IssuesRepo <owner>/<repo>` (`.ps1`) and
    `--issues-repo <owner>/<repo>` (`.sh`).
2.  With it, `yngorch` writes the `issues:` key into the config only
    when the config has no `issues:` value yet, and says so; an
    existing value is kept and reported, never overwritten (R8.5).
    The line goes over an empty `issues:` line, else just after the
    template's commented-out `# issues:` line, else at the end of the
    file; the file's line endings are kept. When R24's move is
    ambiguous and moves nothing, the key is not written either, and
    `yngorch` says so.
3.  Labels (`epic` and `workflow:*`) are created in the issues repo:
    the flag's value, else the config's `issues:` value, else
    `origin`'s repo. A config value that is not `<owner>/<repo>`,
    with no flag, skips the labels with a warning naming it.
4.  A value that is not `<owner>/<repo>` stops the install before
    anything is written. `<owner>` is letters, digits and `-`;
    `<repo>` adds `.` and `_`; a URL is refused.

## R32 Documentation and version

Epic: #66 · Slice: #68

1.  Every script change lands in both `.ps1` and `.sh`.
2.  README, INSTALL and guide section 25 describe the issues repo:
    when to use one, the `issues:` key, the install flag, and that
    issues and code are named by full reference across the two.
3.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.7.0.

## R33 The auto-promote setting

Epic: #74 · Slice: #75 (item 1, the template)

1.  The config (R23) decides Gate 1 in advance with a top-level
    yes/no key, as `merge:` decides Gate 2 (R7). The template carries
    it with this description, word for word:

    ``` yaml
    # Promote approved slices to Agent-Ready automatically.
    #   no   You promote each slice (label workflow:ready-for-agent)
    #        before an agent may start it. (default)
    #   yes  Approving the Epic's plan promotes its agent slices, and
    #        work starts at once. The run still stops whenever your
    #        attention is required: approving the plan, slices only a
    #        person may do, open review decisions, merges you keep, and
    #        repeated failures.
    auto-promote: no
    ```

2.  `yes` (or `true`, any case) turns it on. An absent key, or any
    other value, means `no`: every project without the key behaves
    as before.
3.  The orchestrator reads the key fresh at the start of every run,
    beside `issues:` (locate.md step 3), and holds it to the run's
    end. It takes the value as it takes `issues:` (no trailing comment,
    quotes or spaces); a bad value never stops the run.
4.  `auto-promote:` and `merge:` stay separate: each gate keeps its
    own advance decision. A hands-off Epic is `auto-promote: yes` with
    `slice-to-epic: auto`; `epic-to-main` stays as the person set it.

## R34 Plan approval promotes

Epic: #74 · Slice: #76

1.  With `auto-promote: yes`, planning (R3) is unchanged up to the
    person's approval of the plan table. That approval is the
    promotion: the plan table says so above it ("Approving this plan
    promotes the slices routed to an agent: `auto-promote: yes`").
2.  Each slice routed to an agent is created labelled
    `workflow:ready-for-agent` instead of `workflow:needs-triage`.
3.  The run goes straight on to dispatch (R4) in the same run, with no
    second invocation.
4.  On a re-plan, only the new slices the person approved are
    promoted; existing slices keep their labels.

## R35 Human-routed slices stay with a person

Epic: #74 · Slice: #76

1.  With `auto-promote: yes`, a slice routed to a person (the guide's
    *Never promoted to `ready-for-agent`* list, or the planner unsure)
    is created labelled `workflow:ready-for-human`, never
    `workflow:ready-for-agent`. Plan approval cannot override the
    list.
2.  The run works on every slice that does not wait on it; slices
    whose `Depends on:` names it wait.
3.  The hand-back lists it with its reason, ahead of the items it
    holds up (SKILL.md step 5).

## R36 The record of a plan promotion

Epic: #74 · Slice: #76

1.  Each slice promoted by plan approval gets, when it is created:
    -   the label `workflow:ready-for-agent`;
    -   a comment: `Promoted by plan approval (auto-promote: yes), <date>.
        Plan approved by the person in the orchestrator session.`;
    -   a run-log line: `<date> #<n> promoted by plan approval`.
2.  Dispatch's Gate 1 check (R4) accepts a slice when either holds:
    -   the last `workflow:ready-for-agent` was applied by a person,
        as today; or
    -   the config says `auto-promote: yes` now, the slice is a sub-issue
        of the Epic being run, and the Epic's run log has its
        `promoted by plan approval` line.

    The application the orchestrator makes at creation is judged by
    the second route only, even when it reads on the timeline as the
    person's (the orchestrator acting through their token): for a
    slice with the log line, the first application never counts as a
    person's. The second route holds only while that first application
    is the only one; a label applied again later, after a dispatch or
    a hand-back, must come from a person. A pass by the second route
    logs `gate 1 by plan approval`.
3.  A standalone issue, or a slice created by hand, has no such line:
    it reaches a worker only through a person's label, whatever
    `auto-promote:` says. A slice or standalone run (R19, R20) checks the
    same way.
4.  With `auto-promote: no`, the run-log line counts for nothing: a
    plan promotion made under `yes` does not survive switching to `no`.

## R37 The config, documented

Epic: #74 · Slice: #75

1.  `templates/yngorchestratorconfig.yml` documents every key it
    holds, `issues:`, `auto-promote:` and each `merge:` path, each with:
    -   what it decides, and which gate (Gate 1, Gate 2) or concern;
    -   every allowed value and what it does;
    -   the default, and what an absent key or unknown value means;
    -   when the orchestrator reads it (start of every run, or each
        merge);
    -   who changes it (the person) and whether `yngorch` writes it.
2.  The template's header is accurate: where the file lives, that it
    is never committed and no branch can change it, that `yngorch`
    writes it whole only when absent and otherwise only adds the
    settings it lacks (R39), and that the orchestrator reads it fresh
    each run.
3.  The template ends with two worked examples, commented: the
    default (every gate with a person) and hands-off
    (`auto-promote: yes`, `slice-to-epic: auto`), each listing where the
    run still stops for a person.
4.  The folder's README (R26) gives every key the same facts in its
    `yngorchestrator` section, as a table, and the two examples.
5.  Every key added later is documented the same way, in both files.
6.  The documentation is written for a person reading the file cold:
    plain words, and each term (Epic, slice, plan, Gate 1, Gate 2) is
    glossed in the template's header and above the README's table.
    The template stays valid YAML with the defaults unchanged, and
    the worked examples stay commented, so only the live keys are
    read.
7.  No comment line other than the `# issues: <owner>/<repo>`
    placeholder begins with `# issues:`, so `yngorch -IssuesRepo`
    writes the key just after that placeholder (R31.2).
8.  The `workflow:ready-for-agent` label that `yngorch` creates is
    described as set by a person, or by plan approval when
    `auto-promote: yes` (R36), in both `.ps1` and `.sh`.

## R38 Documentation and version

Epic: #74 · Slice: #77

1.  Guide section 6 names Gate 1 *by plan approval* beside *Gate 2 by
    policy*: what it allows, what it never allows (R35, R36.3), and
    its record (R36). Section 25 shows the `auto-promote:` key.
2.  README and INSTALL mention `auto-promote:` where they mention `merge:`.
3.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.8.0.
4.  `yngorch`'s closing lines, in both `.ps1` and `.sh`, name
    `auto-promote` beside the merge rules: the config it creates is
    `auto-promote: no` with every merge path `required`, and the next
    step is to set both.

## R39 Config upgrade on reinstall

Epic: #82

1.  When a config file that `yngorch` installs from a template (R41)
    already exists, `yngorch` brings it up to date with its template:
    every setting the template has and the file lacks is added.
    Nothing already in the file is changed, removed or reordered:
    values, comments, blank lines, encoding and line endings stay as
    they are. A file that is absent is still written whole from the
    template (R8.5).
2.  A **setting** is a section of the template that starts at a
    `# --- Setting: <name> ---` header line and runs to the line before
    the next such header, the worked-examples banner, or the end of the
    file. `<name>`, the header's first word after `Setting:`, is the
    setting's top-level key. A section is a setting whether its key is
    active or ships commented out (`# issues: <owner>/<repo>`).
3.  The **worked-examples banner** is the first line beginning
    `# ====`. Everything from it to the end of the template is
    documentation: never a setting, never added.
4.  A **nested key** is an active key indented under an active key
    whose value is a block, one key per line (`merge:` holding
    `slice-to-epic:`). It is named by its path, `merge.slice-to-epic`.
    The same rule applies level by level, at any depth.
5.  **Present** means:
    -   a setting: its key is active at the start of a line
        (`<name>:`), or its `# --- Setting: <name> ---` header is in
        the file. A key commented out under a kept header is present
        and stays commented out. A section the person deleted, header
        and key, is missing and comes back at its template value,
        which behaves as the absent key did.
    -   a nested key: an active key of that name in its parent's block.
        A commented-out line (`# <key>:`) is not an active key. Under
        a parent written flow-style (`merge: {slice-to-epic: auto}`), a
        key named inside the braces is present. Under a parent active
        more than once, a key in any of its blocks is present.
6.  A missing setting is inserted whole, its section's lines exactly as
    in the template, just above the file's worked-examples banner; in
    a file with no banner, at the end, after a final line break if the
    file lacks one. Several missing settings go in template order.
7.  A missing nested key is inserted just after the last key line of
    its parent's block, at the indentation of that block's keys,
    carrying its template line's trailing comment. A parent that is
    missing comes with its whole section (6), its keys included. A
    parent that is present but not active (its key commented out) gets
    no keys added.
8.  A nested key is not inserted, and is reported with a warning
    (R40.4), when its parent cannot be extended line by line:
    -   the parent's value is written on the parent's own line (`merge: {slice-to-epic: auto}`);
    -   the block's indentation holds a tab, or its keys are not all
        at one indentation;
    -   the parent key is active more than once at its level.

    The warning names the key, the reason, and the exact line to paste
    by hand, the template's line as it is (indentation and trailing
    comment included):

    ``` text
    warning  .yngaiplaybook/yngorchestratorconfig.yml: <path> not added, <reason>; add it by hand under <parent>: as "<template line>"
    ```

    `<parent>` is the parent's own key name. The reasons, checked in
    this order, the first that holds named:
    -   `<parent> is set more than once`;
    -   `<parent> has its value on the same line`;
    -   `the keys under <parent> are indented with a tab`;
    -   `the keys under <parent> are not all at one indentation`.

    In a reason, `<parent>` is the parent's path. Every other missing
    setting and key is still added.
9.  Inserted lines use the file's line endings, CRLF or LF, taken from
    its first line break; a file with none takes the template's.
10. It runs after the migration (R24) and before the `issues:` write
    (R31.2). When R24.2 holds and nothing is created in
    `.yngaiplaybook/`, it changes nothing either, and says so, one
    line per config file, just before the `issues:` skipped line:
    `skipped  .yngaiplaybook/yngorchestratorconfig.yml not upgraded (move .yngaiplaybook/ by hand first, then run again)`.
11. Re-running adds nothing: after one run the file holds every
    setting and key it can, and a second run reports nothing new.

## R40 Backup and report

Epic: #82

1.  Before its first change to a file, `yngorch` copies the file to
    `<file>.bak` beside it
    (`.yngaiplaybook/yngorchestratorconfig.yml.bak`), replacing an
    older backup. When nothing is added, no backup is written and an
    existing one is left as it is.
2.  It reports, one line each, in the install's step format:
    -   the backup: `backed up .yngaiplaybook/yngorchestratorconfig.yml -> yngorchestratorconfig.yml.bak`;
    -   each setting added: `added .yngaiplaybook/yngorchestratorconfig.yml: <name> (new in the template)`;
    -   each nested key added: `added .yngaiplaybook/yngorchestratorconfig.yml: <path>: <value> (new in the template)`;
    -   nothing added: `kept .yngaiplaybook/yngorchestratorconfig.yml (yours, nothing new)`.

    The lines come in this order: the backup; then the `added` lines,
    settings and nested keys mixed, in template order; or, when
    nothing is added, the `kept` line. Then the R39.8 warnings, in
    template order; then the notes (3), in the order their keys appear
    in the file.
3.  Every active key in the file, top-level or nested, that the
    template does not have, active or commented out, gets a note:
    `note .yngaiplaybook/yngorchestratorconfig.yml: <path> is not in the template; the orchestrator ignores it`.
    The key is left as it is. A note is not a warning.
4.  A key skipped by R39.8 is a warning, counted with the install's
    other warnings, so an agent doing the install reports it
    (INSTALL, *For the agent doing the install*).

## R41 Every config file

Epic: #82

1.  The upgrade (R39, R40) is one routine in each script, taking a
    template and its target file. `yngorch` runs it for every config
    file it installs from a template, from one list of pairs. Today the
    list holds one pair: `templates/yngorchestratorconfig.yml` ->
    `.yngaiplaybook/yngorchestratorconfig.yml`. A config file added
    later is one more pair, with no new upgrade code.
2.  Every config template follows the layout the routine relies on:
    one `# --- Setting: <name> ---` header above each top-level key;
    block values one key per line, indented with spaces; worked
    examples, if any, commented, below a `# ====` banner line.
3.  A config file added later is named by R23.2 and documented as
    R37 sets out.
4.  Both `yngorch.ps1` and `yngorch.sh` behave the same and print the
    same lines (R27.1). Path separators may differ between the scripts:
    `yngorch.ps1` may print `.yngaiplaybook\` where `yngorch.sh` prints
    `.yngaiplaybook/`.

## R42 Documentation and version

Epic: #82

1.  The template's header (R37.2) says `yngorch` writes the file whole
    only when absent, and on a reinstall adds the settings and keys it
    lacks without changing any line, after backing it up to
    `<file>.bak`. Each setting's *Changed by* line says `yngorch` adds
    the key when missing and never changes it.
2.  The folder's README (R26) says the same in its `yngorchestrator`
    section, and its layout tree (R23.2) shows
    `yngorchestratorconfig.yml.bak`.
3.  INSTALL's reinstall text and guide section 25 say a reinstall keeps
    every setting the person has and adds new ones, with the backup.
    Section 25 shows the report lines (R40.2), and its layout tree
    shows `yngorchestratorconfig.yml.bak`. INSTALL tells the agent
    doing the install to report an R39.8 warning with its line to
    paste, and to pass a note on.
4.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.9.0.

## R43 Worktree names

Epic: #90

1.  A new worktree's folder names its issue's number, and a slice's
    folder names its Epic's number too, so a folder listing tells
    which issue each worktree is for and which Epic a slice belongs
    to:

    | Kind       | Branch                     | Worktree folder              |
    |------------|----------------------------|------------------------------|
    | Epic       | `epic/<n>-<name>`          | `epic<n>-<name>`             |
    | slice      | `slice/<n>-<name>`         | `epic<e>-slice<n>-<name>`    |
    | standalone | `fix/<n>-<name>`           | `fix<n>-<name>`              |

    `<n>` is the issue's number and `<e>` the slice's Epic: its parent
    issue's number, never read from the Epic worktree's folder name.
    Both are the issues repo's numbers (R29), as in branch names.
    Numbers are not padded: they read as `#<n>` and as the branch
    does. Branch names are unchanged.

    In general `<n>` and `<e>` are the issue's ID as its branch writes
    it. On a tracker with keyed IDs, the key goes in as written:
    `epic/AUTH-100-authentication` gives `epicAUTH-100-authentication`,
    and its slice `slice/AUTH-101-oauth` gives
    `epicAUTH-100-sliceAUTH-101-oauth`.
2.  Every place that creates a worktree uses these names: `worktree.md`
    (Epic, slice and standalone runs) and step 2 of `dispatch.md`
    (slices of an Epic run).
3.  Existing worktrees keep their folders. Branches and worktrees are
    found by branch (R16, R17.1), so a folder named the older way
    (`epic-<name>`, `slice-<epic>-<name>`, `fix-<name>`) works as
    before. Nothing renames or moves a worktree.

## R44 The issue records its branch and worktree

Epic: #90

1.  When the orchestrator creates a branch for an issue (an Epic, a
    slice or a standalone issue), it adds a line to that issue's body,
    after a blank line at its end:

    ``` text
    Branch: `<branch>`
    ```

    It is the line R16.1 reads, so later runs find the branch by name
    rather than by pattern. A body that already has a `Branch:` line
    is left as it is: that line still wins (R16.1). A branch that
    already exists, found by R16, adds no line.
2.  When it dispatches an issue to a worker, it comments on the issue,
    naming the branch and the worktree folder:

    ``` text
    Dispatched: branch `<branch>`, worktree `<folder>`
    ```

    `<folder>` is the worktree's folder name, below `<root>`. The
    comment is posted once per dispatch, so a slice sent back to a
    worker after a failure gets a second one.
3.  Both are issue commands, run against the issues repo (R29).

## R45 Documentation and version

Epic: #90

1.  `guides/epic-workflow.md`, INSTALL and README name worktrees as
    R43 sets out, in every section, example, tree, table and command
    (in the guide today: sections 1, 3, 4, 7 to 10, 12, 13, 15, 16, 19,
    22 to 25). Where a section describes the naming, it says older
    folders keep their names and still work (R43.3), and that the
    issue records its branch and worktree (R44).
2.  The guide's examples use plain issue numbers, as GitHub and the
    orchestrator do: `epic/AUTH-100-authentication` becomes
    `epic/100-authentication` with worktree `epic100-authentication`,
    `slice/AUTH-101-oauth` becomes `slice/101-oauth` with worktree
    `epic100-slice101-oauth`, and so on for every example ID.
    Section 3's naming table keeps one note that a tracker with keyed
    IDs puts the key in as written (R43.1).
3.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.10.0. Earlier CHANGELOG entries are history
    and keep their names.

## R46 Each run in its own instance

Issue: emsumagangjr/YNGAIPlaybook#122

The procedure is `skills/yngorchestrator/launch.md`, reached from
step 5 of `locate.md` to check the lock, and, once the worktree
exists, from `locate.md` (an Epic, after `worktree.md` step 4) and
`scoped.md` (a slice or a standalone issue, after its Gate 1 check and
its step 4). It replaces R18.1's "the session stays where it was
started".

1.  **Hand-off.** An Epic, slice or standalone run started outside the
    issue's own worktree finds or creates that worktree (R17), opens a
    new agent instance there with `/yngorchestrator <n>` already sent,
    logs `launched` with the workspace or terminal, and the launching
    session's run ends. A slice or standalone run checks Gate 1 and
    its dependencies (R19.1) before any branch is created, as before.
2.  **In place.** A session already in the issue's own worktree (its
    current branch is `epic/<n>-`, `slice/<n>-` or `fix/<n>-` for the
    issue's kind) runs as the dispatcher right there. No flag chooses
    between the two.
3.  **Workers.** Slice workers stay `slice-worker` subagents inside the
    dispatcher's instance.
4.  **Slice runs.** A run started directly on a slice works the same
    way, into the slice's worktree; its lock is its Epic's (R21.2).
5.  A run on an issue at `workflow:in-review` (R19.4) launches into
    the worktree on its pull request's head branch; with no worktree
    there, it runs in place.

## R47 The launcher

Issue: emsumagangjr/YNGAIPlaybook#122

1.  The launcher is herdr when herdr is installed and its server is
    running (`herdr status server --json` reports `running: true`),
    and a new terminal window otherwise. The config's top-level
    `launcher: herdr | terminal` overrides the detection; absent,
    empty or any other value leaves it to detection, and never stops
    a run. R55 adds the Herdr app, `launcher: herdr-app`, first in
    detection.
2.  **herdr.** `herdr workspace create --cwd <worktree> --label
    "<name>" --focus`, then `herdr agent start <agent name> --kind
    claude --pane <root pane> -- --name "<name>" "/yngorchestrator
    <n>"`, `<name>` being the instance's name (R53): the command
    is the agent's first prompt, so it runs once the agent is up. An
    agent that asks a question at startup (`agent_not_ready`, such as
    trusting a new worktree's folder) counts as launched, and the
    person is told to answer it in the workspace.
3.  **Terminal.** Windows Terminal (`wt.exe -w new new-tab -d
    <worktree> --title "<name>" cmd /k claude --name "<name>" "..."`)
    on Windows, Terminal.app through `osascript` on macOS, and
    `$TERMINAL -e` on any other system, each starting `claude --name
    "<name>"`. A command whose argument starts with `/` runs
    with `MSYS_NO_PATHCONV=1`, so Git Bash passes it on unchanged.
4.  The herdr workspace, the terminal window and the Claude session
    carry the instance's name (R53).
5.  When the run ends, the workspace or window stays open with the
    hand-back list on screen.
6.  **Launch failure.** A missing program, a herdr error or a command
    that fails: the run gives the reason in one sentence, logs
    `launch-failed <reason>`, closes a herdr workspace it created, and
    runs as the dispatcher in the current session, taking the lock
    first.

## R48 The lock at launch

Issue: emsumagangjr/YNGAIPlaybook#122

1.  The launcher never takes the lock; it checks the lock for the
    run's log (R21) before anything else:
    -   no lock: it launches;
    -   a lock, and a herdr workspace on the lock's worktree (the
        worktree holding the lock's `session:` folder; a pane whose
        `cwd` is that worktree or below it): it focuses that
        workspace, and nothing new starts;
    -   a lock and no such workspace: it stops with today's lock
        message (R21.3).
2.  Only a person deletes a lock, as before. The instance a launch
    opens takes the lock itself, through its own `locate.md`.
3.  Until then the launching run writes only what setting up the
    worktree writes (R17, R44.1) and its run log lines (`refused`,
    `launched`, `launch-failed`).

## R49 The agent setting

Issue: emsumagangjr/YNGAIPlaybook#122

1.  The config's top-level `agent:` names the agent the instance runs.
    Absent or empty, it is `claude`.
2.  Any other value stops the run before the lock and before touching
    anything, naming the value and the config file, and saying other
    agents come with emsumagangjr/YNGAIPlaybook#61.

## R50 Continue

Issue: emsumagangjr/YNGAIPlaybook#122

1.  `/yngorchestrator continue` in an issue's worktree takes the issue
    from the current branch (`epic/<n>-`, `fix/<n>-`, `slice/<n>-`)
    and resumes in place from the run log's last line (R21). A slice
    uses its Epic's lock and log.
2.  From the root, or a worktree whose branch names no issue (`main`),
    it lists the active runs: every open issue with a run log
    (`yngorchestratorruns/<m>.md`). Each gets one line: number,
    running or idle (its lock present or not), kind, title and the
    log's last line, running runs first. With one active run it goes
    straight to it; with several the person picks one; with none it
    asks for the issue. The chosen run goes through R48.
3.  A bare `/yngorchestrator` does the same as `continue`. It replaces
    the earlier rule that took the Epic recorded on the branch
    (`branch.<branch>.epicid`).

## R51 The installer and the documentation

Issue: emsumagangjr/YNGAIPlaybook#122

1.  `yngorch` (`.ps1` and `.sh`, at parity) writes neither `launcher:`
    nor `agent:`, and prints one line saying whether it found herdr.
    R56 replaces this for `launcher:`, which `yngorch` now writes from
    a flag or a question, and for the line, now one per product.
    The config template carries both as settings with their keys
    commented out, so a reinstall adds their documentation, never a
    key, and a key a person set is not reported as ignored.
2.  INSTALL.md, the folder's README template and guide section 25
    document both keys, and list herdr as optional.

## R52 Version

Issue: emsumagangjr/YNGAIPlaybook#122

1.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.12.0.

## R53 The instance's name

Issue: emsumagangjr/YNGAIPlaybook#125

1.  An instance the launcher opens (R46.1) is named after its project
    and its worktree, in one line: `<project> · <folder>`, `<project>`
    being the project root's folder name and `<folder>` the worktree's
    folder name (`YNGAIPlaybook · epic98-yngproviders`,
    `YNGAIPlaybook · epic98-slice110-issues-repo-path`). The folder
    carries the kind, the number, the topic and, for a slice, its Epic.
2.  The name is the herdr workspace's label (R47.2), the terminal
    window's title (R47.3; Terminal.app and `$TERMINAL` take it from
    the session) and the Claude session's name (`claude --name`, shown
    in the prompt box, the `/resume` picker and the terminal title).
3.  herdr gets the same one-line form: herdr 0.9.0 keeps a line break
    in a label, but its sidebar joins the two lines.
4.  A session a person opens that runs in place (R46.2) is left as it
    is. The name replaces 1.12.0's `#<n> <name>`.
5.  The `launched` log line records the name:
    `launched herdr <workspace_id> "<name>"`,
    `launched terminal <program> "<name>"`.

## R54 Version

Issue: emsumagangjr/YNGAIPlaybook#125

1.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.12.1.

## R55 The Herdr app launcher

Issue: emsumagangjr/YNGAIPlaybook#129

1.  herdr ships as two products: the **herdr CLI** (`herdr`, a
    terminal UI, the launcher of R47.2) and the **Herdr app**
    (`herdr-app`, a desktop window whose terminals `hc` runs).
    `launcher:` takes `herdr-app | herdr | terminal`; `herdr` keeps
    meaning the herdr CLI, so every config written before behaves as
    it did.
2.  **Detection.** Absent, empty or any other value: the Herdr app
    when `herdr-app status` succeeds (its window is open), else the
    herdr CLI when its server is running (R47.1), else a terminal
    window. A named launcher is used whether or not it is running.
3.  **Herdr app.** `herdr-app do space.new --name "<name>" --folder
    <worktree> --argv '["claude","--name","<name>"]' --task
    "/yngorchestrator <n>"`, `<name>` being the instance's name (R53).
    The app passes the task to `claude` as its first prompt, so it
    runs once the agent is up, after any question it asks at startup;
    the person is told to answer it in the space. The space is in
    front.
4.  **The lock at launch** (R48.1) also finds a Herdr app space: a
    terminal in `hc ls` whose `cwd` is the lock's worktree or below
    it, its space read from its `herdr.space` label (`hc get`), and
    focused with `herdr-app do space.select --id <space>`.
5.  **Launch failure** (R47.6): an error reply (exit 1,
    `{"error": …}`) or no `herdr-app` fails the launch; a space it
    created is closed with `space.close --confirmed true`.
6.  The `launched` log line is `launched herdr-app <space id>
    "<name>"`.

## R56 yngorch asks which launcher

Issue: emsumagangjr/YNGAIPlaybook#129

It replaces R51.1's "writes neither `launcher:` nor `agent:`" for
`launcher:`; `agent:` stays unwritten.

1.  `yngorch` (`.ps1` and `.sh`, at parity) takes `-Launcher` /
    `--launcher herdr-app|herdr|terminal`, in any case. Any other
    value stops the install before anything is written.
2.  In step 3, beside `issues:`, while the config has no `launcher:`
    value:
    -   with the flag, it writes the flag's value, without asking;
    -   without it, when the herdr CLI or the Herdr app is on PATH and
        the install can ask (PowerShell: an interactive console whose
        input is not redirected; sh: stdin and stdout a terminal), it
        asks, listing the products found in detection order (R55.2),
        then `terminal`. Enter takes the first; a number or a value
        picks one; anything else asks again. It writes the answer;
    -   when it cannot ask, it writes nothing and prints a `note`
        naming the flag; with no herdr product it says nothing here.
3.  A `launcher:` value already set is kept and reported, never
    changed, the flag's differing value named as not written. A value
    that is not one of the three is kept with a warning that runs
    detect one instead.
4.  The key is written as `issues:` is (R31.2), just after the
    template's `# launcher:` placeholder. When R24.2 holds, nothing is
    asked, and a flag's value is reported as skipped.
5.  Step 8 prints one `found` line per product, the Herdr app first,
    each naming its `launcher:` value; with neither, one `note`.

## R57 Documentation and version

Issue: emsumagangjr/YNGAIPlaybook#129

1.  The config template's `launcher` setting, the folder's README
    template, INSTALL (including what an agent doing the install asks
    the person), README and guide section 25 describe the three values,
    detection, and the question.
2.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.13.0.

## R58 Asking the person

Issue: emsumagangjr/YNGAIPlaybook#132

1.  When a run needs information only the person has (a gap in the
    spec, an acceptance criterion it cannot check, signals that
    conflict, anything it would otherwise guess), it grills the
    person: one question per message, never several at once and never
    a list to answer together; each with its recommended answer and
    why; the next built on the answer to the last. It looks up what
    the code, the spec, the issue or the run log can tell it instead
    of asking.
2.  It stops when nothing open is left or the person says to go on,
    sums up what was decided, and carries on with the step that asked.
3.  The rule is the skill's own (*Asking the person* in `SKILL.md`):
    it needs no other skill or plugin.
4.  Planning (R3) asks its questions this way before it shows the plan
    (a slice with no spec section, an open acceptance criterion, a
    dependency or file the code cannot tell), recuts on each answer,
    and shows the table with what the questions settled; whatever the
    person leaves open is listed with the plan. Conflicting kind
    signals (R15.2) are one question, with the recommended kind.
5.  A plain pick between things the run found is one question. Plan
    approval and the gates are the person's decisions; grilling never
    stands in for them.

## R59 Remote Control

Issue: emsumagangjr/YNGAIPlaybook#132

1.  The config's top-level `remote-control: yes | no`: `no` or
    `false`, in any case, is `no`; absent, empty or any other value is
    `yes`, and never stops a run.
2.  With `yes`, every instance a run launches (R47.2, R47.3, R55.3)
    starts `claude --name "<name>" --remote-control "<name>"`, so its
    Remote Control session carries the instance's name (R53). With
    `no`, it starts as before.
3.  A session the person started, and a run that goes on in it (R46,
    R47.6), is not changed.
4.  `yngorch` never writes the key; it adds the setting from the
    template when it is missing (R39.2).

## R60 Documentation and version

Issue: emsumagangjr/YNGAIPlaybook#132

1.  The config template, the folder's README template, INSTALL and
    guide section 25 describe `remote-control:`; the guide describes
    how a run asks.
2.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.14.0.

## R61 Deferred worktree removal

Issue: emsumagangjr/YNGAIPlaybook#124

A run in its own instance (R46) sits in the worktree its merge would
remove (R5.2, R19.3, R20.3), and the instance stays open after the
hand-back, holding the folder; Windows refuses to remove a folder in
use. The removal moves to a run that does not sit in it, the same way
on every system. The procedure is step 4 of *On a merge* and *Sweep
deferred removals* in `track.md`.

1.  **Defer.** After a slice or standalone merge, a run whose session
    folder is inside the worktree it would remove (the worktree
    holding the session, `git rev-parse --show-toplevel`, is that
    worktree) does not attempt the removal. It logs
    `worktree removal deferred <path>`, `<path>` as
    `git worktree list` prints it, and tells the person the worktree
    is removed by a later run. A run whose session is anywhere else
    (an Epic run on a person's merge, a run in place after a failed
    launch) removes the worktree and its local branch at once, as
    before.
2.  **Sweep.** Every `/yngorchestrator continue` and bare
    `/yngorchestrator` (step 2 of `locate.md`, from any folder, before
    a run is picked) and every Epic run (step 1 of `SKILL.md`, after
    *On a merge*) sweeps deferred removals. A removal is deferred
    while a run log holds its `#<n> worktree removal deferred <path>`
    line and no later `#<n> worktree removed` line. For each one in a
    log whose `<log>.lock` is absent, the sweep takes that lock (R21)
    while it writes the log, removes the worktree and its local branch
    as `track.md`'s step 4 does, logs `worktree removed`, and deletes
    the lock. A lock the sweeping run already holds (an Epic run's own
    log) counts as absent. A worktree the session sits in is skipped.
    One Git no longer lists (removed by hand, or unregistered by an
    earlier removal Windows refused, which leaves the folder behind)
    has its leftover folder removed if empty and its local branch
    deleted, then is logged `worktree removed`.
3.  **Refused.** A removal the system still refuses during the sweep
    (the instance still open, uncommitted changes, an unmerged branch,
    a leftover folder not empty) is reported to the person, naming
    the worktree, the command and why, and logs nothing: it stays
    deferred for the next sweep. The sweep never forces a removal.

## R62 Documentation and version

Issue: emsumagangjr/YNGAIPlaybook#124

1.  Guide section 25 describes the deferred removal and the sweep.
2.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.14.1.

## R63 The grouped Spaces sidebar

Issue: emsumagangjr/YNGAIPlaybook#191

The Herdr app (R55.1) lists every space flat. Its own sidebar nests a
worktree space under its main checkout's, which never fires on the
layout this playbook works in: `<project>/.bare` beside its worktrees
(R5), where every space is a linked worktree and none is the main
checkout. So a person running several Epics across several projects
reads one flat list of worktree names with no project in it. The
playbook ships a sidebar that gathers them, and the install offers it.

1.  `spaces-view:` takes `project | herdr`. `project` installs the
    grouped sidebar; `herdr` leaves the app as it ships. Absent or
    empty means `herdr`, and the question is asked again on the next
    install that can ask. No run reads the key: it is read by
    `yngorch`, at install, and shapes nothing the orchestrator does.
2.  `yngorch` (`.ps1` and `.sh`, at parity) takes `-SpacesView` /
    `--spaces-view project|herdr`, in any case. Any other value stops
    the install before anything is written. In step 3, after
    `launcher:`, while the config has no `spaces-view:` value:
    -   with the flag, it writes the flag's value, without asking;
    -   without it, when the Herdr app is on PATH and the install can
        ask (R56.2's test), it asks;
    -   when it cannot ask, it writes nothing and prints a `note`
        naming the flag; without the Herdr app it says nothing here.
    A value already set is kept and reported when the flag is absent
    or agrees with it. **The flag overrides a kept value**: given and
    differing, it is written over and reported as `wrote`, naming
    what the value was; writing `herdr` adds a `note` that an
    installed sidebar is left where it is, with the command that goes
    back. This is the one way to change the key without opening the
    config. A value that is neither of the two stays with a warning
    that the sidebar is left as Herdr ships it when no flag is given,
    and is written over like any other when one is.

    **A kept value is asked again when this machine shows it did not
    take**: no flag, the Herdr app on PATH, the install able to ask,
    the value not `project`, and no sidebar in the app's home
    (neither `mods/yng-spaces/main.js` nor
    `mods/yng-sheet-side/spaces.js`). That is the second machine, and the
    install that could not ask: the key says one thing and the app's
    home another, and without the question such a machine is grouped
    only by someone who knows the flag. A kept `project` is never
    asked about, because step 7 installs it anyway. The answer that
    keeps the value reports `kept … (yours, asked again)`, with the
    same warning when it is neither of the two; a changed answer is
    `wrote … (your choice, was <old>)`. Whether the home holds a
    sidebar is read once, beside `<app home>` (R63.4), so step 3 and
    step 7 cannot disagree.

    `launcher:` keeps the older rule (R56.2): never overridden by its
    flag, and never asked again. It changes where runs open, not how
    a sidebar looks, and nothing on the machine can show that a kept
    launcher did not take. The key is written as `issues:` is
    (R31.2), just after the template's `# spaces-view:` placeholder.
    When R24.2 holds, nothing is asked, and a flag's value is
    reported as skipped.
3.  **The question** shows the shape it makes, says it writes into the
    Herdr app's own home for every project and not into this one, and
    gives the command that goes back. Enter declines: it changes what
    the person is looking at, outside the project they are installing
    in. `y`, `yes` and `project` accept; `n`, `no`, `herdr` and Enter
    decline; anything else asks again. Asked again about a kept
    value, it first says what the config holds and that no sidebar is
    installed here, and **Enter then keeps that value** instead of
    writing `herdr` over it — so declining a second time leaves the
    config exactly as it was, and a value that is neither of the two
    is not lost by pressing Enter. Typing `herdr` still answers
    `herdr` outright.
4.  **The install** (step 7, per user, not per project), with
    `spaces-view: project`:
    -   without `herdr-app` on PATH, or without `<app home>/layouts/
        main.json` (the app has never run), it writes nothing and
        reports `skipped`, naming what to do;
    -   else it reads which **shape** the app's own
        `layouts/main.json` draws its Spaces list in, on every install
        and reinstall, and writes `<app home>/layouts/yng-main.json`:
        that file with the Spaces block's one mod reference changed,
        so the layout carries whatever blocks the installed Herdr
        ships. The mod for that shape is copied, every file of its
        `templates/herdr/<mod>/`, into `<app home>/mods/<mod>/`:

        | Shape of `main.json` | Mod | Reference changed |
        |---|---|---|
        | a block of Herdr's own `spaces` mod (`"mod": "spaces"`; Herdr app up to 0.1.18) | `yng-spaces` | `"mod": "spaces"` to `"mod": "yng-spaces"` |
        | the sheet layout (Herdr app 0.1.20): a block whose content is `"mod": "sheet-side"` with `"props": {"part": "spaces"}` | `yng-sheet-side` | that block's `"sheet-side"` to `"yng-sheet-side"`; the `top`, `agents` and `foot` parts stay on Herdr's `sheet-side` |

        The old shape is looked for first. A `main.json` of neither
        shape is a `warning` naming the file, and nothing is written:
        no mod, no layout.
    `<app home>` is `HERDR_APP_HOME`, else `~/.config/herdr-app`.
    Herdr replaces its own mods and layouts on every start but never
    touches a clone, so both files stay as written until a reinstall
    overwrites them. Nothing of Herdr's is changed or removed, and
    `spaces-view: herdr` later removes nothing: it only stops the
    reinstall.
5.  **Showing it.** The install sends `herdr-app do layout.switch
    '{"name":"yng-main"}'` and does not check it: `herdr-app` answers
    the console it was started from, so a script reading its reply
    gets nothing, or a panic on the closed pipe, whether or not the
    window is open. It then prints a `note` with that command, which
    works whenever the window is open.
6.  **The mods.** `yng-spaces` is a clone of the app's shipped
    `spaces` mod (0.1.18); `yng-sheet-side` is a clone of its shipped
    `sheet-side` mod (0.1.20), in which only `spaces.js`, the
    `SpaceList`, is changed, so the sheet look stays: the Spaces
    heading, its "+ New space" button, the search row, and the rail
    when narrow. Each is changed in the same four places, named in its
    header comment with the version it was taken from (`mod.json`'s
    `cloned_from.version`):
    every space in a repository goes under that repository's header,
    main checkout or not; a space at a project root, which Git calls
    no repository, is keyed to the same project as the worktrees it
    owns, through `<root>/.bare`; a header is drawn per project and
    folds its project away when clicked, the space in use staying
    shown; and a project showing only its own root keeps its single
    row, with no header to say its name twice. The header wears the
    project's letter mark. Herdr never updates a clone, so when the
    installed app's version differs from the `cloned_from.version` of
    the mod this install copied the install prints a `note` saying so,
    naming that mod. No note follows a `main.json` of neither shape,
    since nothing was copied.
7.  Step 8's Herdr app `found` line names `spaces-view: project`
    beside `launcher: herdr-app`.

## R64 Documentation and version

Issue: emsumagangjr/YNGAIPlaybook#191

1.  The config template's `spaces-view` setting, INSTALL (including
    what an agent doing the install asks the person), README and guide
    section 26 describe the two values, what is installed and where,
    the question, and how to go back.
2.  CHANGELOG entry; `VERSION`, the skill's `metadata.version` and the
    guide header move to 1.18.0.
