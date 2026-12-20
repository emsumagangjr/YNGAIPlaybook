# YNGAIPlaybook

The playbook for running AI coding agents in parallel: one Epic, isolated
worktrees, two human gates. This glossary fixes the words the guide, the
installer, the orchestrator and the worker all have to use the same way.

## Language

### A run and what it runs in

**Session**:
A Claude Code conversation, identified by its name and resumable after the
program that hosted it is gone. It outlives any particular process or window.
_Avoid_: chat, context, instance

**Agent**:
A running program that reports its status (working, blocked, idle, done) to the
terminal hosting it. An agent carries at most one session.
_Avoid_: bot, worker (reserve _worker_ for the slice worker), process

**Space**:
The desktop app's unit of work: a named place opened on one folder, holding the
terminals a person works in. A space outlives the agents inside it.
_Avoid_: window, workspace, pane, tab

**Terminal**:
One shell inside a space. It may host an agent, or merely be a shell.
_Avoid_: console, session

### What makes them distinct

A space can come back with its terminal and no agent, and a session can exist
with no agent running it. The three fail independently, so a report that says
only "the session didn't start" does not say which one is missing.

### Losing them

**Holder**:
The background process on a machine that keeps terminals alive while no window
is showing them. It does not survive a reboot, a logout, or its own crash.
_Avoid_: daemon, server, core

**Lost terminal**:
A terminal whose holder died. The space, its folder and the terminal's address
all come back; what was running in it does not.
_Avoid_: dead pane, orphaned terminal, crashed session

**Resume command**:
What a program tells its terminal to run in order to bring itself back after
being lost. A program that announces one is restored; a program that announces
none is replaced by a plain shell.
_Avoid_: restart hook, respawn command

**Candidate terminal**:
A local, live terminal whose argv is a bare shell: one that lost its program
and has not had another started in it. A pane still holding a live agent is
not a candidate.
_Avoid_: dead pane, orphan

**Substantive session**:
A session holding at least one user message that is not a local-command caveat,
the wrapper a slash command's output arrives in. A session that is only a slash
command is a stub, whatever its size.
_Avoid_: real session, big session

**Proposal**:
The whole list `yngresume` prints before it asks anything: one row per candidate
terminal, with the substantive session it would resume in it.
_Avoid_: menu, prompt

### What this costs

A lost terminal is not a crash to be debugged: it is the documented outcome for
any program that announces no resume command. The session survives it, because
a session is not the agent that was reading it.
