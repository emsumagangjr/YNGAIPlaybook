# YNG Resume: Decisions

Dated log of options refused, one line of why each.

- **2026-12-18** Refused: re-dispatching a lost run from durable state
  instead of resuming its session (emsumagangjr/YNGAIPlaybook#198).
  Re-issuing `/yngorchestrator <n>` would depend on nothing but the
  spec, the board, the branch and the PR, and so on no on-disk layout
  Claude Code could change; resuming the conversation was chosen
  instead, to keep the agent's in-flight reasoning.
- **2026-12-18** Refused: scoping recovery to this playbook's runs. Of
  the ten sessions lost to the holder's death on 2026-12-17, none were
  playbook runs: they were hand-started agents in four unrelated
  repositories. A playbook-only tool would have recovered none of
  them, and the same tool would have been rebuilt machine-wide later.
- **2026-12-18** Refused: choosing the session automatically, by
  recency (`claude -c`) or by size. The newest session in a worktree
  in daily use is routinely a stub: in `epic177-yngboardcommand` it is
  2.8 KB of `/clear` against a 1.6 MB session five days older. Resuming
  the wrong conversation into a repository mid-slice is worse than
  resuming none, so every relaunch is proposed and confirmed.
- **2026-12-18** Refused: offering every shell with no agent in it. All
  25 local terminals qualified after the reboot, including the ones
  meant to be shells; a confirm step with that much noise becomes
  something to click through. Only folders holding substantive
  sessions are offered, and a folder with no session history has
  nothing to resume by definition.
- **2026-12-18** Refused: re-enabling Remote Control on a resumed run.
  It makes a session reachable from outside the machine, nothing on
  disk records which runs had it, and a tool that guesses it on for
  ten sessions at once is not a default worth shipping. An explicit
  flag keeps it one keystroke away.
- **2026-12-18** Refused: recovering without being asked, on app start
  or on first `yngboard`. Relaunching several agents that will then act
  on repositories is a person's decision, and the moment it would fire
  is the moment they are still logging in — the two-gate rule applies
  to a machine coming back as much as to an Epic starting.
- **2026-12-18** Refused: minting a session id at launch
  (`--session-id <uuid>`) and recording it with the run. Adopted
  first, on the grounds that it makes recovery exact and depends only
  on a documented flag, then dropped: once every space is proposed and
  confirmed, minting buys exactness for playbook runs alone, at the
  price of a second path through recovery and a change to the
  orchestrator's launch. Additive later if proposing proves tiresome
  for orchestrator runs.
- **2026-12-18** Refused: `pwsh -NoExit -Command "claude --continue"`
  as a pane's program, so that a restart resumes the conversation. A
  lost terminal's original command is never run again — recovery uses
  the program's OSC 7577 resume command if it has one, and a shell if
  it does not — so this survives an app restart and buys nothing
  across a reboot, which is the case that costs the sessions.
- **2026-12-18** Refused: adopting a fresh terminal into the space
  (`hc run --keep --label herdr.space=… --label herdr.tab=…`). The
  pane survives the holder's death in the right space and the right
  folder; adopting would leave the space holding two terminals where
  one was wanted. `hc send` types the resume into the pane that is
  already there.
- **2026-12-18** Refused: recovering terminals on other machines. `hc`
  can reach them, and a second machine's holder can die the same way,
  but a tool that relaunches agents onto a repository nobody is
  watching is not what a person reaches for while their own machine is
  coming back.
- **2026-12-18** Refused: treating a clean shutdown as the fix.
  Stopping the holder before a planned restart makes the loss
  deliberate — `expected drain, lost=0` in the core log, against the
  `unexpected` case — but it restores no agents. Documented as hygiene
  and said plainly not to be a fix, or it will be read as one.
- **2026-12-21** Adopted, refuted, and replaced: "an argv is a bare
  shell when it holds **exactly one element** whose file name is a
  shell" (R3.3 as first written). The recording of 2026-12-21,
  `fixtures/lost-panes-2026-12-21.json`, matches that rule **zero**
  times across 29 terminals, the 25 lost included: every local pane's
  argv is four elements — the shell, `-NoExit`, `-Command` and a
  payload — so R3 as written would have recovered nothing, and R3.4's
  table hid it by abbreviating a lost pane's argv to its leader. What
  replaced it tests the **payload**: a pane lost its program when its
  leader is a shell and nothing after the leader names a program, a
  command switch's payload counting as no program when it begins with
  herdr-core's prompt shim. The shim is matched **by prefix**
  (`$global:__hc_prompt`), never in full, because the shim is herdr's
  to change between versions and a literal match would quietly stop
  recognising lost panes after an upgrade — failing silently and in
  the direction that loses agents. Checked against the recording, the
  replacement selects the 25 panes it marks lost and neither the live
  local pane nor the three on the second machine.
- **2026-12-28** Measured (R12.1): `hc send --if idle` **does** match a
  lost pane, despite `hc ls` reporting `status: null` and `turn: 0` for
  a shell. So the send is gated on `--if idle` rather than fired
  unconditionally, and a pane that is mid-command refuses the text
  instead of receiving it behind whatever is running. The null status
  is `hc ls`'s summary of a shell, not the whole of what the server
  knows.
- **2026-12-28** Measured (R12.2): `claude --resume <id> --name
  "<name>"` keeps the session's own id and applies the display name.
  Nothing forks, so a session is proposed once and only once however
  many times it has been resumed, and R8.1's reason for passing the
  name — that the prompt box, the tab and `/resume` each say which
  worktree the conversation belongs to — holds as written.
- **2026-12-28** Measured (R12.3): `hc send` reaches a pane whose space
  is not in front; no `herdr-app do space.select` is needed first.
  Recovering ten spaces therefore does not bring each to the front in
  turn, the screen stays where the person left it, and the printed
  proposal remains their one view of what is about to happen (R5.1,
  R7.3).
- **2026-12-28** Adopted (R5.3): where several panes came back on one
  folder, that folder's sessions are **dealt out** across them — the
  first pane the largest, the second the next — and a pane the folder
  has run out of sessions for is dropped. Five panes shared one folder
  in the recording, and proposing one session to all five offered to
  resume one conversation into five panes: five agents appending to one
  session file. Refused instead: **one question per folder**, which
  breaks R6.1's one question per pane; and **leaving it for the person
  to skip**, which makes the safe answer the one that takes the most
  work, on the step where a tired person is answering twenty-five
  questions. A number can still reach a session dealt to another pane
  (R5.4 lists the folder's, not the pane's), so a session already
  confirmed is refused and the same pane asked again (R6.3).
- **2026-12-28** Adopted (R9.3): a run that reads a recording
  **proposes and stops** — it asks nothing and sends nothing. R9.3
  already promised `hc` would not be called at all while
  `YNGRESUME_RECORDING` is set, and that promise had no cost while the
  tool only printed. A recording is another machine at another moment,
  so its addresses are not this machine's, and sending to them would
  type a resume into whatever local pane happened to share an address.
  Refused: sending from a recording behind a confirmation, which buys
  nothing and puts a stranger's pane addresses in front of `hc send`.
- **2026-12-28** Refused: a `--dry-run` flag that prints the `hc send`
  it would make. It was wanted only to test the send path, and the
  recording above already gives that for nothing; a second way to not
  send is a second thing to get wrong on the half of `yngresume` that
  acts.
