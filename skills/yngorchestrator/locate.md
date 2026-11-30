# Locate the issue

You find the project root, read its provider and host, resolve its
code repo and issues repo,
check that the issue belongs to this project, tell what kind of
issue it is, and decide where the run goes: here, when the session is
in the issue's own worktree, or into an instance of its own there
([launch.md](launch.md), R46). Nothing here changes a branch, a
worktree or an issue, except a reopen the person said yes to and the
sweep of deferred removals a `continue` runs (step 2).

A `board` run leaves after step 4 for [board.md](board.md) and ends
there (*The `board` command*, yngboardcommand R1.3). It changes
nothing at all: not an issue, not a branch, not a worktree, not the
lock and not the run log (yngboardcommand R2).

The session may have started at the project root, in any worktree, or
in any folder below one. Every command below names its target by
absolute path, so the result is the same from each; only steps 2 and
5 look at the session's own folder.

When a step stops the run, tell the person the reason in one sentence
and end the run.

## 1. Find the root

`<root>` is the folder holding `.bare/`. Inside a worktree, Git names
it; at the root itself, which is outside Git, the folder is the root:

``` bash
if common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
  root=$(dirname "$common")        # <root>/.bare -> <root>
elif [ -d .bare ]; then
  root=$(pwd -P)                   # session started at the root
fi
```

Check `"$root/.bare"` is a folder. When `root` is unset, or Git's
common dir is not a `.bare` folder, stop: the session is not inside a
project laid out as the guide's bare repository and worktrees.

Then check the root has been migrated to `<root>/.yngaiplaybook/`
(R25). Test only whether the folders exist; open nothing in them:

``` bash
if [ ! -d "$root/.yngaiplaybook" ] &&
   { [ -d "$root/.yngorchestrator" ] || [ -d "$root/.orchestrator" ]; }; then
  echo "unmigrated"
fi
```

On `unmigrated`, stop before the lock, before reading the issue, and
before touching anything. Name the old folder you found, and tell the
person to re-run `yngorch` (`.ps1` or `.sh`) from the playbook: it
moves the config and the run logs into `<root>/.yngaiplaybook/`. Then
they start the run again. Never move, copy or read the old folder
yourself.

A root with neither folder is a fresh install: go on. The config is
then absent (every merge path `required`), and the lock step creates
`yngorchestratorruns/`.

Done when `<root>` is an absolute path whose `.bare/` exists, and the
root holds `.yngaiplaybook/` or no older folder.

## 2. Read the argument

The argument is `<issue>`, `continue`, `board`, `board <n>`, or
nothing: a bare `/yngorchestrator` is `continue` (R50.3). `continue`
and `board` are the **bare words** — a word that is neither a number
nor a URL — and both are read below, after the forms of `<issue>`
(yngboardcommand R1.2).

`<issue>` takes three forms:

| Form           | Example                                       | Issue number |
|----------------|-----------------------------------------------|--------------|
| number         | `39`                                          | `39`         |
| `#` and number | `#39`                                         | `39`         |
| URL            | `https://github.com/<owner>/<repo>/issues/39` | `39`         |

A URL is an issue's web address on the provider (the provider file's
*Issue URL*): `https://<url host>/<url repo>/issues/<n>`, where GitLab
puts `/-` before `/issues`, and Bitbucket's browser address adds a
title slug after the number (`/issues/39/fix-the-login-page`). Drop
that slug, then split the URL without knowing the provider yet:

``` bash
url=$(printf '%s\n' "$arg"      | sed -E 's#^(https://bitbucket\.org/[^/]+/[^/]+/issues/[0-9]+)/[^/]+/?$#\1#')
url_n=$(printf '%s\n' "$url"    | sed -nE 's#^https://[^/]+/.+/issues/([0-9]+)/?$#\1#p')
url_host=$(printf '%s\n' "$url" | sed -nE 's#^https://([^/]+)/.+/issues/[0-9]+/?$#\1#p')
url_repo=$(printf '%s\n' "$url" | sed -nE 's#^https://[^/]+/(.+)/issues/[0-9]+/?$#\1#p' | sed 's#/-$##')
```

