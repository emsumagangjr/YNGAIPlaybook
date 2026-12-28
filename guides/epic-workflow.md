# Epic Workflow: Bare Repository + Git Worktrees for Agentic Development

> Compiled by Emeterio M. Sumagang Jr. · YNGSoftware (www.yngsoftware.com)  
> Version 1.21.0 · Created 2026-09-16 · Part of [YNGAIPlaybook](../README.md)

## Purpose

This guide documents a Git workspace and integration pattern for
**agentic software development**, particularly when an Epic contains
multiple slices that can be implemented concurrently by multiple AI
coding agents.

The conceptual principle is:

> **One Epic → one branch → multiple worktrees → multiple agents**

Because Git normally prevents the same branch from being checked out in
multiple worktrees simultaneously, the practical implementation is:

> **One Epic → one Epic branch → multiple slice branches → multiple
> worktrees → multiple agents**

Each slice branch is derived from the Epic branch. Each slice branch
receives an isolated worktree and agent. Completed slices are integrated
back into the Epic branch.

The protected `main` branch receives feature changes **only by merging
completed Epic branches**. Work that belongs to no Epic (a lone fix or
chore) is the one exception; see section 16.

The complete promotion path is:

> **Agent → Slice Branch → Epic Branch → Main**

A person decides what an agent works on and how what it produces is
merged: by hand, or by a rule the person configured. Either way, people
stay in control. The two human gates are described in section 6:

> **Gate 1: a person promotes the issue, by setting its workflow state
> or by approving the plan. Gate 2: a person decides the merge, by hand or by
> config.**

Terminology used throughout: an **Epic** is a feature (a tracker card
plus an integration branch). A **slice** is one independently
deliverable outcome inside it (an issue plus a branch). A **spec** is
the versioned description of the feature. *Slice* replaces the older
word *task*, because a slice is named for the outcome it delivers, not
the step it takes.

`MR` (merge request) and `PR` (pull request) mean the same thing in this
guide; use whichever term your Git host uses (GitLab says merge request,
GitHub and Bitbucket pull request).

The guide describes the workflow by what happens to an issue or a pull
request, not by any one provider's commands. Where it shows a provider
command, it names the provider, as an example; the YNG Orchestrator's
provider files hold the real calls for each one (section 25,
*Providers*).

------------------------------------------------------------------------

## 1. Architecture Overview

A conventional Git clone combines the Git repository metadata and a
single working directory:

``` text
myproject/
├── .git/
├── src/
├── README.md
└── ...
```

With the **Bare Repository + Git Worktrees Pattern**, Git metadata is
centralized while active branches receive separate working directories:

``` text
myproject/
│
├── .bare/                       # shared Git repository
├── .shared/                     # local, untracked files shared by default
│   ├── .env
│   ├── secrets/
│   └── config/
│
├── main/                        # protected main worktree
│   ├── .env -> ../.shared/.env
│   ├── secrets/                 # real folder
│   │   └── api.key -> ../../.shared/secrets/api.key
│   └── config/                  # real folder
│       └── app.ini -> ../../.shared/config/app.ini
│
├── epic100-authentication/      # Epic integration worktree
│
├── epic100-slice101-oauth/      # Slice worktree → Agent A
│
├── epic100-slice102-permissions/  # Slice worktree → Agent B
│
└── epic100-slice103-audit/      # Slice worktree → Agent C
```

A corresponding branch hierarchy might be:

``` text
main
│
└── epic/100-authentication
      │
      ├── slice/101-oauth
      ├── slice/102-permissions
      └── slice/103-audit
```

The `.bare/` repository owns the shared Git history, objects, refs,
configuration, and worktree metadata.

The root `.shared/` directory holds local files that worktrees follow by
default. A worktree can replace an individual link with its own copy.

------------------------------------------------------------------------

## 2. Core Principles

### Epic-level ownership

An Epic represents a significant body of related work and receives its
own integration branch.

``` text
Epic
  ↓
Epic Branch
```

### Parallel slice execution

The Epic is decomposed into slices that can be assigned independently:

``` text
Epic Branch
    │
    ├── Slice A
    ├── Slice B
    └── Slice C
```

Each slice receives its own branch, worktree, and agent:

``` text
Epic Branch
    │
    ├── Slice Branch → Worktree → Agent A
    ├── Slice Branch → Worktree → Agent B
    └── Slice Branch → Worktree → Agent C
```

### Main is protected

The `main` branch is not a development workspace.

> **`main` can only receive feature changes by merging a completed Epic
> branch.**

There is deliberately no normal development path from an agent or slice
branch directly into `main`.

``` text
Agent ─────────── X ──────────► main

Slice Branch ──── X ──────────► main
```

The supported path is:

``` text
Agent
  ↓
Slice Branch
  ↓
Epic Branch
  ↓
Integration Testing / Review / CI
  ↓
main
```

------------------------------------------------------------------------

## 3. Epics, Slices and Specs

Three objects, three jobs:

| Level         | Object                          | In Git                          | Lives for       |
|---------------|---------------------------------|---------------------------------|-----------------|
| Feature       | Epic (tracker card and parent)  | Epic branch off `main`          | Target 2 weeks  |
| Unit of work  | Issue, child of the Epic        | Slice branch off the Epic branch | Hours to days   |
| Specification | Files in `docs/specs/<feature>/` | Committed on the Epic branch    | Outlives both   |

The separation is the point. When a feature is rebuilt, the issues and
the Epic survive because they describe outcomes; only the spec and the
code change. The Epic gets the tracker's parent-child link (native
sub-issues on GitHub; a `Parent:` line in each slice on GitLab and
Bitbucket), so nobody maintains a checklist by hand. The spec gets version
history, so it is diffed and reviewed alongside the code it describes.

Do not put the spec in a single umbrella issue. An umbrella issue is the
board card, the branch anchor and the spec all at once, and a rebuild
invalidates the spec written in its description.

### The spec folder

``` text
docs/specs/auth/
├── requirements.md      # what the feature must do (reviewed at Epic merge)
└── decisions.md         # dated log of options refused, one line of why each
```

Rejections belong in `decisions.md`, not in an issue. A rejection has to
outlive the code, and a slice issue is closed and its code may be
rebuilt away. If a rejection implies new work, that work becomes its own
issue.

### Two rules for writing an issue

1.  **Title the outcome, not the step.** "Users can sign in with a
    Microsoft account" survives a rebuild. "Add `OAuthService` to the
    auth module" is invalidated by one.
2.  **Do not write the spec into the issue.** The issue carries the
    acceptance criteria for its own slice and a link to the spec
    section. Everything else lives in `docs/specs/`, where it is
    versioned and reviewed with the code.

### Naming

| Item           | Branch                     | Worktree directory         | Base            |
|----------------|----------------------------|----------------------------|-----------------|
| Epic           | `epic/100-authentication`  | `epic100-authentication`   | `main`          |
| Slice          | `slice/101-oauth`          | `epic100-slice101-oauth`   | the Epic branch |
| Standalone fix | `fix/140-login-redirect`   | `fix140-login-redirect`    | `main`          |

The pattern is `epic/<n>-<name>` in `epic<n>-<name>`,
`slice/<n>-<name>` in `epic<e>-slice<n>-<name>`, and `fix/<n>-<name>`
in `fix<n>-<name>`: `<n>` is the issue's number and `<e>` the number of
the slice's Epic, its parent issue, both unpadded. A folder listing then
tells which issue each worktree is for, and which Epic a slice belongs
to. The examples in this guide use plain issue numbers, as GitHub,
GitLab and Bitbucket do.

Use the tracker's issue ID in the branch name. A tracker with keyed IDs
puts the key in as written, in the branch and the folder alike:
`epic/AUTH-100-authentication` lives in `epicAUTH-100-authentication`,
and its slice `slice/AUTH-101-oauth` in
`epicAUTH-100-sliceAUTH-101-oauth`. Where a tracker numbers Epics in a
different namespace from issues (GitLab uses `&12` for an Epic and
`#12` for an issue), the `epic/` prefix keeps the two readable at a
glance.

A worktree created under an older convention (`epic-<name>`,
`slice-<epic>-<name>`, `fix-<name>`) keeps its folder and still works:
branches and worktrees are found by branch, never by folder name, and
nothing renames or moves a worktree. The issue records its own:
when the orchestrator creates an issue's branch, it adds a
``Branch: `<branch>` `` line to the issue body, and when it dispatches
the issue to a worker, it comments with the branch and the worktree
folder (section 25).

A project that already has a branch convention may keep it, provided an
Epic branch, a slice branch and a standalone fix are distinguishable
and every slice branch is created from its Epic branch. Never give one
branch a name that is a path prefix of another: Git cannot hold both
`epic/12` and `epic/12/crm`.

------------------------------------------------------------------------

## 4. Why This Works Well for Agentic Programming

AI coding agents commonly need to inspect source code, edit files,
install dependencies, create migrations, run tests, start development
servers, inspect diffs, and commit changes.

Running multiple agents against one working directory creates
unnecessary interference. An agent can change a file while another agent
is reading or testing it.

Worktrees provide filesystem-level separation:

``` text
                                    .bare/
                              Shared Git database
                                       │
           ┌───────────────────────────┼───────────────────────────┐
           │                           │                           │
           ▼                           ▼                           ▼
epic100-slice101-oauth/  epic100-slice102-permissions/  epic100-slice103-audit/
           │                           │                           │
           ▼                           ▼                           ▼
        Agent A                     Agent B                     Agent C
```

This provides:

-   concurrent slice development;
-   isolated files and Git indexes;
-   less branch switching and stashing;
-   shared Git history without multiple full clones;
-   clear slice/agent ownership;
-   easy creation and cleanup of temporary workspaces;
-   parallel builds and tests when runtime resources are also isolated.

------------------------------------------------------------------------

## 5. The Epic as the Integration Boundary

Consider an Epic:

``` text
#100
Authentication Improvements
```

with slices:

``` text
#101    Microsoft OAuth
#102    Role permissions
#103    Authentication audit logging
```

The branch model becomes:

``` text
main
  │
  └── epic/100-authentication
          │
          ├── slice/101-oauth
          ├── slice/102-permissions
          └── slice/103-audit
```

The agent model becomes:

``` text
                  epic/100-authentication
                             │
             ┌───────────────┼───────────────┐
             │               │               │
             ▼               ▼               ▼
            #101            #102            #103
             │               │               │
             ▼               ▼               ▼
       Slice Branch    Slice Branch    Slice Branch
             │               │               │
             ▼               ▼               ▼
         Worktree          Worktree         Worktree
             │               │               │
             ▼               ▼               ▼
          Agent A           Agent B          Agent C
```

Individual slice success does not imply that the complete Epic is ready
for `main`. The Epic branch provides a controlled place for integration
testing and conflict resolution.

------------------------------------------------------------------------

## 6. The Two Gates

An agent can triage issues and an agent can write code, so the two
places a person must stand are **promotion** and **merge**. Everything
else may run unattended.

