# YNG Orchestrator: Decisions

Dated log of options refused, one line of why each.

- **2026-10-08** Refused: Claude Code's built-in subagent worktree
  isolation. It creates worktrees outside the `.bare/` layout with its
  own names; the orchestrator creates each slice worktree itself and
  points the worker at its path.
- **2026-10-08** Refused: the orchestrator as a subagent. Subagents
  cannot start subagents, so the orchestrator runs in the main session.
- **2026-10-08** Refused: workers reporting by writing to a shared
  status file. A worker's final message already returns to the
  orchestrator; a file adds a second source of truth and write races.
- **2026-10-08** Refused: workers updating issue labels. The guide makes
  the dispatcher the only writer of issue state.
- **2026-10-08** Refused: scoped labels (`workflow::`). GitHub has none;
  plain labels prefixed `workflow:` carry the same states.
- **2026-10-08** Refused: a model-invoked `orchestrate` skill. Running an
  Epic is a person's call; a description would sit in every session's
  context to enable something nobody wants triggered implicitly.
- **2026-10-08** Refused: one `SKILL.md` holding every step. Planning,
  dispatch and tracking each run on their own branch of the loop; split
  files keep the entry short and let slices change them independently.
- **2026-10-09** Refused: reading the merge config from the working
  branch. A slice could set its own path to `auto` and merge itself;
  `origin/main` changes only through a merge a person already allowed.
- **2026-10-09** Refused: GitHub's native auto-merge. It merges on
  checks alone; `auto` here also needs a `done` report and an empty
  review record, which only the orchestrator sees.
- **2026-10-09** Refused: excluding the whole `.orchestrator/` folder
  from Git. The config beside the run log must be committed.
- **2026-10-09** Refused: committing the orchestrator, its config or its
  logs to the project. The owner wants it standalone; the project root
  beside `.bare/` already holds local files outside Git (`.shared/`).
  This supersedes reading the config from `origin/main`: a file no
  branch holds is safer than one only `main` holds.
- **2026-10-09** Refused: a user-level install (`~/.claude/`). It would
  put the worker's description in every project's sessions; per project
  keeps it where Epics run.
- **2026-10-09** Refused: renaming the role word "orchestrator" in
  every sentence. The guide's role (dispatcher, orchestrator) is
  generic; the brand belongs on the product's names: the command,
  folders, skill identity, and first mention.
- **2026-10-09** Refused: renaming `slice-worker` and the `yngorch`
  installer. The installer already carries the prefix; the worker is
  out of this Epic's scope.
- **2026-10-09** Refused: installing `yngv` into the project root beside
  `yngshared`. It is a personal tool, used from any folder; per user on
  PATH makes a bare `yngv` work as `templates/agents.md` advises.
- **2026-10-09** Refused: `yngorch.sh` appending to `~/.bashrc` or
  `~/.zshrc`. Shells differ (bash, zsh, fish) and a startup file is the
  person's; it prints the line instead.
- **2026-10-09** Refused: a user-level install to run from the project
  root. A personal skill outranks a project one of the same name, so
  every project would run the user's copy and drift from its own
  install; the root gets a `.claude/` link instead (R14).
- **2026-10-09** Refused: handing off to a new session in the target
  worktree. The skill already works by absolute path from the root;
  a hand-off breaks the one-command run.
- **2026-10-09** Refused: re-running the full `yngorch` installer for a
  new worktree. It needs the playbook's source path, unknown inside
  another project; `<root>/yngshared` is always there once installed.
- **2026-10-09** Refused: requiring an open issue with the `epic` label.
  The orchestrator works within whichever issue it is given: an Epic,
  a slice or a standalone issue.
- **2026-10-09** Refused: refusing closed issues outright. The person
  may want one reopened and resumed; the orchestrator asks.
- **2026-10-09** Refused: classifying by label only, or by tracker
  structure only. A new Epic has no sub-issues yet, and a label alone
  cannot tell a slice.
- **2026-10-09** Refused: a slice run continuing into its siblings. It
  stays within the slice named; driving the Epic is an Epic run.
- **2026-10-09** Refused: a log per invoked issue. A slice logged apart
  from its Epic leaves the Epic's log stale and risks a second
  dispatch.