Anything that is neither one of those three forms nor one of the two
bare words stops the run, a pull request URL (`/pull/39`,
`/-/merge_requests/39`, `/pull-requests/39`) included: the
orchestrator runs on issues. A number is the issues repo's; step 3
checks the host and repository a URL names. `board <n>` takes `<n>` in
the same three forms, read the same way (yngboardcommand R1.1).

### `continue`

`continue` resumes a run without its number (R50). In a worktree, the
current branch names the issue:

``` bash
branch=$(git branch --show-current 2>/dev/null)
n=$(printf '%s\n' "$branch" | sed -nE 's#^(epic|fix|slice)/([0-9]+)-.*#\2#p')
```

That is `<n>`, the issue of `epic/<n>-`, `fix/<n>-` or `slice/<n>-`.
The session is then in that issue's own worktree, so step 5 runs it
here, and the lock's procedure resumes it from the run log's last line
(*The lock* in [SKILL.md](SKILL.md)); a slice's lock and log are its
Epic's.

From the root, or a worktree whose branch names no issue (`main`),
there is no `<n>` yet: step 3 picks the run, once the provider is
known (*Pick a run* there).

Every `continue`, from anywhere, first runs *Sweep deferred removals*
in [track.md](track.md) (R61.2): worktrees a merged run could not
remove from inside, because its instance sat in them, are removed now
where nothing holds them. The sweep skips a worktree this session sits
in, and needs only `<root>`.

### `board`

`board` gathers one run board fresh, writes it and opens it
(yngboardcommand R1.1). Hold `<board only>` with `<n>`: the run is
steps 1 to 4 and then [board.md](board.md), and it ends there — *The
`board` command* below, which is where it leaves this file
(yngboardcommand R1.3).

With `<n>`, it is that issue's board, whatever worktree the session is
in; its kind comes from step 4 as it always does (yngboardcommand
R4.2).

With no `<n>`, the worktree holding the session decides, by its own
branch — the same read `continue` makes, and a different answer from
it (yngboardcommand R4.1):

| Branch              | The board               |
|---------------------|-------------------------|
| `epic/<n>-`         | the Epic's, `<n>`       |
| `slice/<n>-`        | **that slice's**, `<n>` |
| `fix/<n>-`          | the standalone's, `<n>` |
| `main`, or the root | `<n>` is required       |

``` bash
branch=$(git branch --show-current 2>/dev/null)
n=$(printf '%s\n' "$branch" | sed -nE 's#^(epic|fix|slice)/([0-9]+)-.*#\2#p')
```

A `slice/<n>-` worktree takes **that slice's** board, never its
Epic's: a person standing in one slice's worktree asked for that
slice, and the Epic's other eight rows are other problems
(yngboardcommand R5.3). From the root, or a worktree whose branch
names no issue (`main`), there is no `<n>` and none is picked: stop,
and ask the person for one, naming `/yngorchestrator board <n>`. Step
3's *Pick a run* is `continue`'s, and a board is not a run.

`board` sweeps nothing. The sweep of deferred removals belongs to
`continue` (R61.2), and this command removes no worktree, as it
creates none (yngboardcommand R2.5).

Done when a `continue`'s deferred removals are swept, and you hold an
issue number `<n>` — with `<board only>` beside it for a `board`
run — or know step 3 picks it.

## 3. Resolve the provider and the repositories

The run works through one provider, on one host, in two repositories
(*The provider* and *Two repositories* in [SKILL.md](SKILL.md)).
Resolve them here, before the lock, and hold them for the run.

Every key below is a top-level key of
`<root>/.yngaiplaybook/yngorchestratorconfig.yml`, read now, at the
start of every run, from that file and no other. Take a value without
a trailing comment, surrounding quotes or spaces:

``` bash
cfg="<root>/.yngaiplaybook/yngorchestratorconfig.yml"
value() {
  sed -n "s/^$1:[[:space:]]*//p" "$cfg" 2>/dev/null | head -n 1 |
    sed 's/[[:space:]]*#.*$//; s/[[:space:]]*$//; s/^["'\'']\(.*\)["'\'']$/\1/'
}
```

**The provider**, `<provider>`, is `provider:`, in lower case; no file,
no key or an empty value is `github` (R14.1). The supported providers
are the provider files beside this skill, `<skill>` being the folder
that holds this file and [SKILL.md](SKILL.md):