``` text
no workflow state          Inbox
        │
        ▼
workflow:needs-triage      triage fills in every field
        │
        ▼
GATE 1  a person promotes  move the card, approve the triage, or approve the plan
        │
        ├──────────────────────────┐
        ▼                          ▼
ready-for-agent            ready-for-human
an agent picks it up       a person picks it up
        │                          │
        └────────────┬─────────────┘
                     ▼
              in-progress          whole chain runs here, no MR yet
                     │
                     ▼
              in-review            MR is open, waiting for a person
                     │
                     ▼
GATE 2  a person decides the merge by hand, or by config (see below)
                     │
                     ▼
                  Closed
```

`workflow:needs-info` sits beside this flow: a question that must be
answered by a person before work can start. The issue is assigned to
whoever can answer and does not reach an agent until it is answered.

These **workflow states** have the same names on every provider:
`workflow:needs-triage`, `workflow:needs-info`,
`workflow:ready-for-agent`, `workflow:ready-for-human`,
`workflow:in-progress`, `workflow:in-review`, and `epic` for an Epic.
Where the provider has labels, each is a plain label with that name
(GitHub, GitLab). Where it has none, the issue holds its state in one
field with one value per issue: on Bitbucket, the issue's component,
named without the `workflow:` prefix, with Epics in an `epic`
milestone. An issue holds one workflow state at a time; moving it to a
new one removes the old.

### Never promoted to `ready-for-agent`

Regardless of how confident triage is, these go to `ready-for-human`:

-   schema changes to anything already in production;
-   authentication and authorisation;
-   steps only a human can perform (creating credentials, walking a
    third-party dashboard);
-   anything triage was unsure about.

**Unsure means human, always.**

### Gate 1 is a convention until something checks it

Tracker permissions are usually per action, not per state value: any
identity that can set an issue's state can set `ready-for-agent`.
"Triage never promotes" is therefore a rule in this guide, not
something the permission model enforces.

What enforces it is a provenance check at the point of dispatch. Before
creating a worktree, the dispatcher reads the issue's activity history,
confirms `ready-for-agent` was set by a human account, and refuses
to dispatch if a bot, an app or an access token set it. Each provider
records this differently (on GitHub, the issue timeline's `labeled`
event; on GitLab, its label events; on Bitbucket, its change records),
and each provider file defines the test. A bot can still set the
state, but nothing acts on it, and a bot-applied promotion becomes a visible
anomaly in the activity log instead of silently producing code. The one
other way through the check is *Gate 1 by plan approval* (below), which
leaves its own record.

### Who moves the states

Agents do not update issues. The **dispatcher** does (or the person
running the agents, if there is no dispatcher), and it is the only
writer of issue state during the work. Section 25 runs the dispatcher
as an agent: the *YNG Orchestrator*.

| Transition                      | Set by             | When                                            |
|---------------------------------|--------------------|-------------------------------------------------|
| to `needs-triage`               | triage agent       | it has filled in the other labels or fields     |
| to `ready-for-agent` / `-human` | a person           | Gate 1; or the dispatcher, at a plan the person approved (*Gate 1 by plan approval*) |
| to `in-progress`                | dispatcher         | it hands the work out, after the provenance check |
| to `in-review`                  | dispatcher         | the MR opens                                    |
| closed                          | dispatcher         | the slice MR merges into the Epic branch        |

### What `in-review` means

The MR is open and waiting for a person. Nothing else. The agent's own
review runs *before* the MR exists (see the agent slice workflow), so it
happens inside `in-progress` and gets no column of its own on the
tracker board. That is deliberate: an "agent is reviewing" column would
be empty most of the time and would show nothing anyone can act on.
With `in-review` meaning "your turn", the length of that column is the
review backlog, which is the one number on the tracker board worth
watching.

The run board of section 25 is a different thing, and it does show that
review: a slice still labelled `in-progress` carries its worker's
latest interim report, step 5 among them, as news about work in flight.
A tracker column and a row on the run board answer different questions —
whose turn it is, and where the work has got to.

### Gate 1 by plan approval

A person may also decide Gate 1 in advance, for the slices of an
Epic's plan: the dispatcher proposes the plan, the person approves it,
and that approval is the promotion. The choice to work this way lives
in the same config as *Gate 2 by policy* below, as `auto-promote: yes`.
Absent, or any value other than `yes` or `true`, it is `no`, and every
slice waits for a person's promotion as above.

What it allows:

-   each slice the approved plan routes to an agent is created at
    `ready-for-agent`, and dispatch starts in the same run;
-   on a re-plan, only the new slices the person approved are promoted;
    existing slices keep their states.

What it never allows:

-   promoting a slice on the *Never promoted to `ready-for-agent`*
    list, or one the planner was unsure about: it is created at
    `ready-for-human`. Plan approval cannot override the list;
-   promoting a standalone issue, or a slice created by hand: those
    reach an agent only through a person's promotion, whatever the config
    says;
-   outliving a switch back to `no`: a slice promoted under `yes` then
    waits for a person's promotion.

Its record, since the dispatcher sets the state through the person's
own token and the issue's history alone would read it as theirs:

-   a comment on the slice: `Promoted by plan approval (auto-promote:
    yes), <date>. Plan approved by the person in the orchestrator
    session.`;
-   a line in the Epic's run log: `<date> #<n> promoted by plan
    approval`.

The provenance check then passes a slice by either route: a person
set the last `ready-for-agent`, as above; or the config says `yes`
now, the slice is a child of the Epic being run, and the Epic's
run log has its line. The state the dispatcher set at creation never
counts as a person's, and a plan promotion is used once: a slice put
back to `ready-for-agent` later, after a dispatch or a hand-back,
needs a person's promotion. See section 25.

### Gate 2 by policy

A person may decide Gate 2 in advance for a whole kind of merge
instead of for each merge request: slice into Epic, Epic into `main`,
standalone fix into `main`. The decision lives in
`.yngaiplaybook/yngorchestratorconfig.yml` in the project root, beside
`.bare/` and outside every worktree, as `required` (a person merges)
or `auto` (the orchestrator merges once the work reports done, every check passes and
the review record holds no open decision). No branch or merge request
can change it, and every path defaults to `required`. The two gates
keep separate keys, so loosening one never loosens the other. See
section 25.

### Slice completion

A closing reference in a pull request (on GitHub and GitLab,
`Closes #431`) closes its issue only on a merge into the default
branch, and on some providers or settings not even then. A slice
merged into an Epic branch does **not** auto-close.
Left alone, every slice issue would stay open until the Epic lands and
then dozens would close at once.

So when a slice MR merges into the Epic branch, close the slice issue
explicitly with a note saying which branch it landed on. The Epic's
progress rollup then moves continuously instead of jumping at the end.

The oddity to accept: a slice reads "closed" while its code is only on
the Epic branch. The alternative is a progress figure that is wrong
until it is suddenly right.

------------------------------------------------------------------------

## 7. Initial Repository Setup

Assume the remote repository is, on GitHub for this example:

``` text
git@github.com:username/myproject.git
```

Any provider's clone URL works the same way (`git@gitlab.com:...`,
`git@bitbucket.org:...`, or your own server's).

Create the project directory and its shared local-files folder:

``` bash
mkdir myproject
cd myproject
mkdir -p .shared/secrets .shared/config
```

Create `.shared/` once, at the project root beside `.bare/`. It is a
local folder outside all worktrees, so Git does not include it in any
branch. Put the private files that worktrees should follow by default
there.

Populate it from an existing checkout or your project's approved local
configuration source. For example, if the old checkout is beside
`myproject/`:

``` bash
cp ../myproject-old/.env .shared/.env
cp -R ../myproject-old/secrets/. .shared/secrets/
cp -R ../myproject-old/config/. .shared/config/
```

Run only the copy commands for paths your project actually has. For a
new project, create `.shared/.env` from its provided example file and
enter the local values; populate `secrets/` and `config/` in the same
way if needed. Do not put real credentials in a tracked example file.
Populate each item before linking it into worktrees. Later edits to a
shared item appear in every worktree that still follows its link.

Clone the remote as a bare repository:

``` bash
git clone --bare git@github.com:username/myproject.git .bare
```

Configure normal remote-tracking branch fetching:

``` bash
git --git-dir=.bare config remote.origin.fetch \
    "+refs/heads/*:refs/remotes/origin/*"

git --git-dir=.bare fetch origin
```

The initial structure, before creating any worktrees, is:

``` text
myproject/
├── .bare/
└── .shared/
    ├── .env                     # add your local values
    ├── secrets/
    └── config/
```

Keep `.shared/` outside every worktree and out of version control. Give
it access permissions appropriate for the secrets it contains; do not
commit or push those files.

------------------------------------------------------------------------

## 8. Create the Main Worktree

If the primary branch is `main`:

``` bash
git --git-dir=.bare worktree add main main
```

Result:

``` text
myproject/
├── .bare/
├── .shared/
└── main/
```

The `main/` worktree should remain clean and protected from normal
feature development.

Repository branch protection should also reject direct pushes to `main`
where possible.

------------------------------------------------------------------------

## 9. Create an Epic Branch and Worktree

For:

``` text
Epic: #100
Authentication Improvements
```

create an Epic branch from `main`:

``` bash
git --git-dir=.bare worktree add \
    -b epic/100-authentication \
    epic100-authentication \
    main
```

Result:

``` text
myproject/
├── .bare/
├── main/
└── epic100-authentication/
```

The Epic worktree is the integration workspace for all slices belonging
to the Epic.

------------------------------------------------------------------------

## 10. Create Slice Worktrees for Multiple Agents

Create Agent A's slice:

``` bash
git --git-dir=.bare worktree add \
    -b slice/101-oauth \
    epic100-slice101-oauth \
    epic/100-authentication
```

Create Agent B's slice:

``` bash
git --git-dir=.bare worktree add \
    -b slice/102-permissions \
    epic100-slice102-permissions \
    epic/100-authentication
```

Create Agent C's slice:

``` bash
git --git-dir=.bare worktree add \
    -b slice/103-audit \
    epic100-slice103-audit \
    epic/100-authentication
```

Result:

``` text
myproject/
├── .bare/
├── main/
├── epic100-authentication/
├── epic100-slice101-oauth/
├── epic100-slice102-permissions/
└── epic100-slice103-audit/
```

Each agent now has an independent working directory. Each slice folder
names its Epic and its own issue, so the listing shows which Epic every
slice belongs to (naming in section 3).

------------------------------------------------------------------------

## 11. Git Constraint: Why Slice Branches Are Necessary

The conceptual model is:

> **One Epic → one branch → multiple worktrees → multiple agents**

However, Git normally prevents one branch from being checked out in
several worktrees simultaneously.

Therefore, do not attempt:

``` text
agent-a/ → epic/100
agent-b/ → epic/100
agent-c/ → epic/100
```

Instead, derive slice branches from the Epic:

``` text
epic/100
    │
    ├── slice/101 → agent-a/
    ├── slice/102 → agent-b/
    └── slice/103 → agent-c/
```

This also gives each agent an explicit unit of ownership and a clean
commit history.

------------------------------------------------------------------------

## 12. Agent Slice Workflow

An agent works only inside its assigned slice worktree.

For example:

``` bash
cd epic100-slice101-oauth

git status

# Agent edits, builds and tests.

git diff
git add .
git commit -m "#101 Add Microsoft OAuth"
git push -u origin slice/101-oauth
```

An agent starts only work that has passed Gate 1 (`ready-for-agent`).
Agents never merge; they push the slice branch and open the MR.

### The chain an agent runs

Every slice that produces code runs the same chain inside
`in-progress`, before any MR exists:

``` text
optional lead-in ──► implement ──► code-review ──► push, open MR
                          ▲              │
                          └──────────────┘
                          fixes what it can fix
```

-   **Lead-in (optional):** what must happen before writing code, such as
    diagnosing a bug or settling an interface. Set it only when the slice
    needs something other than its default: a bug defaults to *diagnose*
    first, a refactor to *design the seam* first, and a feature, test,
    docs change or chore goes straight to *implement*. A label that can
    be derived most of the time and is applied every time is bookkeeping
    that gets abandoned within a week; applied as an override it stays
    meaningful.
-   **Implement:** writes the test first, then the code.
-   **Code review:** always runs last, on every change, against the
    project's written standards.

### What review does with what it finds

The filter is whether a person's input changes the outcome.

| Finding                                     | Where it goes                                     |
|---------------------------------------------|---------------------------------------------------|
| Critical, unprefixed, most nits             | Fixed by the agent before the MR opens            |
| Needs a decision rather than a fix          | The MR's **review record**, phrased as the open question |
| Optional / worth keeping                    | A new issue, referenced from the review record    |
| FYI                                         | The review record, one line                       |

Nobody should be asked to review a problem the reviewer already knew how
to solve. A review record listing everything the agent considered is as
useless as one that says "LGTM".

------------------------------------------------------------------------

## 13. Integrating Slices into the Epic

Every slice reaches the Epic branch through a **merge request into the
Epic branch** (Gate 2), merged by a person or, where the project's
config says `auto`, by the orchestrator (section 25). The MR itself is
not optional: it is where the review record is read and where CI runs.

After #101's MR is approved and merged:

``` bash
# Refresh the Epic worktree; the merge itself happened on the host.
cd epic100-authentication
git pull
```

Then close the slice issue with a note saying it landed on
`epic/100-authentication` (see *Slice completion* in the Gates
section), and repeat for the remaining slices.

A person working alone, with no agent involved, may merge locally
instead:

``` bash
cd epic100-authentication
git merge slice/101-oauth
```

Agents never do this.

The Epic branch becomes the combined implementation:

``` text
main
  │
  └── epic/100
          │
          ├── #101 ✓
          ├── #102 ✓
          └── #103 ✓
```

------------------------------------------------------------------------

## 14. Main Branch Protection and Integration Rule

The `main` branch is the stable integration boundary.

The core rule is:

> **`main` can only be edited through the merge of a completed Epic
> branch** (or, for work that belongs to no Epic, a reviewed standalone
> fix; see *Standalone Fixes*).

Normal feature development must not occur directly in `main`.

The complete flow is:

``` text
Slice A ──► Slice Branch ──┐
                           │
Slice B ──► Slice Branch ──┼──► Epic Branch ──► main
                           │
Slice C ──► Slice Branch ──┘
```

The three levels have distinct responsibilities:

``` text
MAIN
│
│  Stable / protected
│  Epic merges only
│
└── EPIC BRANCH
      │
      │  Integration boundary
      │
      ├── SLICE BRANCH → WORKTREE → AGENT A
      ├── SLICE BRANCH → WORKTREE → AGENT B
      └── SLICE BRANCH → WORKTREE → AGENT C
```

### Rules

1.  Agents never implement features directly on `main`.
2.  Developers do not use `main` as a feature-development workspace.
3.  Every body of feature work belongs to an Epic. Work that belongs to
    no Epic follows *Standalone Fixes*.
4.  Every Epic receives an Epic branch derived from `main`.
5.  Slices receive slice branches derived from the Epic branch.
6.  Each concurrently active slice receives its own worktree.
7.  Each worktree is owned by one slice/agent at a time.
8.  Completed slice branches merge into the Epic branch, not `main`,
    through a merge request that a person merges, or that the
    orchestrator merges on a path a person set to `auto`.
9.  Integration testing is performed against the combined Epic branch.
10. Only a completed, reviewed, and validated Epic branch may merge into
    `main`.
11. Repository protection should reject direct pushes to `main`.
12. Agents never promote an issue to `ready-for-agent` on their own: the
    orchestrator sets it only on the slices of a plan a person approved,
    with `auto-promote: yes`. An agent merges only as the orchestrator,
    on a path a person set to `auto`.
13. The spec lives on the Epic branch and is updated in the same change
    as the code it describes.

This creates a controlled promotion path:

> **Agent → Slice Branch → Epic Branch → Main**

------------------------------------------------------------------------

## 15. Completing an Epic

After all required slices have been integrated:

``` text
slice/101 ─┐
slice/102 ─┼──► epic/100 ──► main
slice/103 ─┘
```

Before the Epic is merged into `main`, run the appropriate Epic-level:

-   integration tests;
-   regression tests;
-   code review;
-   security checks;
-   database migration validation;
-   CI pipeline;
-   acceptance checks.

The Epic branch then goes to `main` as **one merge request**, reviewed
**at the spec level** against `requirements.md` rather than line by line
(each slice was already reviewed in its own MR), with a drift check
against `decisions.md` to confirm nothing refused there was built
anyway. The Epic closes on merge.

The technical checks above are what make a spec-level review safe: the
reviewer is trusting that the combined branch works, so the combined
branch must be tested as a whole.

This gives two levels of validation:

``` text
Slice-level testing
        ↓
Slice integration
        ↓
Epic branch
        ↓
Epic-level integration testing
        ↓
Review / CI
        ↓
main
```

------------------------------------------------------------------------

## 16. Standalone Fixes (Work With No Epic)

Not everything belongs to a feature. A lone fix or chore with no Epic
parent branches from `main`, is worked in its own worktree, and merges
into `main` on its own:

``` bash
git --git-dir=.bare worktree add \
    -b fix/140-login-redirect \
    fix140-login-redirect \
    main
```

It runs the same chain (lead-in, implement, code-review), opens an MR
into `main`, and is merged under Gate 2: by a person, or by config
(`fix-to-main`, section 25). Nothing about it
bypasses review; it only skips the Epic level.

Deciding where a bug goes:

-   The bug is in the feature's own code: an issue, child of that Epic,
    fixed as a slice on the Epic branch.
-   The bug is in something the feature merely touches: a standalone
    issue with no Epic parent, fixed from `main`.

The "no path from a slice branch to `main`" rule in this guide is about
feature work. A standalone fix is not a slice.

------------------------------------------------------------------------

## 17. Epic Lifetime and Staying Current

### Keep an Epic short

Keep the Epic branch under roughly **two weeks** from the day it is cut
from `main` to the day it merges. Drift from `main` scales with how long
the branch lives, not with how much is on it. If an Epic cannot merge
inside two weeks, it is two Epics: split it at an outcome boundary.

### Stay current

-   Merge `main` into the Epic branch whenever `main` moves, and always
    before opening the Epic MR. Merge rather than rebase: the Epic
    branch is shared, and rewriting its history breaks every slice
    derived from it.
-   Bring each slice up to date from the Epic branch before opening its
    MR, so the MR shows only the slice's own change.

### Record the Epic on each branch

Tooling that runs inside a worktree (intake, dispatch, sync scripts)
needs to know which Epic the worktree belongs to, so that new issues are
parented to it at creation instead of arriving unparented in the inbox.
Most feedback that arrives while a feature is being built is about that
feature, so parenting it at creation is far cheaper than triaging it
later.

Store the Epic key against the **branch**, in the shared config:

``` bash
# Once per new slice or Epic branch, from myproject/.
git --git-dir=.bare config branch.slice/101-oauth.epicid 100
git --git-dir=.bare config branch.epic/100-authentication.epicid 100

# Read it from inside any worktree.
git config --get "branch.$(git branch --show-current).epicid"
```

Do **not** use `git config --local <key> <value>` for this. In a bare
repository with worktrees, `--local` writes to the shared
`.bare/config`, so every worktree reads the same value and concurrent
Epics overwrite each other. The per-worktree alternative
(`extensions.worktreeConfig` with `git config --worktree`) does not work
in this layout either: a linked worktree then inherits
`core.bare = true` from `.bare/config` and Git refuses to run work-tree
commands in it. A branch-scoped key avoids both problems, and
`git branch -d` removes it along with the branch.

------------------------------------------------------------------------

## 18. Multiple Epics Can Run Concurrently

The same model supports several independent Epics:

``` text
                       PROTECTED
                          MAIN
                           ▲
                           │
                     Epic merges
                           │
              ┌────────────┴────────────┐
              │                         │
          EPIC A                     EPIC B
              ▲                         ▲
        ┌─────┼─────┐             ┌─────┼─────┐
        │     │     │             │     │     │
       T1    T2    T3            T1    T2    T3
        ▲     ▲     ▲             ▲     ▲     ▲
        │     │     │             │     │     │
       A1    A2    A3            A4    A5    A6
```

Each Epic acts as an independent integration boundary while `main`
remains protected from partial implementations.

------------------------------------------------------------------------

## 19. Environment Isolation

Git worktrees isolate source files and Git indexes, but they do not
automatically isolate runtime resources.

Each active agent may need independent:

-   `.env` values when its branch opts out of the shared defaults;
-   Python virtual environment;
-   database or database schema;
-   development server port;
-   Docker Compose project;
-   Redis namespace or instance;
-   Celery queue;
-   temporary directories;
-   test artifacts.

For example:

``` text
epic100-authentication/          → port 8000
epic100-slice101-oauth/          → port 8001
epic100-slice102-permissions/    → port 8002
epic100-slice103-audit/          → port 8003
```

For Django projects, database migrations require particular care when
several agents create migrations concurrently.

### Where "just rebuild it" stops being cheap

Before a feature's schema first reaches production, regenerate freely:
the code is disposable, and a per-branch review database absorbs the
churn. After it, every schema change is **expand, migrate, contract**,
with the production check recorded. This is also why schema changes to
anything already in production never go to an agent unattended (see
*Never promoted to `ready-for-agent`*). Know in advance which iteration
is the last cheap one.

For Docker Compose, assign a unique project name per worktree so
containers, networks, and volumes do not collide.

### Shared private files with a per-worktree opt out

The project root's `.shared/` folder is the default source for local
`.env`, `secrets/`, and `config/`. Link each item into a new worktree
after `git worktree add`.