- **2026-10-09** Refused: a new `issue-to-main` merge path. The
  template's `fix-to-main` already covers standalone work on `fix/*`.
- **2026-10-09** Refused: a subfolder per tool
  (`.yngaiplaybook/yngorchestrator/config.yml`). A flat folder with
  `<tool><purpose>` names keeps every file one level down and its owner
  in its name; the owner chose it.
- **2026-10-09** Refused: a bare `runs/` in the shared folder. Once
  other tools share `.yngaiplaybook/`, it no longer says whose runs.
- **2026-10-09** Refused: moving `.shared/` into `.yngaiplaybook/` in
  this Epic. It breaks every worktree's links and is `yngshared`'s
  concern; this Epic covers the orchestrator's files only.
- **2026-10-09** Refused: the skill migrating an old folder itself, or
  falling back to the old paths. Two copies of the move would drift;
  reading no config silently treats every path as `required` and
  starts a fresh log. It stops and names `yngorch`.
- **2026-10-09** Refused: writing the folder's README once and keeping
  it as the person's. It documents the installed version; only an
  overwrite keeps it true.
- **2026-10-09** Refused: 2.0.0 for the move. The migration is
  automatic, as the 1.2.0 move from `.orchestrator/` was.
- **2026-10-12** Refused: one issues repo serving several code repos.
  Each issue would have to name its code repo, and a run would have to
  find the matching project root; this Epic covers one project with
  one issues repo.
- **2026-10-12** Refused: recording the issues repo in `.bare`'s Git
  config. It is hidden from the person and outside the folder's
  README; the config file is theirs and already read every run.
- **2026-10-12** Refused: inferring the issues repo from a URL
  argument alone. A bare number stays ambiguous, and a mistyped URL
  would be trusted.
- **2026-10-12** Refused: trackers other than GitHub in this Epic. The
  docs' "use its equivalent" note covers them.
- **2026-10-13** Refused: stopping the install on a malformed `issues:`
  value already in the config. Only the labels depend on it, so they
  are skipped with a warning; the orchestrator stops the run on it
  (R28.3).
- **2026-10-13** Refused: a fully automatic mode with no plan approval.
  No person would see the scope before code is written.
- **2026-10-13** Refused: the orchestrator applying
  `workflow:ready-for-agent` with no record. Through the person's own
  token it reads as theirs, and Gate 1 could no longer be checked.
- **2026-10-13** Refused: invoking the run on a standalone issue
  counting as its promotion. Promotion stays a deliberate act.
- **2026-10-13** Refused: auto-promoting any open issue. Anyone who can
  open an issue could put an agent to work.
- **2026-10-13** Refused: plan approval overriding the guide's
  Never-promoted list. The list stays absolute.
- **2026-10-13** Refused: a separate `workflow:plan-approved` label.
  The comment and run-log line carry the record without another label
  to install and explain.
- **2026-10-13** Refused: recording a plan promotion in the run log
  only. Nothing on the issue would show who promoted it.
- **2026-10-13** Refused: one `mode` switch setting both gates. It
  couples two gates and hides which one was loosened.
- **2026-10-13** Refused: a per-Epic `Promote:` line in the issue body.
  Anyone who can edit the Epic could switch Gate 1 off; the config is
  the person's alone.
- **2026-10-13** Refused: `promote: label | plan`. The values name the
  mechanism, not the outcome; a yes/no `auto-promote:` with its
  description says what turning it on does, and where it still stops.