``` bash
provider=$(value provider | tr '[:upper:]' '[:lower:]'); provider=${provider:-github}
supported=$(ls "<skill>/providers" | sed -n 's/\.md$//p' | grep -vix readme | tr '\n' ' ')
printf '%s\n' $supported | grep -qx -- "$provider"
```

A provider with no file stops the run before the lock, before reading
the issue, and before touching anything: name the value, the config
file and the supported list (R2.2). Otherwise load
`<skill>/providers/<provider>.md`, the run's **provider file**, and no
other provider's file (R7.2). Its *Facts* and operations hold for the
whole run.

**The host**, `<host>`, is `host:`; no key or an empty value is the
provider file's *Cloud host* (R14.1). A host is a name with an
optional port, no scheme and no path:

``` bash
host=$(value host); host=${host:-<the provider file's cloud host>}
printf '%s\n' "$host" | grep -Eq '^[A-Za-z0-9.-]+(:[0-9]+)?$'
```

A value that fails this stops the run before the lock, naming it and
the config file.

**The code repo** is `origin`'s repository:

``` bash
git --git-dir="<root>/.bare" remote get-url origin
```

Take `<code repo>` from it: the whole path after the host, without
`.git`, from either the HTTPS form (`https://<host>/<path>.git`, an
optional user before the host) or the SSH form
(`git@<host>:<path>.git`, `ssh://git@<host>[:port]/<path>.git`):

``` bash
code=$(git --git-dir="<root>/.bare" remote get-url origin |
  sed -E 's#^[a-z+]+://([^@/]+@)?[^/]+/##; s#^[^@/:]+@[^:/]+:##; s#\.git$##; s#/$##')
```

On GitLab the path keeps every subgroup (`<group>/<subgroup>/<project>`).
A path that fails the provider file's *Path form*, its `grep -E`
pattern held as `$form` (`printf '%s\n' "$code" | grep -Eq -- "$form"`),
stops the run: name
`origin`'s URL and the provider.

**The issues repo** is `issues:` (`issues=$(value issues)`):

| `issues:`                                    | `<issues repo>`               |
|----------------------------------------------|-------------------------------|
| no file, no key, or an empty value           | `<code repo>`                 |
| `<code repo>` itself (compared without case) | `<code repo>`                 |
| any other path in the provider's form        | that value                    |
| anything else                                | stop                          |

The form is the provider file's *Path form* (R11.2), `<owner>/<repo>`
on GitHub, checked with `$form` as for the code repo:

``` bash
printf '%s\n' "$issues" | grep -Eq -- "$form"
```

A GitLab path keeps its nested groups (`<group>/<subgroup>/<project>`)
and passes GitLab's form. A value that fails stops the run before the
lock, before reading the issue, and before touching anything: name the
value, the provider and the config file, and tell the person to
correct or remove the key. The issues repo is on the same provider and
host as the code repo (R11.1).

From here every issue operation targets `<issues repo>` and every pull
request operation `<code repo>`, on `<host>`; none is left to a tool's
default. Without an `issues:` value the two are the same repository,
and the run is what it was before the key existed.

**The Gate 1 setting**, `<auto-promote>`, is `auto-promote:` (R33). It
is the person's advance decision on Gate 1, as `merge:` is on Gate 2
([merge.md](merge.md)); the two never stand in for each other:

``` bash
case "$(value auto-promote | tr '[:upper:]' '[:lower:]')" in
  yes|true) autopromote=yes ;;
  *)        autopromote=no ;;
esac
```

`yes` or `true`, in any case, is `yes`. No file, no key, an empty
value or any other value is `no`, and never stops the run: with `no`
the run is what it was before the key existed. Hold `<auto-promote>`
for the whole run; a change to the file takes effect at the next run.
It decides two things only: how [plan.md](plan.md) labels the slices
it creates, and whether step 1 of [dispatch.md](dispatch.md) accepts a
plan promotion.

**The launcher**, `<launcher>`, is `launcher:`, in lower case (R47.1,
R55): `herdr-app` (the Herdr desktop app), `herdr` (the herdr CLI) or
`terminal` choose one; no file, no key, an empty value or any other
value leaves it to detection in step 3 of [launch.md](launch.md). It
never stops the run.