**On Windows, use `yngshared.ps1`.** Copy [yngshared.ps1](../scripts/yngshared.ps1)
into the project root beside `.bare/` and `.shared/`, then run it from
there. It handles every file in `.shared/` and its subfolders (not just
the three above): each file gets its own relative symlink, and the
matching folders in the worktree are created as real folders. Empty
folders are ignored. It never overwrites real files without `-Force`,
backs up each file it replaces, and never replaces a folder (a real
folder where a file should go is left alone with a warning):

``` powershell
.\yngshared.ps1 -link main epic100-authentication -WhatIf          # preview
.\yngshared.ps1 -link main epic100-authentication                  # symlink shared files
.\yngshared.ps1 -link -All                                         # every worktree
.\yngshared.ps1 -copy epic100-slice101-oauth -Name .env            # opt out: own .env
.\yngshared.ps1 -copy epic100-slice101-oauth -Name config\app.ini  # nested file
.\yngshared.ps1 -unlink epic100-slice101-oauth                     # links -> independent copies
```

`-Name` takes files only, as paths relative to `.shared/`; a folder name
is an error, so name each file in it. Symlinks on Windows need Developer
Mode or an elevated shell. Run
`Get-Help .\yngshared.ps1 -Full` for requirements, all switches, and the
exact behavior for each existing-file case.

**On macOS/Linux, use `yngshared.sh`.** Copy [yngshared.sh](../scripts/yngshared.sh)
into the project root, `chmod +x yngshared.sh`, and use the same actions
with double-dash options (`./yngshared.sh -h` for full help). It behaves
the same as the Windows script, including per-file links and
`--name config/app.ini`:

``` bash
./yngshared.sh --link main epic100-authentication --what-if   # preview
./yngshared.sh --link main epic100-authentication             # symlink shared items
./yngshared.sh --link --all                                   # every worktree
./yngshared.sh --copy epic100-slice101-oauth --name .env      # opt out: own .env
./yngshared.sh --unlink epic100-slice101-oauth                # links -> independent copies
```

To see what the script does, or without it, the equivalent manual
loop from `myproject/` is:

``` bash
# Run for each new worktree; replace main with its directory name.
# Each file in .shared/ (including nested ones) gets its own relative
# link; folders are created as real folders, never linked as a whole.
wt=main
(cd .shared && find . -type f | sed 's|^\./||') | while IFS= read -r rel; do
    if [ -e "$wt/$rel" ] || [ -L "$wt/$rel" ]; then continue; fi
    mkdir -p "$wt/$(dirname "$rel")"
    depth=$(printf '%s' "$wt/$rel" | awk -F/ '{print NF-1}')
    up=$(printf '../%.0s' $(seq "$depth"))
    ln -s "${up}.shared/$rel" "$wt/$rel"
done
```

Repeat for `epic100-authentication` and each slice worktree, or put
this loop in the worktree creation script. Existing files are left alone. If a tracked
file already occupies one of these paths, keep it tracked and choose a
different local path for the shared data.

Do not link a whole folder such as `main/secrets -> ../.shared/secrets`.
Anything the scripts (or you) then write beneath it lands inside
`.shared/`. If a worktree still has such a folder link from an older
version, `yngshared` warns and skips every file beneath it, even with
`-Force`. Remove the folder link (`rm main/secrets` with no trailing
slash, or `cmd /c rmdir main\secrets` on Windows; never `rm -r` or
`Remove-Item -Recurse`), then run the script again.

By default, every linked worktree reads the same underlying files. A
change through one link is visible in all linked worktrees. To opt a
branch out for one item, use `yngshared.ps1 -copy <worktree> -Name <item>`
(Windows) or `./yngshared.sh --copy <worktree> --name <item>`
(macOS/Linux), or replace that worktree's link with a local copy manually:

``` bash
# From myproject/: give the OAuth slice its own .env.
test -L epic100-slice101-oauth/.env
cp -L epic100-slice101-oauth/.env epic100-slice101-oauth/.env.local-copy
unlink epic100-slice101-oauth/.env
mv epic100-slice101-oauth/.env.local-copy epic100-slice101-oauth/.env
```

The OAuth slice now has independent `.env` values; the file links in its
`secrets/` and `config/` folders still follow `.shared/`. The same
approach works for a nested file, one file at a time. To opt out when
creating a worktree, simply omit the selected link and create a local
file at that path.
Only unlink a path after confirming it is a symbolic link; deleting or
editing the shared target affects every branch that follows it.

Ensure the relevant paths are ignored in every branch's `.gitignore`
or a local Git excludes file. Directory patterns with a trailing slash
do not ignore symbolic links, so use patterns that match both the link
and an independent directory:

``` gitignore
/.env
/secrets
/config
```

Add only entries that are genuinely private and untracked in the
project. For example, do not ignore a tracked application `config/`
directory; share a specific local file within it instead. Verify with
`git status --short` that neither the links nor local copies appear as
untracked files before committing. Each worktree keeps its own
dependencies, build outputs, and runtime resources.

------------------------------------------------------------------------

## 20. Agent Safety Rules

A coding agent operating under this architecture should:

1.  Work only inside its assigned slice worktree, with one exception:
    the **progress channel** the dispatcher opened for it and named to
    it in its own prompt, which it appends its interim reports to (see
    section 25, *Run board*). That one file sits outside every
    worktree; nothing else outside the worktree is the agent's to
    write.
2.  Stay on its assigned slice branch unless explicitly instructed
    otherwise.
3.  Treat the Epic branch as an integration branch.
4.  Never modify another agent's worktree.
5.  Never manually modify `.bare/`.
6.  Never implement feature work directly on `main`.
7.  Never merge a slice branch directly into `main`.
8.  Check `git status` before starting work.
9.  Inspect `git diff` before committing.
10. Run relevant tests before marking a slice complete.
11. Keep commits scoped to the assigned slice.
12. Push the slice branch and open a merge request into the Epic
    branch for review/integration.
13. Coordinate changes affecting shared architecture, dependencies,
    schemas, or common configuration.
14. Treat databases, ports, containers, queues, and caches as separate
    isolation concerns.
15. Follow the project's existing specifications, agent instructions,
    review requirements, and commit conventions.
16. Start only work a person has promoted to `ready-for-agent`, and stop
    and hand back anything that turns out to need a human (see *Never
    promoted to `ready-for-agent`*). Unsure means human.
17. Never merge a merge request, and never change an issue's workflow
    state. The dispatcher (or the person running you) does that.
18. Run code review on your own change and fix what is fixable before
    opening the merge request; put only open decisions in the review
    record.
19. Update the spec on the Epic branch in the same change as the code it
    describes, and never write spec content into an issue.
20. Change `.bare/` only through Git commands (`worktree add`,
    `branch`, `config`), never by editing its files.

------------------------------------------------------------------------

## 21. Integration Conflicts Still Exist

Worktrees eliminate filesystem collisions, but they do not eliminate
normal integration conflicts.

For example, Agent A and Agent B may independently modify:

``` text
settings.py
```

Their workspaces remain isolated while they develop.

However, merging both slice branches into the Epic may produce a Git
conflict.

Worktrees solve:

``` text
workspace collision
```

They do not automatically solve:

``` text
merge conflicts
slice dependency conflicts
architectural conflicts
database migration conflicts
integration failures
semantic conflicts
```

Good Epic decomposition, slice boundaries, interfaces, and communication
remain important.

------------------------------------------------------------------------

## 22. Cleanup

After a slice is merged into the Epic:

``` bash
git --git-dir=.bare worktree remove epic100-slice101-oauth
```

Delete its local slice branch when appropriate:

``` bash
git --git-dir=.bare branch -d slice/101-oauth
```

After the completed Epic is merged into `main`:

``` bash
git --git-dir=.bare worktree remove epic100-authentication
```

Then remove the local Epic branch:

``` bash
git --git-dir=.bare branch -d epic/100-authentication
```

If a worktree directory was manually deleted, prune stale metadata:

``` bash
git --git-dir=.bare worktree prune
```

------------------------------------------------------------------------

## 23. Listing Active Worktrees

Use:

``` bash
git --git-dir=.bare worktree list
```

Example:

``` text
/path/myproject/.bare                          (bare)
/path/myproject/main                           abc1234 [main]
/path/myproject/epic100-authentication         def5678 [epic/100-authentication]
/path/myproject/epic100-slice101-oauth         123abcd [slice/101-oauth]
/path/myproject/epic100-slice102-permissions   456efgh [slice/102-permissions]
```

This is useful for both developers and agent orchestrators because it
provides a view of active local workspaces and branch ownership.

------------------------------------------------------------------------

## 24. Quick Reference

### Create repository

``` bash
git clone --bare <repository-url> .bare

git --git-dir=.bare config remote.origin.fetch \
    "+refs/heads/*:refs/remotes/origin/*"

git --git-dir=.bare fetch origin
```

### Create main worktree

``` bash
git --git-dir=.bare worktree add main main
```

### Create Epic

``` bash
git --git-dir=.bare worktree add \
    -b epic/100-authentication \
    epic100-authentication \
    main
```

### Create agent slice

``` bash
git --git-dir=.bare worktree add \
    -b slice/101-oauth \
    epic100-slice101-oauth \
    epic/100-authentication

# Record the Epic on the branch (never `git config --local`).
git --git-dir=.bare config branch.slice/101-oauth.epicid 100
```

### Create standalone fix (no Epic)

``` bash
git --git-dir=.bare worktree add \
    -b fix/140-login-redirect \
    fix140-login-redirect \
    main
```

### List active worktrees

``` bash
git --git-dir=.bare worktree list
```

### Commit agent work

``` bash
cd epic100-slice101-oauth

git status
git diff
git add .
git commit -m "#101 Add Microsoft OAuth"
git push -u origin slice/101-oauth
```

### Integrate slice into Epic

Default: open a merge request from the slice branch into the Epic
branch, have a person merge it, then close the slice issue with a note
naming the Epic branch. Refresh the Epic worktree afterwards:

``` bash
cd ../epic100-authentication
git pull
```

A person working alone, with no agent involved, may merge locally:

``` bash
cd ../epic100-authentication
git merge slice/101-oauth
```

### Remove completed slice

``` bash
git --git-dir=.bare worktree remove epic100-slice101-oauth
git --git-dir=.bare branch -d slice/101-oauth
```

### Remove completed Epic after merge to main

``` bash
git --git-dir=.bare worktree remove epic100-authentication
git --git-dir=.bare branch -d epic/100-authentication
```

### Prune stale metadata

``` bash
git --git-dir=.bare worktree prune
```

------------------------------------------------------------------------

## 25. Running the Dispatcher as the YNG Orchestrator

The dispatcher in section 6 can itself be an agent. The playbook ships
it as the **YNG Orchestrator** skill (`/yngorchestrator`), with the
**slice worker** agent it hands slices to:

``` text
skills/yngorchestrator/SKILL.md     the orchestrator: role, run log and lock, steps
skills/yngorchestrator/locate.md    find the root; check the issue and tell its kind; continue; run here or launch
skills/yngorchestrator/launch.md    open the run's own instance: Herdr app space, herdr workspace or terminal window
skills/yngorchestrator/worktree.md  find or create the issue's branch and worktree
skills/yngorchestrator/scoped.md    run one slice or standalone issue to its hand-back
skills/yngorchestrator/plan.md      cut the Epic into slices; create issues
skills/yngorchestrator/dispatch.md  Gate 1 check, worktree, launch a worker
skills/yngorchestrator/track.md     act on reports; close merged slices
skills/yngorchestrator/merge.md     apply the project's merge rule to a PR
skills/yngorchestrator/board.md     write the run board at every run-log event: gather, rank, render, open
skills/yngorchestrator/web/template.html  one run log's run board: its markup and style
skills/yngorchestrator/report.md    the completion report every worker ends with, and the interim reports it sends while it works
skills/yngorchestrator/providers/README.md  the operations every provider implements; adding a provider
skills/yngorchestrator/providers/<provider>.md  one provider's commands: github.md, gitlab.md, bitbucket.md
agents/slice-worker.md              the worker: one slice, worktree to PR
templates/yngorchestratorconfig.yml the project's config: provider and host, issues repo, auto-promote: no, merge rules at all-required
templates/yngaiplaybookreadme.md    the README of the project's .yngaiplaybook/ folder
```

You start the orchestrator anywhere in the project: its root, any
worktree, or any folder below one. It finds the root and names every
target by absolute path. Each run then works in its own agent
instance, in the issue's own worktree: started anywhere else, it finds
or creates that worktree, opens a new instance there (a Herdr app space, a herdr
workspace, or a new terminal window; see *Launcher* below) with
`/yngorchestrator <n>` already sent, and the session you started in
ends. Started in the issue's own worktree, it runs right there. The
orchestrator is the main session of that instance. Workers run as subagents, one per slice, each in the
slice worktree the orchestrator created for it (section 10). A worker's last
message is its **completion report**, so it reaches the orchestrator
with no extra channel:

``` text
             Orchestrator (main session, the dispatcher)
       plan ─► check Gate 1 ─► dispatch ─► track ─► hand back
                                  │           ▲
                 ┌────────────────┼───────────┼───────┐
                 ▼                ▼           │       ▼
              Worker A         Worker B    reports  Worker C
           slice worktree   slice worktree        slice worktree
```

It keeps to both gates:

-   **Gate 1.** It creates slice issues at `workflow:needs-triage` and
    dispatches only issues a person moved to `workflow:ready-for-agent`,
    checking with *provenance* who set that state. With
    `auto-promote: yes`, the person's approval of the plan promotes its
    agent slices instead, with a record on each (see *Auto-promote*
    below).
-   **Gate 2.** Workers open pull requests; the orchestrator moves their
    issues to `workflow:in-review` and applies the merge rule for the path (see
    *Merge rules* below). On `required` it tells the person; after a
    merge, by either, it closes the slice issue and removes the
    worktree, or leaves that to a later run when its own instance sits
    in it (see *Run* below).

It is **standalone**: nothing of it is committed to the project. Its
files sit in the project root, beside `.bare/` and outside every
worktree. The playbook's own files for the project, the config and the
run logs and locks, live in `.yngaiplaybook/`:

``` text
myproject/
├── .bare/
├── .shared/
│   └── .claude/                 # linked into worktrees by yngshared
│       ├── skills/yngorchestrator/
│       └── agents/slice-worker.md
├── .claude/                     # linked from .shared/.claude/, for a session at the root
├── .yngaiplaybook/              # the playbook's files, never committed
│   ├── README.md                # the folder explained, written by yngorch
│   ├── yngorchestratorconfig.yml # provider, issues repo, auto-promote, merge rules
│   ├── yngorchestratorconfig.yml.bak # the config before a reinstall added to it
│   ├── yngboard-100.html        # Epic #100's run board, rewritten at every run-log event
│   └── yngorchestratorruns/
│       ├── 100.md               # run log for Epic #100
│       └── 100.lock             # held while a run on Epic #100 writes
├── main/
└── epic100-authentication/
```

The run log lets an interrupted run resume where it stopped, and
outlives the Epic worktree. A run on a slice appends to its Epic's
log; a run on a standalone issue keeps its own. The lock keeps one
writer of issue state at a time: a run creates it only when absent,
deletes it when it ends, and stops when it finds one, showing what it
holds. A lock left by a crashed run is yours to delete.

Every item in `.yngaiplaybook/` is named `<tool><purpose>`, with no
separator, so tools sharing the folder cannot collide; a later playbook
feature that keeps files in the root puts them there the same way. The
folder's `README.md`, which `yngorch` rewrites on every install from
[templates/yngaiplaybookreadme.md](../templates/yngaiplaybookreadme.md),
says what each file is for, who owns it, and how to change it.

### Providers

The orchestrator and its worker work with the project's git provider
through the provider's own tool. Supported:

| Provider  | Hosting                              | Tool |
|-----------|--------------------------------------|------|
| GitHub    | github.com, GitHub Enterprise Server | `gh`, logged in to the host |
| GitLab    | gitlab.com, GitLab self-managed      | `glab`, logged in to the host, and `jq` |
| Bitbucket | bitbucket.org (Cloud only)           | its REST API with `curl` and `jq`, an API token in two environment variables |

**Planned:** Azure DevOps, Bitbucket Data Center, Jira as an issue
tracker, Gitea/Forgejo, and an issues repo on a different provider
from the code. More providers will follow, each behind the same seam.
[INSTALL.md](../INSTALL.md) has each provider's setup.

The config names the provider with two top-level keys:

``` yaml
provider: gitlab        # github | gitlab | bitbucket; absent: github
host: gitlab.com        # the provider's host; absent: its cloud host
```

The installer works them out (from `origin`'s host, or from which tool
is logged in to a self-hosted one), and writes each only when it has
no value yet. The orchestrator reads both fresh at the start of every
run and loads the one provider file for that provider; a provider with
no file stops the run before the lock.

The steps never call a provider directly. They name **operations**,
and the provider file turns each into its provider's commands:

| Operation      | What it does |
|----------------|--------------|
| read issue     | an issue's title, body, open or closed, and workflow state |
| set state      | move the issue to one workflow state, removing the old |
| mark epic      | mark an issue as an Epic, or test whether it is one |
| list children  | the slices of an Epic |
| read parent    | the Epic of a slice |
| link child     | attach a slice to its Epic |
| provenance     | who set `ready-for-agent`, and whether that was a person (Gate 1) |
| comment        | comment on an issue or a pull request |
| close / reopen | close or reopen an issue |
| create issue   | create an issue at a workflow state |
| edit body      | replace an issue's body (its `Branch:` line) |
| create pr      | open a pull request from a branch into a base |
| pr status      | a pull request's state, head, base, mergeable, and checks |
| list prs       | pull requests by head branch, in any state |
| merge pr       | merge with a merge commit and delete the head branch |
| create repo    | a new private repository with a first commit on `main` |
| setup states   | create the workflow states and `epic` on the issues repo |

Their inputs and outputs are the same on every provider, so a run
reads the same on each. Where providers differ, the file says how:
an Epic's slices are native sub-issues on GitHub and a `Parent: #<n>`
line in the slice's body on GitLab and Bitbucket; the workflow states
are labels on GitHub and GitLab and components on Bitbucket. Adding a
provider is one file that implements every operation, the installer's
detection and checks for it, and one end-to-end smoke run in a sandbox repository
([providers/README.md](../skills/yngorchestrator/providers/README.md),
*Adding a provider*).

### Auto-promote

`.yngaiplaybook/yngorchestratorconfig.yml` in the project root records
the person's Gate 1 decision in advance, as one top-level key:

``` yaml
auto-promote: no   # yes | no
```

-   `no`: the person promotes each slice by moving it to `ready-for-agent`, after planning.
    This is the default for a missing file, a missing key, or any value
    other than `yes` or `true` (any case).
-   `yes`: approving an Epic's plan promotes the slices it routes to an
    agent, and the run goes straight on to dispatch them. The run still
    stops for the person: to approve the plan, for slices only a person
    may do, for open review decisions, for merges they keep, and for a
    slice that failed twice.

What plan approval allows, what it never allows, and the record it
leaves are in section 6, *Gate 1 by plan approval*. The orchestrator
reads the key fresh at the start of every run; `yngorch` adds it, at
`no`, when the file lacks it, and never changes it. A hands-off
Epic is `auto-promote: yes` with `slice-to-epic: auto`, and
`epic-to-main` stays as you set it. The
[config template](../templates/yngorchestratorconfig.yml) documents
every key, with both setups as worked examples.

### Merge rules

The same file records the person's Gate 2 decision per merge path:

``` yaml
merge:
  slice-to-epic: required   # required | auto
  epic-to-main: required
  fix-to-main: required
```

-   `required`: a person merges. This is the default for a missing file,
    a missing key, or any value other than `auto`.
-   `auto`: the orchestrator merges, with a merge commit, when the
    worker reported `done` (for an Epic, every slice is closed), the
    pull request is mergeable, every check passed, and the review record
    holds no open decision. When any of these fails, it comments which
    one on the pull request and leaves it to the person.

The file belongs to no branch, so no branch or merge request can grant
itself `auto`; the orchestrator reads it fresh at every merge, so an
edit applies at once. A common start is `slice-to-epic: auto` with the other two
`required`. This is what lets the orchestrator carry the Epic on its
own: each slice it merges closes, which unblocks the slices that depend
on it, so it keeps dispatching instead of stopping at every slice to
wait for a person. Every change to `main` still passes a person.

`fix-to-main` applies to a standalone issue's pull request into
`main`, which the orchestrator's worker opens from a `fix/` branch
(see *Run* below).

### Issues repo

A project may keep its issues in a separate repository, its
**issues repo**, on the same provider and host, while code, branches
and pull requests stay in `origin`'s repository, its **code repo**. An
issues repo on a different provider from the code is planned, not
supported. Use one when the issues
belong apart from the code: a public tracker for a private codebase,
issues that people without access to the code must reach, or a code
repo with its issues turned off. A project has one issues repo; one
issues repo serving several code repos is not supported.

The same config file names it with a top-level key:

``` yaml
issues: acme/tracker   # the provider's path; absent or empty: origin's repo
merge:
  ...
```

The value is the provider's path: `<owner>/<repo>` on GitHub,
`<workspace>/<repo>` on Bitbucket, `<group>[/<subgroup>...]/<project>`
on GitLab. Absent, empty, or naming the code repo itself, the issues
repo is the code repo, and the project works as before. The
orchestrator reads the key fresh at the start of every run; a value
not in the provider's path form stops the run before it takes the
lock. The key is yours: the installer writes it only when it has no
value yet (see *Install* below).