- **2026-11-14** Refused: sending `/yngorchestrator <n>` with
  `herdr agent prompt` after `agent start` (emsumagangjr/YNGAIPlaybook#122).
  A new worktree's folder can open with Claude Code's trust question,
  which leaves the agent blocked and the prompt rejected; passed as the
  agent's first prompt (`-- "/yngorchestrator <n>"`), it runs once the
  person answers.
- **2026-11-14** Refused: finding a run's herdr workspace by its label
  (`#<n> <name>`). A slice run holds its Epic's lock from the slice's
  workspace, and a person can rename a workspace; the lock's `session:`
  folder and the panes' `cwd` name the worktree either way.
- **2026-11-14** Refused: leaving `launcher:` and `agent:` out of the
  config template. A reinstall would then note a key a person set as
  one the orchestrator ignores; the template carries both settings with
  their keys commented out, so `yngorch` still writes neither key.
- **2026-11-14** Refused: taking the lock while a launching session
  sets up the worktree, then releasing it to launch. The launcher never
  takes the lock (R48.1); it checked the lock was absent, and the
  instance it opens takes it.
- **2026-11-15** Refused: a two-line herdr label, `<project>`, a line
  break, then `<folder>` (emsumagangjr/YNGAIPlaybook#125). herdr 0.9.0
  keeps the line break in the label, but its sidebar draws the two
  lines joined (`YNGAIPlaybookepic98-…`); the one-line
  `<project> · <folder>` reads as two parts there, as in the terminal
  title and `/resume`.
- **2026-11-15** Refused: keeping the issue's number and topic as the
  name (`#98 yngproviders`, 1.12.0) (emsumagangjr/YNGAIPlaybook#125).
  It does not say which project a run belongs to; the worktree's folder
  already carries the kind, the number, the topic and the Epic.
- **2026-11-18** Refused: a separate `herdr: cli | app` key beside
  `launcher:` (emsumagangjr/YNGAIPlaybook#129). Two keys would hold one
  choice; `launcher: herdr-app` names it in the key that already
  decides it.
- **2026-11-18** Refused: renaming `launcher: herdr` to `herdr-cli`
  (emsumagangjr/YNGAIPlaybook#129). Every config already written would
  need an alias read forever; `herdr` keeps meaning the CLI it always
  meant.
- **2026-11-18** Refused: the herdr CLI first in detection
  (emsumagangjr/YNGAIPlaybook#129). The owner chose the Herdr app first
  when its window is open; a person running only the CLI sees no
  change.
- **2026-11-18** Refused: asking which launcher on every install
  (emsumagangjr/YNGAIPlaybook#129). It re-asks a settled choice; the
  question comes only while `launcher:` has no value, and the person
  edits the key to change it.
- **2026-11-18** Refused: asking when the install cannot take an
  answer, as when an agent runs it (emsumagangjr/YNGAIPlaybook#129). The
  install would wait forever; it prints a note naming `-Launcher` /
  `--launcher`, and INSTALL tells the agent to ask the person and pass
  the flag.
- **2026-11-18** Refused: finding a run's Herdr app space by its name
  (emsumagangjr/YNGAIPlaybook#129). As with herdr workspaces, a person
  can rename it; a terminal's `cwd` and its `herdr.space` label name the
  worktree and the space either way.
- **2026-11-18** Refused: loading Matt Pocock's `grilling` skill
  (emsumagangjr/YNGAIPlaybook#132). The playbook would depend on a
  plugin not every project has; the rule is written into the skill
  (R58.3), and works the same everywhere.
- **2026-11-18** Refused: listing the plan's questions under its table
  (emsumagangjr/YNGAIPlaybook#132), as before 1.14.0. The owner asks
  for one question at a time; answers asked together come back thin,
  and each answer can change the next question and the cut.
- **2026-11-18** Refused: Remote Control always on, with no setting
  (emsumagangjr/YNGAIPlaybook#132). Not every person wants each run
  reachable from claude.ai; the owner chose a setting, on by default.
- **2026-11-18** Refused: turning Remote Control on in the session the
  person started (emsumagangjr/YNGAIPlaybook#132). That session is
  theirs, started as they chose; the setting shapes only the instances
  a run opens.
- **2026-11-18** Refused: removing a merged run's worktree at once and
  reporting the refusal for the person to remove by hand
  (emsumagangjr/YNGAIPlaybook#124), as before 1.14.1. Every slice and
  standalone merge on Windows left the person a manual step; the owner
  chose defer and sweep in triage.
- **2026-11-18** Refused: deferring only on Windows
  (emsumagangjr/YNGAIPlaybook#124). An instance sitting in a folder it
  removes is wrong on every system; one rule behaves the same
  everywhere.
- **2026-11-18** Refused: closing the run's instance, or forcing the
  removal, to free the folder (emsumagangjr/YNGAIPlaybook#124). The
  instance stays open with the hand-back on screen, and a forced
  removal could discard work; a refused sweep reports and tries again
  next time.
- **2026-12-04** Refused: one space per project with a tab per run,
  which is the Herdr app's own model for it
  (emsumagangjr/YNGAIPlaybook#191). It would have meant changing what
  a run opens, from `space.new` to a tab in a space found by name, and
  consolidating the spaces a person already has; grouping the sidebar
  leaves every run, and `launch.md`, exactly as they are.
- **2026-12-04** Refused: shipping the `yng-main` layout as a file
  (emsumagangjr/YNGAIPlaybook#191). A layout carries every block of
  the Herdr version it was taken from, so a shipped one would go stale
  against the app it is installed beside; building it from the app's
  own `layouts/main.json`, one reference changed, keeps whatever that
  version ships.
- **2026-12-04** Refused: patching the app's freshly cloned `spaces`
  mod rather than shipping a whole `main.js`
  (emsumagangjr/YNGAIPlaybook#191). A textual patch against a file
  Herdr rewrites between versions fails silently and leaves no
  sidebar; a whole file is honest about what it is, and the version
  note says when the app has moved past it.
- **2026-12-04** Refused: reading `herdr-app do`'s reply to report
  whether the layout was shown (emsumagangjr/YNGAIPlaybook#191). It
  answers the console it was started from: captured in a script it
  prints nothing, or panics on the closed pipe, whether or not the
  window is open. The install sends the command and prints it, instead
  of claiming an outcome it cannot see.
- **2026-12-04** Refused: installing the grouped sidebar by default,
  without asking (emsumagangjr/YNGAIPlaybook#191). It writes outside
  the project being installed, into the app's own home, and changes
  what the person is looking at; the owner chose a question that Enter
  declines.
- **2026-12-04** A kept `spaces-view:` is asked about again when the
  machine has no sidebar installed, and Enter then keeps the value
  (emsumagangjr/YNGAIPlaybook#191). Overriding by flag fixed the
  second machine only for a person who knew the flag; the install
  still said `kept` and asked nothing. The five conditions keep it
  from being a nag with nothing behind it: the app is here, there is
  a console, the value is not `project`, and the app's home shows no
  sidebar. Refused: a third value for the key that would stop the
  question for good, since Enter already writes nothing and one
  documented command puts a grouped sidebar back. `launcher:` is not
  asked again: nothing on the machine can show that a kept launcher
  did not take.
- **2026-12-04** `-SpacesView` / `--spaces-view` overrides a
  `spaces-view:` already set, and is the only flag that overrides its
  key (emsumagangjr/YNGAIPlaybook#191). Written once and never
  changed, the key could be moved only by hand-editing the config, so
  a second machine that declined the question, or was installed by an
  agent that could not ask, could not be grouped by any later
  install. `launcher:` keeps the older rule: it decides where every
  run opens, a standing choice about the machine, where this one is a
  sidebar that one documented command puts back.
- **2026-12-04** Refused: a `spaces-view: herdr` value that removes an
  installed sidebar (emsumagangjr/YNGAIPlaybook#191). The files are
  the person's once written, and another project's install may have
  put them there; the value only stops the reinstall, and going back
  is one documented command.
- **2026-12-18** Refused: deriving `yng-main` from the Herdr app's own
  `layouts/main.json` on each release and re-deriving it when the
  installed version moves. The rule R63 writes down — take the app's
  layout and change its one `"mod": "spaces"` reference — matches
  nothing in Herdr 0.1.21, where the sidebar is
  `{"mod": "sheet-side", "props": {"part": "spaces"}}` and the
  standalone `spaces` and `agents` mods are superseded. A fresh
  install on a current Herdr therefore finds nothing to rewrite and
  writes a layout that groups nothing, silently. Re-deriving buys one
  release and breaks on the next: the vendor's layout is a file they
  rewrite on every start, not an interface. The install instead
  detects that the rule no longer matches and **fails loudly**, and
  grouping is asked of Herdr itself rather than cloned.
- **2026-12-18** `spaces-view: project` was only ever working on this
  machine because `yng-main.json` is written once and never touched
  again: it is frozen at 0.1.18 while the app has moved three
  releases. The freeze that keeps a person's layout theirs is the same
  freeze that strands them on a layout predating whatever the app
  has since fixed. Recorded here because a future reader finding a
  loud failure where a feature used to be will otherwise repair it by
  re-deriving, and walk straight back into this.