**Remote Control**, `<remote control>`, is `remote-control:` (R59):
`no` or `false`, in any case, is `no`; no file, no key, an empty value
or any other value is `yes`. It never stops the run, and it decides
one thing: whether the instance [launch.md](launch.md) opens starts
with Remote Control on.

``` bash
case "$(value remote-control | tr '[:upper:]' '[:lower:]')" in
  no|false) remotecontrol=no ;;
  *)        remotecontrol=yes ;;
esac
```

**The run board**, `<run-board>`, is `run-board:`, in lower case (R8):
`open` writes the board and opens it in the browser once, at the run's
first write, `no` writes no board; no file, no key, an empty value or
any other value is `write`, which writes the board and opens nothing.
It never stops the run, and it decides one thing: what the run does
with the board at each run-log event.

`handback-page:` is the setting's former name and is still honoured:
when the config has no `run-board:` key, the value of `handback-page:`
is read in its place, by the same three values. When both keys are
there, `run-board` wins. The orchestrator never rewrites either key,
here or anywhere else; only the person edits them.

``` bash
if grep -q '^run-board:' "$cfg" 2>/dev/null; then
  board=$(value run-board)          # the key is there: its own value, empty or not
else
  board=$(value handback-page)      # no run-board key: the former name's value
fi
case "$(printf '%s\n' "$board" | tr '[:upper:]' '[:lower:]')" in
  open) runboard=open ;;
  no)   runboard=no ;;
  *)    runboard=write ;;
esac
```

Hold `<run-board>` for the whole run, as read here; a change to the
file takes effect at the next run.

**The agent**, `<agent>`, is `agent:`, in lower case; no file, no key
or an empty value is `claude` (R49):

``` bash
agent=$(value agent | tr '[:upper:]' '[:lower:]'); agent=${agent:-claude}
```