In a run, every issue operation (*read issue*, *set state*, *mark
epic*, *list children*, *read parent*, *link child*, *provenance*,
*comment* on an issue, *close / reopen*, *create issue*, *edit body*)
targets the issues repo, and everything on code (fetching, branches,
worktrees, *create pr*, *pr status*, *list prs*, *merge pr*) targets
the code repo. Every call names its repository and host, never
leaving either to a tool's default (on GitHub, for example, `gh` with
`-R <owner>/<repo>` and `GH_HOST`). Issue numbers, run logs and branch
names (`slice/<n>-<name>`) are the issues repo's.

From the code repo's side, an issue is always named by its **full
reference**, the provider's path then `#<n>` (`acme/tracker#42`), so a
link never lands on the code repo's own `#<n>`. This holds with or
without the `issues:` key:

-   the worker's dispatch prompt, commits and pull requests name the
    issue as `acme/tracker#42`;
-   a slice's pull request into the Epic says `Implements
    acme/tracker#42`; the orchestrator closes the slice after its
    merge, as before, since a closing reference acts only on the
    default branch;
-   a fix pull request, and the Epic's pull request into `main`, name
    the issue with the provider's closing reference (`Closes
    acme/tracker#42` on GitHub and GitLab; `Closes #42` on Bitbucket,
    which closes only an issue in the same repository), so merging
    into `main` closes it. Where the provider does not close it (a
    Bitbucket issues repo apart from the code, or a GitLab project with
    auto-close turned off), the orchestrator closes it after the merge
    and logs it;
-   a URL given to `/yngorchestrator` must name the issues repo; a URL
    naming any other repository, the code repo included, stops the
    run.

### Install

[INSTALL.md](../INSTALL.md) has the whole path, by hand or by asking
your agent: prerequisites, setting up the layout, and the first Epic.
The install itself is one command, from anywhere inside the project (its root or any
worktree), using your clone of YNGAIPlaybook:

``` powershell
C:\path\to\YNGAIPlaybook\scripts\yngorch.ps1     # Windows
```

``` bash
/path/to/YNGAIPlaybook/scripts/yngorch.sh        # macOS/Linux
```