Any other value stops the run before the lock and before touching
anything: name the value and the config file, say `claude` is the only
agent the orchestrator runs on today, and that other agents come with
[#61](https://github.com/emsumagangjr/YNGAIPlaybook/issues/61). Remove
the key or set it to `claude`.

**Pick a run** (`continue` with no `<n>`, step 2). The active runs are
the open issues with a run log (R50.2). Each log is
`yngorchestratorruns/<m>.md`, `<m>` an Epic's or a standalone issue's
number (*Run log* in [SKILL.md](SKILL.md)):

``` bash
ls "<root>/.yngaiplaybook/yngorchestratorruns" 2>/dev/null | sed -n 's/\.md$//p'
```

For each `<m>`, *read issue* `<m>`, and keep it when it is `open`. Its
kind is Epic when *mark epic* says so or *list children* `<m>` gives
any, else standalone. It is **running** while `<m>.lock` exists, else
**idle**. Show one line per run, running runs first, then by number:

``` text
#98   running  Epic        Provider abstraction    2026-11-14 #104 dispatched
#122  idle     standalone  Own instance per run    2026-11-13 #122 in-review <PR>
```

Each line is the number, running or idle, the kind, the title and the
log's last line. Then:

- **none**: say there is no active run, and ask the person for the
  issue;
- **one**: take it, without asking;
- **more**: ask the person which one.

The chosen run's number is `<n>`. It goes on like any other: step 5
sends it to its own instance, through the lock check of
[launch.md](launch.md) (R48), unless the session is in its worktree.

**A URL argument** must name `<host>` and the issues repo (compare both
without case). A URL naming any other host or repository, the code
repo included when it differs, stops the run, naming both the URL's
host and repository and the run's.

*Read issue* `<n>`. *Not found* stops the run: issue `<n>` does not
exist in `<issues repo>`. *A pull request* stops it too: `<n>` is a
pull request, not an issue.

Done when you hold `<provider>`, its provider file, `<host>`,
`<code repo>`, `<issues repo>`, `<auto-promote>`, `<launcher>`,
`<remote control>`, `<run-board>`, `<agent>` and `<n>`, the issue
exists in the issues repo, and you hold its state, state reason,
title, body and labels.

## 4. Tell the kind

Read the signals: *read parent* `<n>`; whether it is an Epic (*mark
epic*, to test); and whether it has children (*list children* `<n>`).

| Signals                                    | Kind           |
|--------------------------------------------|----------------|
| `epic`, or children, and no parent         | **Epic**       |
| a parent, no `epic`, no children           | **slice**      |
| none of them                               | **standalone** |

Any other mix conflicts: `epic` or children together with a parent.
Show the person the signals you found and ask which kind the issue
is, as *Asking the person* in [SKILL.md](SKILL.md) says: one question,
with your recommended kind and why. Continue only on their answer.

Done when the issue has one kind, from the signals or from the person.

## The `board` command

With `<board only>` (step 2), the run ends here. Follow
[board.md](board.md) for the one board step 2 named, say which board
you opened, and stop: steps 5, 6 and 7 below do not run, and no step
of [SKILL.md](SKILL.md) does (yngboardcommand R1.3). This is the only
argument that leaves this file anywhere but step 7.

### What you hand to board.md

board.md gathers, ranks, builds the payload, renders, writes and
opens, and it needs nothing steps 1 to 4 have not already found:

| What                                             | From                                                                 |
|--------------------------------------------------|----------------------------------------------------------------------|
| `<root>`, `<provider>` and its provider file, `<host>`, `<code repo>`, `<issues repo>` | steps 1 and 3 |
| `<n>`, its title, its state and its labels       | step 3's *read issue*                                                |
| its kind, and a slice's parent                   | step 4                                                               |
| `<log>`                                          | the kind (*Run log* in SKILL.md): an Epic's own number, a slice's parent, a standalone's own |
| the board's own issue                            | `<n>` itself, whichever kind it is (yngboardcommand R6.1)            |
| `<run-board>`                                    | **`open`**, whatever step 3 read                                     |
| the issue's branch, where it has one             | the bare repository's refs, read and never created                   |
| the Epic's worktree and its spec folder          | `worktree list`, read and never created; `null` where they are gone  |

`<run-board>` is `open` here even where the config says `no`: that
setting governs what a **run** does without being asked, and a command
typed by name is the person asking (yngboardcommand R10.2, R1.4). The
command's one write is its first write, so board.md's step 6 opens it.

The branch is read from the bare repository, and no branch is created
for a board:

``` bash
git --git-dir="<root>/.bare" for-each-ref --format='%(refname:short)' \
  "refs/heads/*/<n>-*" "refs/remotes/origin/*/<n>-*"
```

The Epic's worktree and its spec folder come from
`git --git-dir="<root>/.bare" worktree list --porcelain`. Where that
worktree is gone — a merged Epic's is removed
([track.md](track.md)) — the board renders with `epic.spec` null, and
nothing falls through to [worktree.md](worktree.md) to make one
(yngboardcommand R2.5).

### What it never does

Each of these is a way the command could do harm, and each is
forbidden outright (yngboardcommand R2):

- **It never launches an instance** (yngboardcommand R2.1). It
  short-circuits before step 5's launch decision and runs where it was
  typed: R46 is about runs, and opening a Herdr space to look at a
  board would be absurd.
- **It never takes the lock** (yngboardcommand R2.2). It writes no
  issue state, so there is nothing to serialise. It *reads* the lock,
  once, before writing a board (*When a run holds the lock* in
  board.md).
- **It appends no run-log line** (yngboardcommand R2.3). A board write
  is not an event (yngboard R3.4), and a `board` line would itself
  fire the write rule — a command that logs a line that rewrites the
  board that logged the line.
- **It never reads, drains or deletes a progress channel**
  (yngboardcommand R2.4). [dispatch.md](dispatch.md) opens a channel
  for the dispatcher, which is its only reader; a second reader would
  race the `logged` count and lose interim reports from the run log
  permanently.
- **It never creates a branch or a worktree** (yngboardcommand R2.5).
  It does not reach [worktree.md](worktree.md).
- **It never changes an issue** (yngboardcommand R2.6). It does not
  run step 6, so a closed issue is never offered a reopen.

A board this command writes during a live run may therefore **lag the
dispatcher's by one drain**: the interim reports still sitting in a
channel are not in the run log yet, and the board is built from the
log. That is the correct trade. A board is a rendering, the lag is one
drain and it closes itself at the dispatcher's next batch, and
corrupting the log to freshen a page is not a trade worth making.

**A closed issue's board renders as a record** (yngboardcommand R4.4).
Step 6, which shows the person a closed issue and offers the reopen,
is one of the steps that do not run: #135 and #155 are closed and both
have boards worth reading, so refusing them would make the command
useless for everything already delivered.

### Say which board, and which issue

Last, name in one line which board you opened and which issue it is
about (yngboardcommand R4.3). From a slice worktree a person could
otherwise not tell a slice board from its Epic's: both sit in
`.yngaiplaybook/`, and both are about work they are doing.

``` text
Slice board for #182 — <root>/.yngaiplaybook/yngboard-182.html
```

The kind is step 4's word: Epic board, slice board or standalone
board (yngboardcommand R13.1). Where board.md opened nothing — a run
holds the log and has written no board yet (yngboardcommand R3.2), an
operation failed (step 1 there), or the template placeholder was
missing (step 4 there) — that file's own line is the whole answer and
this one is not added: there is no board to name.

Done when the person holds the board and the line naming it, or
board.md's reason for there being none, and the run has ended.

## 5. Run here or launch

A `board` run never reaches here: it ended above, where it was typed
(yngboardcommand R1.3, R2.1).

`<log>` follows the kind (*Run log* in [SKILL.md](SKILL.md)): an
Epic's own number, a slice's parent, a standalone issue's own number.

The session is in the issue's **own worktree** when the branch of the
worktree holding the session's folder fits the kind (`epic/`,
`slice/`, `fix/`) and names `<n>`:

``` bash
git branch --show-current 2>/dev/null | grep -Eq "^(epic|slice|fix)/<n>-"
```

| Session                     | The run                                                   |
|-----------------------------|-----------------------------------------------------------|
| in the issue's own worktree | runs here, as the dispatcher (R46.2): take the lock (*The lock* in [SKILL.md](SKILL.md)) and go on to step 6 |
| anywhere else               | **launches** (R46.1): follow steps 1 and 2 of [launch.md](launch.md), which check the lock without taking it and bring the run back to step 6 |

No flag chooses between them: where the session is decides. A launch
that fails runs here after all (step 5 of [launch.md](launch.md)).

Done when the run holds the lock here, or goes on to launch.

## 6. Check the state

An open issue goes on to step 7.

A closed issue is not refused. Show the person its state:

- closed, with its `state_reason`;
- its branch, matching `*/<n>-*`, local or on `origin`:

  ``` bash
  git --git-dir="<root>/.bare" for-each-ref --format='%(refname:short)' \
    "refs/heads/*/<n>-*" "refs/remotes/origin/*/<n>-*"
  ```

- its pull requests, found by head branch (a merged branch may be
  deleted, so match the name, not the ref): *list prs* for the head
  `^[^/]+/<n>-`.

A closed Epic whose slices are still open is inconsistent. Say so, and
list those slices: *list children* `<n>`, keeping the `open` ones.

Then ask whether to reopen the issue and continue. Only on the
person's yes, *reopen* it.

Any other answer ends the run with the issue left closed.

Done when the issue is open, or the run has ended with it closed.

## 7. Hand on

The run stays within the issue's boundary:

- **Epic**: the run drives the Epic. Follow
  [worktree.md](worktree.md), holding `<root>`, `<provider>` and its
  provider file, `<host>`, `<code repo>`, `<issues repo>`,
  `<auto-promote>`, the Epic `<n>` and its title: it finds or creates
  the Epic branch and worktree, checks the spec, and hands on to step
  1 of [SKILL.md](SKILL.md). A run that launches stops after
  worktree.md's step 4 and goes to step 3 of [launch.md](launch.md)
  with `<branch>` and `<worktree>`: the instance it opens checks the
  spec;
- **slice**: the run handles that slice only (R19);
- **standalone**: the run handles that issue only (R20).

For a slice or a standalone issue, follow [scoped.md](scoped.md),
holding `<root>`, `<provider>` and its provider file, `<host>`,
`<code repo>`, `<issues repo>`, `<auto-promote>`, `<n>`, its title, its
kind, for a slice its parent, and whether the run launches. It checks
Gate 1 before it reaches [worktree.md](worktree.md), so no branch is
created for an issue a person has not promoted, and a run that
launches goes to [launch.md](launch.md) from there.

Done when the run continues as an Epic run, a slice run or a
standalone run, here or in its own instance.