It finds the project root, copies the skill and worker into
`.shared/.claude/`, writes `.yngaiplaybook/yngorchestratorconfig.yml`
with every path `required` (only if you have none; a reinstall adds
to yours, as below) and
`.yngaiplaybook/README.md`, hides the links with
`.bare/info/exclude` (Git's local ignore file, never pushed), links
every worktree, and `.shared/.claude/` into the root's own `.claude/`,
through `yngshared`, sets up the workflow states in the issues repo
(*setup states*) when the provider's tool check passes, and puts three
commands in your `~/.local/bin`: `yngv`, the file viewer, `yngboard`,
which opens this worktree's run board with it (*Run board* below), and
`yngresume`, which offers back the agents a holder's death took
(section 27). On Windows it also adds that folder to your user PATH; on
macOS/Linux it prints the line to add when it is missing, and
`-BinDir <path>` / `--bin-dir <path>` sends all three somewhere else.
`-SkipViewer` / `--skip-viewer` leaves out `yngv` and `yngboard`, never
`yngresume`.
Then set `auto-promote:` and your merge rules in
`.yngaiplaybook/yngorchestratorconfig.yml`.

Before it writes anything, it settles the provider and host (see
*Providers* above); it then checks that provider's tool, and only that
one, and a failed check is a `warning` that skips the workflow states.
When it cannot tell the provider (no `origin`, or a self-hosted
host that neither or both of `gh` and `glab` are logged in to), it
stops and asks for `-Provider github|gitlab|bitbucket` /
`--provider`. A provider whose API cannot create the states (Bitbucket
cannot create components or milestones) gets a `warning` naming each
one to create by hand, and where.

Run the same command again to upgrade, or after creating a worktree to
link it. Upgrading from 1.1.0-1.4.0,
it moves the older `.yngorchestrator/` (or `.orchestrator/`) into
`.yngaiplaybook/`, config and run logs kept, one line per item; when
`.yngaiplaybook/` already exists, or both old folders do, it moves and
writes nothing there and warns. A root with an old folder and no
`.yngaiplaybook/` stops `/yngorchestrator`, which names `yngorch` to
run. The orchestrator links the worktrees it creates itself. `-Project <path>` / `--project
<path>` installs into a project other than the current folder, and
`-SkipLabels` / `--skip-labels` leaves the workflow states alone, and
`-SkipViewer` / `--skip-viewer` leaves `yngv` out, and `yngboard` with
it: `yngboard` opens a board with `yngv`.

A reinstall keeps every setting you have and adds the new ones. When
`.yngaiplaybook/yngorchestratorconfig.yml` exists, `yngorch` compares
it with the [config template](../templates/yngorchestratorconfig.yml)
and adds only what the template has and the file lacks: a missing
setting, with its comments, just above the worked examples, or at the
end of a file without them; a missing key under a setting active in
the file, such as a new `merge:` path, carrying the template's
trailing comment. It never changes, removes or reorders a line of
yours, and keeps the file's line endings. Before its first change it
copies the file to `yngorchestratorconfig.yml.bak` beside it,
replacing an older backup; with nothing to add it writes no backup.
It reports, in this order:

``` text
  backed up .yngaiplaybook/yngorchestratorconfig.yml -> yngorchestratorconfig.yml.bak
  added    .yngaiplaybook/yngorchestratorconfig.yml: auto-promote (new in the template)
  added    .yngaiplaybook/yngorchestratorconfig.yml: merge.fix-to-main: required (new in the template)
```

or, when nothing is new,
`kept .yngaiplaybook/yngorchestratorconfig.yml (yours, nothing new)`;
then any warnings and notes. A setting whose header you kept, with its
key commented out, stays as you left it; one you deleted, header and
key, comes back at its default. A key it cannot add line by line, its
parent's value written on the parent's own line
(`merge: {slice-to-epic: auto}`), the parent set twice, or the keys
under it indented with a tab or unevenly, is a `warning` naming the
reason and the line to paste by hand; the rest is still added. A key
of yours the template does not have stays as it is, with a `note` that
the orchestrator ignores it. Run it again and it adds nothing. When an
old folder stops the migration, the config is not upgraded either, and
a `skipped` line says so.

`-IssuesRepo <path>` / `--issues-repo <path>` sets the issues repo, in
the provider's path form. It writes `issues: <path>` into the config
only when the config has no `issues:` value yet; an existing value is
kept and reported, never overwritten. Any other form, a URL included,
stops the install before anything is written. The workflow states go
to the flag's repository, else the config's `issues:` value, else
`origin`'s repository. A flag that differs from a kept config value
still sends the states to the flag's repository, while the runs follow
the config: edit the config if the flag was the one you meant.

These are Claude Code's folders. Another agent that supports skills and
subagents takes the same files in its own folders. The step files name
operations; the provider file for the config's `provider:` holds the
commands.

### Launcher

Every Epic, slice and standalone run has its own agent instance in its
issue's own worktree, and keeps it open when the run ends, with the
hand-back list on screen. Three top-level keys in
`.yngaiplaybook/yngorchestratorconfig.yml` shape it:

| Key         | Values                | Absent                                                    |
|-------------|-----------------------|-----------------------------------------------------------|
| `launcher:` | `herdr-app`, `herdr` or `terminal` | the Herdr app when its window is open, else the herdr CLI when its server is running, else a new terminal window |
| `agent:`    | `claude`              | `claude`; any other value stops the run until [#61](https://github.com/emsumagangjr/YNGAIPlaybook/issues/61) adds other agents |
| `remote-control:` | `yes` or `no` | `yes`: each launched instance starts with Claude Code's Remote Control on |

-   **herdr-app**: a new space in the Herdr desktop app on its
    worktree, with Claude Code started and the command as its first
    message.
-   **herdr**: a new workspace in the herdr CLI, its terminal UI, the
    same way. herdr and the Herdr app are separate products, both
    optional ([herdr.dev](https://herdr.dev)). In either, if the agent
    first asks whether to trust a new worktree's folder, answer it
    there; the command runs after.
-   **terminal**: Windows Terminal on Windows, Terminal.app on macOS,
    `$TERMINAL` elsewhere.

With `remote-control: yes`, the default, the launched instance starts
with Claude Code's Remote Control on, its remote session named like
the instance (`claude --remote-control "<name>"`), so you can follow
the run and answer its questions from claude.ai or the Claude app on
your phone. `no` starts it without. A session you open yourself keeps
whatever you started it with.

`yngorch` never writes `agent:` or `remote-control:`. It writes `launcher:` only while the
key has no value: from `-Launcher` / `--launcher`, or else by asking
which launcher to use, when it finds herdr or the Herdr app and runs
in a terminal it can ask in. Run by an agent or a script, it asks
nothing and writes nothing, and each run detects one. It never changes
a value you set, and prints one line for each herdr product it finds.

The instance is named after its project and its worktree,
`YNGAIPlaybook · epic98-yngproviders`: the Herdr app space's name, the
herdr workspace's label, the terminal window's title and the Claude
session's name, so the sidebar, the terminal tab and `/resume` say
which project each run works on. A session you open yourself, and that
runs in place, keeps its own name.

The launcher never takes the lock; it checks it first. With no lock it
launches. With a lock and a Herdr app space or herdr workspace on the
locked run's worktree, it brings that space or workspace to the front
and starts nothing.
With a lock and no such space or workspace, it stops with the lock message, as
before; only you delete a lock. A launch that fails says why in one
sentence, logs `launch-failed`, and the run goes on in the session you
started.

### Run

Start the agent anywhere in the project, at its root or in any
worktree, and run `/yngorchestrator <issue>`, where `<issue>` is a
number, `#<n>` or the issue's URL. `/yngorchestrator continue`, or a
bare `/yngorchestrator`, picks a run up without its number: in an
issue's worktree (`epic/<n>-`, `fix/<n>-` or `slice/<n>-`) it resumes
that issue's run there, from the run log's last line; from the root or
`main/` it lists the active runs (open issues with a run log), one line
each with number, running or idle, kind, title and last log line,
running first, and goes straight to the only one. It checks that the
issue belongs to the issues repo (`origin`'s repository unless the
config names another) and tells its kind: an Epic
(marked as one, by *mark epic*, or with children), a slice (it has a
parent issue), or
a standalone issue (neither). A closed issue is shown with its branch
and pull requests, and reopened only when you say yes.

It then finds the issue's branch (a `Branch:` line in the issue body
wins, else `*/<n>-*`, locally then on `origin`) and its worktree,
creates whichever is missing, and links a new worktree through
`yngshared`. A new Epic branch it only proposes, and creates once you
confirm the name. Unless the session is already in that worktree, it
then opens the run's own instance there (*Launcher* above), which goes
on from here.

A worktree it creates is named as in section 3: `epic<n>-<name>` for
an Epic, `epic<e>-slice<n>-<name>` for a slice, with `<e>` its parent
issue's number, and `fix<n>-<name>` for a standalone issue, so
`epic/100-authentication` gets `epic100-authentication` and its slice
`slice/101-oauth` gets `epic100-slice101-oauth`. A worktree that already
exists is found by its branch, whatever its folder is called: one named
the older way (`epic-<name>`, `slice-<epic>-<name>`, `fix-<name>`) keeps
its folder and works as before. The issue records both: a branch the
orchestrator creates adds a ``Branch: `<branch>` `` line to the end of
the issue body, unless it already has one, so later runs find it by
name; and each dispatch to a worker comments
``Dispatched: branch `<branch>`, worktree `<folder>` `` on the issue.

-   **An Epic.** The run drives the whole Epic. It needs the spec on
    the Epic branch; with none, it stops and names where the spec
    belongs. With no slice issues yet, it plans first, asks what the
    spec leaves open, then waits for you to approve the plan;
    afterwards, promote the slices you want an agent to take, and run it again. With `auto-promote: yes`, your
    approval promoted the agent slices, and it dispatches them in the
    same run.
-   **A slice.** The run handles that slice only: Gate 1, its
    `Depends on:` issues closed, one worker, its pull request merged by
    the `slice-to-epic` rule, then the slice closed. It names the
    slices the merge unblocked, and leaves them for an Epic run.
-   **A standalone issue.** The run checks Gate 1, works on
    `fix/<n>-<name>` from `origin/main`, and dispatches one worker
    whose pull request targets `main` and merges by the `fix-to-main`
    rule. The issue's acceptance criteria are the whole contract.

When a run needs something only you can answer (a gap in the spec, a
criterion it cannot check, signals that conflict), it grills you: one
question per message, each with its recommended answer, the next built
on your last answer, until nothing is open or you tell it to go on.
Then it sums up what you decided and carries on. This is built into
the skill; no other skill or plugin is needed.

A slice or standalone run checks Gate 1 before it creates any branch.
Run it again on an issue at `workflow:in-review` and it resumes from
the pull request. Each run ends with one list of everything waiting on
you: pull requests to merge, issues handed back, slices waiting for
promotion. As it goes, it also writes a **run board**, rewritten at
every run-log event, showing every slice and where each one has got to
(*Run board* below); type `yngboard` in any worktree to open it. The
board is an addition to that printed list, never a replacement, and the
list comes first and whole, since it is what reaches you over Remote
Control, where a `file://` path is no use to you. The board is also
run-only: nothing watches the provider and nothing refreshes it between
runs.

After a slice or standalone merge, the run's own instance still sits
in the worktree it would remove, and stays open, so the run does not
remove it: it logs `worktree removal deferred <path>` and tells you a
later run removes it. The next `/yngorchestrator continue`, bare
`/yngorchestrator` or Epic run, started anywhere outside that
worktree, sweeps every deferred removal whose run log has no lock:
it removes the worktree and its local branch and logs
`worktree removed`. One the system still refuses, because the instance
is still open or the worktree has changes, is reported and stays
deferred for the next sweep; close the instance and run `continue`
again. A run started outside the worktree removes it at once, as
before.

### Run board

A run writes a **run board** as it goes: one self-contained HTML file
for one run log, in `.yngaiplaybook/`, showing every slice of the Epic,
where each one is, and what each needs from you. It opens from
`file://` with no server, no network and no installed runtime.

| File | What it is |
|------|------------|
| `.yngaiplaybook/yngboard-<n>.html` | one run log's board, `<n>` being that log's number: an Epic's number, or a standalone issue's own |

A slice run writes its Epic's board, as it writes its Epic's log, and
never a board of its own. A board is overwritten whole, with no history
kept, because the run log is the history. A write also deletes what
1.15.0 left for the same log, `ynghandback.html` and
`ynghandback-<n>.html`: a file nothing updates is worse than one that
is either current or absent.

**Written at every run-log event.** Appending a line to the run log
rewrites that log's board afterwards, so the board says where
everything has got to as of the line just appended — a slice
dispatched, a worker's interim report, a completion report, a merge, a
slice closed. A run that stops with a reason before its first logged
event writes no board, and one that has already written a board leaves
it as it is, true as of its own timestamp.

**Run-only.** Nothing watches the provider and nothing refreshes a
board between runs: no hook, no watcher, no scheduled refresh, no
daemon. A board is current as of the last event of the last run, which
is what its timestamp says. A label you apply, a check that goes red
and a pull request someone else merges reach the board at the next run
that reads the provider, never before. Between runs nothing moves,
because a run is the only thing that moves a slice.

**An addition, never a replacement.** Every run still ends by telling
you what is waiting on you, and that printed list stays first and stays
whole: it is what reaches you over Remote Control, on claude.ai or the
Claude app, where a `file://` path is no use to you. The run adds one
line naming the board's path.

The board's body is **one table**, one row per slice, with the board's
own issue first — the Epic on an Epic's board, the issue itself on a
standalone's — so the `epic-to-main` pull request has a row, and a
standalone issue's board is that one row:

| Column | What it holds |
|--------|---------------|
| **Slice** | its number and title, linked to the issue |
| **State** | the one `workflow:*` label, and under it what the run last learned about that slice |
| **PR** | its number, linked, with its checks and whether it is mergeable |
| **Attention** | what the row needs from you, or `none` |
| **Blocks** | the slices whose `Depends on:` waits on this one |

**Attention** is one of `merge` (review and merge an open pull
request), `held` (an `auto` merge was held, with the condition named),
`human` (the slice is `workflow:ready-for-human`), `promote` (Gate 1
waits on your label), `decision` (an open decision in a review record),
`conflict` (the label and the last report disagree) or `none`. Each
carries its reason and the provider address where you act. Rows needing
you sort first, in the run's own order — the rows holding up the most
slices first, and a slice waiting on you ahead of what it holds up —
then the rest by number. When no row needs you, one line above the
table says so and the table is still there: *where has everything got
to* is the question the board answers.

Under **State**, a slice the run has dispatched shows its dispatch
instant and the latest **interim report** its worker sent: the step
just finished, one line of what that step did or found, and how long
ago it said it. A worker sends one as each step of its own chain
finishes, over the progress channel the dispatcher opened for it
(section 20, rule 1), and the dispatcher turns each into a run-log
line, which rewrites the board. Until the first one arrives, the row
says *nothing reported yet* beside the dispatch instant and nothing
more: no progress bar, no percentage, no phase, no spinner, and no
guess at where the worker has got to between two reports. A slice whose
worker has finished shows what it reported instead, with the instant
and its summary. The dependency edges are the **Blocks** column; the
run log and the worktrees sit in a *run detail* section, closed when
the board opens, and the spec folder is a link.

The board never acts. It has no promote control, no merge control and
no form, and makes no request of any kind: every row that needs you
links to the provider page where you take the action, and the next run
reads what you did there, as it already does. Both gates stay yours, on
the provider, where the label and the merge are the record. Where an
issue's workflow state and its last report disagree, the state wins —
it is the provider's record and the gate's audit trail — the row's
attention is `conflict`, and the report is shown beside the label as a
dated note.

One top-level key in `.yngaiplaybook/yngorchestratorconfig.yml`,
beside `launcher:` and `remote-control:`, says what each run does:

| `run-board:` | What a run does |
|--------------|-----------------|
| `write` | writes the board at every event and opens nothing. The default: an absent key, an empty value or any other value means `write`, and never stops a run |
| `open` | writes the same board, and opens it in your default browser once, at that run's first write |
| `no` | writes no board at all |

The default is `write`, where 1.15.0's was `open`: a board is written
from the start of a run now rather than at its end, so `open` would
raise a browser window near the start of every run, including one that
turns out to have nothing to do. `handback-page:` is the setting's
former name and is still honoured: with no `run-board:` key beside it,
its value is read in `run-board`'s place, and nothing ever rewrites it;
set both, and `run-board:` wins. `yngorch` adds `run-board:` at its
default only when your config carries neither key, and never changes a
value you set.

A board is built from the live provider reads the run has already made,
and from all of them or none: when one fails — a rate limit, an expired
login, an outage — the board on disk is left exactly as it is, and the
run names the operation that failed, so an honestly dated board is
never replaced by a freshly dated one that is wrong where you cannot
see it. A failed write stops nothing either: a board is a rendering,
and the run log is the record.

To open a board, type `yngboard`, which the installer puts on your PATH
beside `yngv`:

``` text
yngboard
```

It takes no argument, `-h` / `--help` aside, which prints its own
header. In a worktree whose branch names an issue
(`epic/<n>-`, `slice/<n>-` or `fix/<n>-`) it opens that log's board — a
slice's board is its Epic's — and at the project root, or on `main`, it
opens the most recently written one. With no board written for that
log, it says so in one line and names the run that would write one. It
opens a file and nothing else: no provider call, no gather, no ranking,
no regeneration, no write. It hands the board to `yngv`, so a board
opens the same way whoever opened it, and `YNGV_HTML_BROWSER=no` makes
it name the board's path and open nothing. `yngv` opens a board by path
too:

``` text
yngv <root>/.yngaiplaybook/yngboard-<n>.html
```

Nothing outside a run regenerates a board or calls the provider, and
`yngorch` gains no command, flag or subcommand for it: a board too old
to trust is refreshed by starting a run, the only context that already
holds the data.

------------------------------------------------------------------------

## 26. The Herdr App's Spaces Sidebar, Grouped by Project

With `launcher: herdr-app` (section 25), every run opens its own space
in the Herdr app, named after its project and worktree. Run a few Epics
across a few projects and the app's Spaces sidebar is one flat list of
worktree names, with nothing saying which project each belongs to.

Herdr's own sidebar does nest a worktree space, but only under the
space of its repository's **main checkout**. This pattern has no main
checkout: a project is `<project>/.bare` beside its worktrees, so every
space is a linked worktree and the nesting never fires.

So the playbook ships a sidebar that gathers them:

``` text
Spaces
  ~
YNGAIPlaybook
  |- YNGAIPlaybook
  `- epic177-yngboardcommand
project-a
  |- project-a
  `- epic42-checkout-flow
  project-b
```

One header per project, that project's spaces under it, and the
project's own root first. A project showing only its own root keeps its
single row: a header there would say the name twice. A space in no
repository (a terminal at home) stays a plain row. Click a header to
fold its project away; the count says how many are hidden, and the
space you are working in stays shown, so a run that switches spaces
never leaves you somewhere the list does not admit to.

### Installing it

`yngorch` asks, once per project, when it finds the Herdr app and runs
in a terminal it can ask in. Enter declines, because it writes outside
the project you are installing in. To answer in advance:

``` powershell
yngorch.ps1 -SpacesView project      # --spaces-view project in yngorch.sh
```

Either way the answer is kept in the config as `spaces-view: project`
or `spaces-view: herdr`, and no later install changes it on its own.
Passing the flag again does change it: `-SpacesView` /
`--spaces-view` writes over a value already set, which is the one way
to change this key without opening the config. An install also asks
again, on its own, when the kept value is not `project` and the
machine has no sidebar in the Herdr app's home — the second machine,
and the install that had no terminal to ask in. Enter keeps the value
as it is, so declining a second time changes nothing. No run reads
it: it is the installer's key, not the orchestrator's.

With `project`, the install writes two things into the Herdr app's own
home (`HERDR_APP_HOME`, else `~/.config/herdr-app`), per user and not
per project, so every project you open in the app is grouped:

``` text
mods/<mod>/            the sidebar itself, a clone of Herdr's own
layouts/yng-main.json  Herdr's main layout, its Spaces block on that mod
```

The layout is built from the app's own `layouts/main.json` rather than
shipped, so it carries whatever blocks the Herdr you have installed.
Which mod depends on how that file draws its Spaces list, and the
install looks every time it runs:

| Herdr's `main.json`                                          | Mod installed    | What `yng-main.json` changes                       |
|--------------------------------------------------------------|------------------|----------------------------------------------------|
| A block of Herdr's own `spaces` mod (the app up to 0.1.18)   | `yng-spaces`     | That block, now on `yng-spaces`                    |
| The sheet layout (the app from 0.1.20): one `sheet-side` mod in parts, the Spaces list its `spaces` part | `yng-sheet-side` | The Spaces block alone, now on `yng-sheet-side`; the top, Agents and footer parts stay on Herdr's `sheet-side` |
| Anything else                                                | none             | Nothing: a `warning` names the file, and nothing is written |

`yng-sheet-side` is Herdr's 0.1.20 `sheet-side` with only its Spaces
list changed, so the sheet look stays: the Spaces heading, its
"+ New space" button, the search row, and the rail when the sidebar is
folded narrow.
The install then sends the command that shows it, and prints it too,
since `herdr-app` answers the console it was started from and a script
cannot read its reply:

``` powershell
herdr-app do layout.switch '{"name":"yng-main"}'
```

### Living with it

Herdr replaces its own mods and layouts on every start, and never
touches a clone. That cuts both ways: the sidebar is yours and survives
every Herdr update, and it does **not** gain what Herdr adds to its own
sidebar afterwards. The install says so when the app has moved past the
version the mod it installed was taken from (that mod's `mod.json`,
`cloned_from.version`);
reinstalling with a newer playbook is what moves it on.

Nothing of Herdr's is changed or removed, so going back is one command:

``` powershell
herdr-app do layout.switch '{"name":"main"}'
```

Setting `spaces-view: herdr` afterwards stops the reinstall; it removes
nothing, because another project's install may have put those files
there and they are yours once written.

------------------------------------------------------------------------

## 27. Lost Terminals, and Bringing the Agents Back

A reboot, a logout, or a crash of herdr-core kills its **holder** —
the background process that keeps terminals alive while no window is
showing them — and every terminal it was keeping dies with it. What
comes back afterwards is not what you left, and the gap is worth
naming precisely, because it is neither a crash to debug nor a loss of
work.

### What a lost terminal is

Herdr restores the spaces, their tabs and their folders, then recovers
each kept terminal *"using its OSC 7577 resume command, if available,
or a shell"* (`hc run --help`).

A **lost terminal** is one whose holder died. It keeps its address,
its space, its tab and its `cwd`: the pane is live, usable, and
sitting at a prompt in exactly the right folder. What it loses is the
program that was running in it. The space comes back, the folder comes
back, the address comes back — the program does not.

### Why the agents do not come back

A program is restored only if it announces a resume command, and
Claude Code announces none: `7577` does not occur anywhere in the
2.1.268 binary. With nothing to run, Herdr runs the fallback its own
help text promises — a shell — so every pane that held an agent comes
back a bare shell. This is documented behaviour: not a Herdr bug, and
not a playbook bug.

Three things could fail independently here, and only the middle one
does:

| What        | After the holder dies                                   |
|-------------|---------------------------------------------------------|
| **Space**   | restored, with its tab and its folder                   |
| **Agent**   | gone; a shell is in its pane                            |
| **Session** | never lost; it is on disk, resumable by id              |

A **session** survives the **agent** that was reading it. It lives in
`~/.claude/projects/`, it outlives any process or window, and it can
be resumed by id long after the program that hosted it is gone. So
**nothing is lost** — the conversations are only unreachable, because
the one way back to one is to find its id by hand, once per space.
That is also why a report saying only "the session didn't start" is
not a diagnosis: it does not say which of the three is missing.

### A clean `hc server stop` restores no agents

Stopping the holder before a planned restart makes the loss
deliberate, and the core log says which kind of loss it was:

``` text
core: holder pid=27008 instance=055f50bb…: stopped_by_restart, live terminals lost=17, unexpected
core: holder pid=22916 instance=53547b4d…: EOF, live terminals lost=0, expected drain
```

`expected drain, lost=0` against `stopped_by_restart, unexpected` is
the whole of the difference. **A clean shutdown restores no agents.**
The panes still come back as bare shells and the agents are still
gone; a clean stop only makes the loss orderly and accounted for. It
is hygiene, not a fix.

Read it as the fix and the cost falls due anyway: you stop your holder
before a reboot, feel covered, and lose your agents exactly as if you
had not. The hygiene is worth having — a deliberate drain says the
loss was yours rather than a crash to go looking for — but the way
back to the agents is `yngresume` below, not the clean stop.

### `yngresume` offers them back

`yngresume` is the way back. Run it in any terminal, with no argument,
after a machine comes back:

``` text
yngresume
```

It is machine-wide, and it is **not** an orchestrator command: there
is no `/yngresume`, no step in the orchestrator skill, and nothing
about it is per project — it works the same from your home directory
as from a worktree. That is deliberate. Of the ten sessions one
holder's death took on the machine this was measured on, none was a
playbook run: they were hand-started agents in four unrelated
repositories, and a recovery scoped to Epics would have recovered none
of them. `yngorch` installs it per user, on your PATH beside `yngv`
and `yngboard` (section 25, *Install*): step 7 copies all three into
`-BinDir` / `--bin-dir` and puts that folder on your user PATH.
`--skip-viewer` does not leave it out — that flag drops `yngv`, and
`yngboard` with it, because `yngboard` opens a board *with* `yngv`,
while `yngresume` opens nothing in a browser and never calls it. The
installer also warns, without stopping, when herdr-core's `hc` is not
on your PATH, or `jq` on macOS and Linux: `yngresume` is installed
either way and exits 1 until they are there.

What it does, in order:

1.  **Finds the candidates.** A **candidate terminal** is a local,
    live terminal whose argv is a bare shell — one that lost its
    program and has not had another started in it. A pane that still
    holds a live agent is not a candidate, so a second run proposes
    only what is still lost.
2.  **Finds the sessions.** For each candidate it reads the sessions
    recorded for that pane's folder and keeps the **substantive**
    ones: a session holding at least one real user message, not just a
    slash command's output. Size is not the test and recency is not
    the test — the newest session in a worktree in daily use is
    routinely a `/clear` stub. A folder with nothing substantive is
    dropped rather than offered.
3.  **Prints the whole proposal, before asking anything**, one row per
    candidate, so you see the scale before you decide anything:

    ``` text
    YNGAIPlaybook · epic177-yngboardcommand            t6k
      C:\Work\Repos\YNGAIPlaybook\epic177-yngboardcommand   epic/177-yngboardcommand
      [1] 1cc51876  1.5 MB  2026-11-26  "confinue"
    ```

    The space and the pane's address, then the folder and the branch,
    then the session it would resume: its short id, its size, the date
    of its last record, and its opening line. Where a folder has more
    conversations, they are listed under it, numbered.

4.  **Asks, one candidate at a time**, in the order proposed: `y`
    resumes, `n` skips, `q` stops asking and resumes what you already
    confirmed, and a number picks a different session from that row's
    list. **Enter is `n`.** Nothing is confirmed in bulk, and with no
    terminal to ask in it prints the proposal, says that confirming
    needs a terminal, and sends nothing.
5.  **Resumes into the pane that is already there**, by typing the
    command into it (`hc send --if idle <address> "claude --resume <id>
    --name …"`) rather than opening a new one — the pane already
    survived in the right space on the right folder, and adopting a
    fresh terminal would leave the space holding two where one was
    wanted. The send is gated on `--if idle`, so a pane that is
    mid-command refuses the text instead of receiving it behind
    whatever is running; a refusal is reported and the run goes on to
    the next pane. The name is the space's own, so the tab, the prompt
    box and `/resume` go on saying which worktree the conversation
    belongs to. Remote Control stays off unless you pass
    `--remote-control`.

    Where several panes came back on one folder, that folder's
    conversations are dealt out across them — the first pane the
    largest, the second the next — so one conversation is never
    resumed into two panes at once.

**It never fires by itself.** Not from `yngorch`, not from a shell
profile, not from the Herdr app's start, not from the orchestrator.
Relaunching several agents that will then act on repositories is a
person's decision — gate 1 (section 6) applied to a machine coming
back — and the moment it would fire on its own is the moment you are
still logging in.

It also keeps no state of its own: no config key, no run log line, no
file anywhere. It reads what `hc` reports and what Claude Code already
wrote, and its only write of any kind is the command it sends into a
pane you confirmed. Terminals on other machines are counted in one
line after the proposal and not offered, so their absence is visible
rather than silent, and on a machine that lost nothing it prints one
line — `nothing to bring back: no terminal on this machine lost an
agent` — and stops.

------------------------------------------------------------------------

## Summary

The **Bare Repository + Git Worktrees Pattern** provides a structured
foundation for parallel agentic software development organized around
Epics.

The conceptual principle is:

> **One Epic → one branch → multiple worktrees → multiple agents**

The practical Git implementation is:

> **One Epic → one Epic branch → multiple slice branches → multiple
> worktrees → multiple agents**

And the controlled integration path is:

> **Agent → Slice Branch → Epic Branch → Main**

`main` is protected and does not serve as a feature-development
workspace. Feature changes reach `main` only through a completed,
reviewed, tested, and validated Epic branch (work with no Epic follows
the standalone-fix path).

Two people-only gates govern the flow: a person promotes an issue before
an agent may start it, by setting its workflow state or by approving the plan, and a
person decides every merge, by hand or by config. The Epic is a feature of roughly two weeks or less, its slices
are named for outcomes, and its spec is versioned on the Epic branch
beside the code.

``` text
                         MAIN
                    Stable / Protected
                           ▲
                           │
                     Epic merge only
                           │
                    EPIC BRANCH
                 Integration Boundary
                           ▲
              ┌────────────┼────────────┐
              │            │            │
         Slice Branch Slice Branch Slice Branch
              ▲            ▲            ▲
              │            │            │
           Worktree      Worktree      Worktree
              ▲            ▲            ▲
              │            │            │
           Agent A       Agent B       Agent C
```

This architecture enables multiple agents to work concurrently while
maintaining filesystem isolation, explicit slice ownership, controlled
Epic-level integration, and a clean promotion path into the protected
`main` branch.
