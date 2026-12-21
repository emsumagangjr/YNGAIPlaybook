#!/usr/bin/env bash
# yngorch.sh — installs or upgrades the YNGAIPlaybook orchestrator in a
# project, without committing anything to it.
#
# Author:  Emeterio M. Sumagang Jr.
# Company: YNGSoftware (www.yngsoftware.com)
#
# Works with any project laid out as a bare repository with one folder per
# worktree (the "Bare Repository + Git Worktrees" pattern). Everything goes
# into the project root, beside .bare/, outside every worktree and outside Git:
#
#   <project-root>/
#   |-- .bare/info/exclude          + hides the links in every worktree
#   |-- .shared/.claude/
#   |   |-- skills/yngorchestrator/ the orchestrator skill
#   |   `-- agents/slice-worker.md  the worker it dispatches
#   |-- .yngaiplaybook/             the playbook's files for this project
#   |   |-- README.md               the folder explained (rewritten every run)
#   |   |-- yngorchestratorconfig.yml  issues repo, auto-promote, merge rules (yours; new settings added)
#   |   `-- yngorchestratorruns/    one run log per Epic, and run locks
#   |-- .claude/                    linked from .shared/.claude/, for a session at the root
#   |-- yngshared.sh                links .shared/ into the worktrees
#   `-- main/, epic-.../, ...       worktrees, linked file by file
#
# Steps, all safe to repeat:
#   1. Find the project root from --project (default: the current folder).
#      Then settle the git provider and its host, writing nothing yet: the
#      config's provider: and host: when set; else --provider; else
#      detected from origin's host: github.com, gitlab.com and
#      bitbucket.org by name, any other host by which of
#      "gh auth status --hostname" and "glab auth status --hostname"
#      succeeds. Neither or both stops the install, asking for
#      --provider. Bitbucket on a host other than bitbucket.org (Data
#      Center) stops it too: planned, not supported. GitLab and Bitbucket
#      without jq on PATH stop it as well, naming jq.
#   2. Copy the skill and worker into .shared/.claude/ (upgrades in place).
#   3. Fill .yngaiplaybook/: yngorchestratorconfig.yml from the template
#      if absent, else add the settings and keys it lacks, changing no line
#      of yours, after a backup to yngorchestratorconfig.yml.bak;
#      yngorchestratorruns/; README.md from the template.
#      Write the config's provider: and host: keys, each only if it has
#      no value yet; an existing value is kept and reported.
#      With --issues-repo, write the config's issues: key, only if it has
#      no value yet; an existing value is kept and reported.
#      Write the config's launcher: key, only if it has no value yet:
#      from --launcher, or else by asking you which launcher opens each
#      run, when herdr or the Herdr app is found and the install runs in
#      a terminal it can ask in. Otherwise nothing is asked or written,
#      and each run detects one.
#      Write the config's spaces-view: key if it has no value yet, or
#      whenever --spaces-view is given, which writes over a kept value
#      (the only key a flag overrides): from the flag, or else by asking
#      whether the Herdr app's Spaces sidebar should gather its spaces
#      under one header per project. Asked only when the Herdr app is
#      found; Enter declines. A kept value that is not project is asked
#      about again when this machine has no sidebar installed -- the
#      second machine, and the install that could not ask -- and Enter
#      then keeps it.
#   4. Add the two exclude lines to .bare/info/exclude, only if missing.
#   5. Copy yngshared.sh into the project root and link every worktree,
#      and .shared/.claude/ into the root's own .claude/.
#   6. Check the provider's tool, and only that one: gh or glab logged in
#      to the host, or, for Bitbucket, curl and the Bitbucket API
#      answering for BITBUCKET_EMAIL and BITBUCKET_API_TOKEN. Then set up
#      the workflow states in the issues repo (--issues-repo, else the
#      config's issues: value, else origin's repo): labels on GitHub and
#      GitLab; on Bitbucket, whose API cannot create them, a warning
#      naming each component and the epic milestone to create by hand.
#   7. Copy yngv, the file viewer, to <bin-dir>/yngv, yngboard, which opens
#      a worktree's run board with it, to <bin-dir>/yngboard, and yngresume,
#      which offers back the agents a holder's death took, to
#      <bin-dir>/yngresume (default ~/.local/bin). Per user, not per
#      project. --skip-viewer leaves out yngv and yngboard; it does not
#      leave out yngresume, which opens nothing in a browser and never
#      calls yngv. When that folder is not on PATH it prints the line to
#      add to your shell's startup file; it edits none itself.
#      With spaces-view: project, also install the grouped Spaces sidebar
#      into the Herdr app's home: a mod, and a yng-main layout cloned from
#      the app's own main layout with its Spaces block pointed at that mod
#      -- yng-spaces where the layout uses Herdr's spaces mod,
#      yng-sheet-side where it uses sheet-side's spaces part (Herdr app
#      0.1.20 on). Per user, not per project, and never removed: to go back,
#      run herdr-app do layout.switch '{"name":"main"}'.
#   8. Say which herdr products are installed: the herdr CLI and the
#      Herdr desktop app, one line each, and nothing written. Both are
#      optional. Each run opens its own instance where launcher: says:
#      a Herdr app space, a herdr workspace, or a new terminal window.
#      The config's agent: key is yours: yngorch never writes it.
#
# Upgrading from 1.1.0-1.4.0: step 3 moves .yngorchestrator/ (1.2.0-1.4.0)
# or .orchestrator/ (1.1.0) into .yngaiplaybook/, one line per item:
# config.yml becomes yngorchestratorconfig.yml, runs/ becomes
# yngorchestratorruns/, any other file keeps its name, and the emptied old
# folder goes. When .yngaiplaybook/ already exists, or both old folders do,
# it moves nothing, leaves each folder as it is, and warns: move what you
# need by hand. From 1.1.0 (the skill was named "orchestrate"), steps 2, 4
# and 5 also remove the old skill folder, its exclude line and its links in
# every worktree.
#
# Run it again after creating a worktree, or to upgrade: it re-links every
# worktree, never overwrites your config, and adds to it only the settings
# a newer template brings.
#
# Usage: yngorch.sh [--project <path>] [--provider github|gitlab|bitbucket]
#                   [--issues-repo <path>] [--launcher herdr-app|herdr|terminal]
#                   [--spaces-view project|herdr]
#                   [--skip-labels] [--skip-viewer] [--bin-dir <path>]
#
#   --provider     github, gitlab or bitbucket: the git provider, when it
#                  cannot be detected from origin, or to skip detection.
#                  Written into the config's provider: key only when it has
#                  no value yet; a different value already there wins, with
#                  a warning.
#   --issues-repo  the path of the repository holding this project's
#                  issues, on the same provider, when they live apart from
#                  the code: <owner>/<repo> on GitHub, <workspace>/<repo> on
#                  Bitbucket, <group>[/<subgroup>...]/<project> on GitLab.
#                  Written into the config's issues: key only when it has no
#                  value yet, and used for the workflow states. Any other
#                  form stops the install before anything is written.
#   --launcher     herdr-app, herdr or terminal: where each run opens its
#                  own agent instance (the Herdr desktop app, the herdr CLI,
#                  or a new terminal window). Written into the config's
#                  launcher: key only when it has no value yet, without
#                  asking; a value already there is kept. Any other value
#                  stops the install before anything is written.
#   --spaces-view  project or herdr: whether the Herdr desktop app's Spaces
#                  sidebar gathers its spaces under one header per project.
#                  Written into the config's spaces-view: key when it has
#                  no value yet, without asking, and over a value already
#                  there whenever this flag is given -- the one key a flag
#                  overrides. project also installs the sidebar in step 7;
#                  herdr installs nothing and asks nothing. Any other value
#                  stops the install before anything is written.
#   --skip-labels  do not touch the repository's workflow states (labels, or
#                  Bitbucket components and milestone).
#   --skip-viewer  do not install yngv, and so not yngboard either:
#                  yngboard opens a board with yngv. yngresume is still
#                  installed: it opens nothing in a browser and never
#                  calls yngv.
#   --bin-dir      where yngv, yngboard and yngresume go.
#                  Default: ~/.local/bin.
# Requires: bash, git. For the check and the workflow states, the provider's
# tool: gh (GitHub) or glab (GitLab) logged in to the host, or curl with
# BITBUCKET_EMAIL and BITBUCKET_API_TOKEN set (Bitbucket Cloud). The token is
# never printed or written anywhere. GitLab and Bitbucket also need jq on
# PATH; GitHub does not. Step 7 installs yngresume whatever this install
# needs, and warns when hc (herdr-core) or jq, which yngresume itself needs,
# is missing; neither stops the install.

set -euo pipefail

# The comment block above, from line 2 to the first line that is not one.
usage() { awk 'NR > 1 && !/^#/ { exit } NR > 1 { sub(/^# ?/, ""); print }' "$0"; }

project=$PWD
provider=""
issues_repo=""
launcher=""
spaces_view=""
skip_labels=0
skip_viewer=0
bin_dir="$HOME/.local/bin"
while [ $# -gt 0 ]; do
    case "$1" in
        --project) project=${2:?--project needs a path}; shift 2 ;;
        --provider) provider=${2:?--provider needs github, gitlab or bitbucket}; shift 2 ;;
        --issues-repo) issues_repo=${2:?--issues-repo needs a repository path}; shift 2 ;;
        --launcher) launcher=${2:?--launcher needs herdr-app, herdr or terminal}; shift 2 ;;
        --spaces-view) spaces_view=${2:?--spaces-view needs project or herdr}; shift 2 ;;
        --skip-labels) skip_labels=1; shift ;;
        --skip-viewer) skip_viewer=1; shift ;;
        --bin-dir) bin_dir=${2:?--bin-dir needs a path}; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

here=$(cd "$(dirname "$0")" && pwd)
playbook=$(dirname "$here")
step() { printf '  %-8s %s\n' "$1" "$2"; }

# One of step 7's per-user commands into $2: the .sh, under its bare name and
# executable, so the name works from any shell.
install_bin_tool() { cp "$here/$1.sh" "$2/$1"; chmod +x "$2/$1"; }

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# The supported providers (spec R1.1): each one's cloud host, and what the
# install checks for it (R6.1). A provider added later is one more entry
# in each.
provider_names="github, gitlab, bitbucket"
cloud_host() {
    case "$1" in
        github) echo github.com ;;
        gitlab) echo gitlab.com ;;
        bitbucket) echo bitbucket.org ;;
    esac
}
check_text() {
    case "$1" in
        github) echo "gh auth status" ;;
        gitlab) echo "glab auth status" ;;
        bitbucket) echo "curl and the Bitbucket API (BITBUCKET_EMAIL, BITBUCKET_API_TOKEN)" ;;
    esac
}
provider_cli() {
    case "$1" in
        github) echo gh ;;
        gitlab) echo glab ;;
        bitbucket) echo curl ;;
    esac
}
is_provider() { case "$1" in github|gitlab|bitbucket) return 0 ;; *) return 1 ;; esac; }
# A repository's path on each provider (yngproviders R11.2), as
# skills/yngorchestrator/providers/README.md gives it: its form, and the
# pattern that checks it.
path_form() {
    case "$1" in
        github) echo "<owner>/<repo>" ;;
        gitlab) echo "<group>[/<subgroup>...]/<project>" ;;
        bitbucket) echo "<workspace>/<repo>" ;;
    esac
}
path_pattern() {
    case "$1" in
        gitlab) echo '^[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+$' ;;
        *) echo '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' ;;
    esac
}

provider=$(lower "$provider")
if [ -n "$provider" ] && ! is_provider "$provider"; then
    echo "--provider '$provider' is not one of $provider_names; nothing was written." >&2
    exit 2
fi

# The workflow states (spec R8): the same names on every provider, one per
# line as name|color|description. GitHub and GitLab hold them as labels;
# Bitbucket as components, named without workflow:, with epic as a
# milestone.
states='epic|3e4b9e|Feature: tracker card plus integration branch
workflow:needs-triage|fbca04|Triage fills in every label
workflow:needs-info|d876e3|A person must answer before work starts
workflow:ready-for-agent|0e8a16|Gate 1 passed: an agent may pick it up (set by a person, or by plan approval if auto-promote: yes)
workflow:ready-for-human|1d76db|Gate 1 passed: a person picks it up
workflow:in-progress|c5def5|Being worked; no PR yet (set by the dispatcher)
workflow:in-review|5319e7|PR open, waiting for a person (set by the dispatcher)'
states_total=7

# The config's top-level <key>: value (issues, provider, host); empty when
# absent or empty. $1 file, $2 key.
config_value() {
    [ -f "$1" ] || return 0
    sed -n "/^$2:/{s/^$2:[[:space:]]*//p;q;}" "$1" | tr -d '\r' |
        sed -e 's/^#.*//' -e 's/[[:space:]]\{1,\}#.*$//' -e 's/[[:space:]]*$//' \
            -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'\$/\1/" -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}

# Writes "<key>: <value>" into the config, one line: over its empty <key>:
# line, else just after the template's commented-out one, else at the end.
# Keeps the file's line endings (BINMODE stops Windows gawk dropping CRs).
# $1 file, $2 key, $3 value.
set_config_value() {
    mode=after
    grep -q "^$2:" "$1" && mode=replace
    awk -v BINMODE=3 -v k="$2" -v v="$3" -v mode="$mode" '
        { cr = sub(/\r$/, "") ? "\r" : "" }
        !done && mode == "replace" && index($0, k ":") == 1 { print k ": " v cr; done = 1; next }
        { print $0 cr }
        !done && mode == "after" && $0 ~ ("^#[ \t]*" k ":") { print k ": " v cr; done = 1 }
        END { if (!done) print k ": " v cr }
    ' "$1" > "$1.tmp"
    mv "$1.tmp" "$1"
}

# The launcher: values (spec R55.1), in detection order.
launcher_names="herdr-app herdr terminal"
is_launcher() { case " $launcher_names " in *" $1 "*) return 0 ;; esac; return 1; }

# Asks which launcher opens each run (spec R56.2) and sets launcher_choice:
# the herdr products found, in detection order, then terminal. Enter takes
# the first; a number or a value picks one; anything else asks again.
# $1 the Herdr app's path or empty, $2 the herdr CLI's.
read_launcher() {
    local names=() abouts=() i a
    [ -n "$1" ] && { names+=(herdr-app); abouts+=("the Herdr desktop app: a new space per run"); }
    [ -n "$2" ] && { names+=(herdr); abouts+=("the herdr CLI: a new workspace in its terminal UI per run"); }
    names+=(terminal); abouts+=("a new terminal window per run")
    echo "  Which launcher opens each run in its own agent instance?"
    for i in "${!names[@]}"; do printf '    %d) %-9s  %s\n' $((i + 1)) "${names[$i]}" "${abouts[$i]}"; done
    while :; do
        printf '  Choose 1-%d [1]: ' "${#names[@]}"
        IFS= read -r a || a=""
        a=$(lower "$(printf '%s' "$a" | tr -d '[:space:]')")
        if [ -z "$a" ]; then launcher_choice=${names[0]}; return; fi
        if [[ $a =~ ^[0-9]+$ ]] && [ "$a" -ge 1 ] && [ "$a" -le "${#names[@]}" ]; then
            launcher_choice=${names[$((a - 1))]}; return
        fi
        for i in "${names[@]}"; do [ "$i" = "$a" ] && { launcher_choice=$a; return; }; done
        echo "  Type a number from 1 to ${#names[@]}, or press Enter for 1."
    done
}

# The spaces-view: values (spec R63.1).
spaces_view_names="project herdr"
is_spaces_view() { case " $spaces_view_names " in *" $1 "*) return 0 ;; esac; return 1; }

# Asks whether to group the Herdr app's Spaces sidebar by project (spec
# R63.3) and sets spaces_view_choice. Enter declines: installing it writes
# to the app's own home, outside this project, and switches the layout the
# person is looking at, so it is theirs to choose. Anything else asks again.
# $1 the kept value, or empty on a first ask: Enter then keeps it.
read_spaces_view() {
    local a decline
    echo "  The Herdr app lists every space flat. The playbook can gather them"
    echo "  under one header per project, each run's worktree under its project:"
    echo
    echo "      YNGAIPlaybook"
    echo "        |- epic177-yngboardcommand"
    echo "        \`- fix100-login-redirect"
    echo
    echo "  It installs a mod and a layout into the Herdr app's own home, for"
    echo "  every project you open there, and asks an open window to show it. Nothing"
    echo "  of Herdr's is changed or removed; to go back, run:"
    echo "      herdr-app do layout.switch '{\"name\":\"main\"}'"
    decline=${1:-herdr}
    if [ -n "$1" ]; then
        echo
        echo "  Your config says spaces-view: $1, and this machine has no sidebar"
        echo "  installed. Enter keeps it as it is."
    fi
    while :; do
        printf '  Group the Spaces sidebar by project? [y/N]: '
        IFS= read -r a || a=""
        a=$(lower "$(printf '%s' "$a" | tr -d '[:space:]')")
        case "$a" in
            ""|n|no)       spaces_view_choice=$decline; return ;;
            herdr)         spaces_view_choice=herdr; return ;;
            y|yes|project) spaces_view_choice=project; return ;;
        esac
        echo "  Type y or n, or press Enter for n."
    done
}

# origin's host and repository path from its URL, HTTPS or SSH form
# (https://host/owner/repo.git, git@host:owner/repo.git,
# ssh://git@host:22/group/sub/project.git), into origin_host and
# origin_path; both empty without an origin. $1 the git dir.
origin_host=""; origin_path=""
read_origin() {
    local u
    u=$(git --git-dir="$1" remote get-url origin 2>/dev/null) || return 0
    u=$(printf '%s' "$u" | tr -d '\r' | sed -e 's:/*$::' -e 's/\.git$//')
    if [[ $u =~ ^[A-Za-z][A-Za-z0-9+.-]*://([^@/]*@)?([^/:]+)(:[0-9]*)?/(.+)$ ]]; then
        origin_host=${BASH_REMATCH[2]}; origin_path=${BASH_REMATCH[4]}
    elif [[ $u =~ ^([^@/]+@)?([^/:]{2,}):(.+)$ ]]; then
        origin_host=${BASH_REMATCH[2]}; origin_path=${BASH_REMATCH[3]}
    else
        return 0
    fi
    origin_host=$(lower "$origin_host")
    origin_path=${origin_path#"${origin_path%%[!/]*}"}
}

# What "<tool> auth status --hostname <host>" says: "logged in",
# "not found", or "not logged in to <host>". $1 tool, $2 host.
cli_auth() {
    if ! command -v "$1" >/dev/null 2>&1; then echo "not found"
    elif "$1" auth status --hostname "$2" >/dev/null 2>&1; then echo "logged in"
    else echo "not logged in to $2"; fi
}

# One GET from the Bitbucket Cloud API (spec R6.1-2), into bb_code (three
# digits, 000 when curl got no answer) and bb_body. The credentials reach
# curl on its standard input, through the printf builtin, never on a
# command line, in output, or in a file. $1 the path after /2.0/.
bitbucket_get() {
    local user out
    user="${BITBUCKET_EMAIL:-}:${BITBUCKET_API_TOKEN:-}"
    user=${user//\\/\\\\}; user=${user//\"/\\\"}
    out=$(printf 'user = "%s"\n' "$user" |
        curl -s -K - -w '\n%{http_code}' "https://api.bitbucket.org/2.0/$1" 2>/dev/null) || true
    out=${out//$'\r'/}
    bb_code=${out##*$'\n'}
    if [[ $out == *$'\n'* ]]; then bb_body=${out%$'\n'*}; else bb_body=""; fi
    [[ $bb_code =~ ^[0-9]{3}$ ]] || bb_code=000
}

# The "name" values of a JSON array of objects, one per line: enough for
# the label, component and milestone lists, without jq. $1 the JSON.
json_names() {
    printf '%s' "$1" | grep -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' |
        sed 's/^"name"[[:space:]]*:[[:space:]]*"//; s/"$//' || true
}

# The provider's own tool, and only it (spec R6.1): prints nothing when it
# works, else what failed. $1 provider, $2 host.
provider_tool_problem() {
    local tool r
    if [ "$1" = github ] || [ "$1" = gitlab ]; then
        tool=gh; [ "$1" = gitlab ] && tool=glab
        r=$(cli_auth "$tool" "$2")
        [ "$r" = "logged in" ] || echo "$tool $r (run: $tool auth login --hostname $2)"
        return 0
    fi
    if ! command -v curl >/dev/null 2>&1; then echo "curl not found"; return 0; fi
    if [ -z "${BITBUCKET_EMAIL:-}" ] || [ -z "${BITBUCKET_API_TOKEN:-}" ]; then
        echo "BITBUCKET_EMAIL and BITBUCKET_API_TOKEN are not both set (see INSTALL.md)"; return 0
    fi
    bitbucket_get user
    [ "$bb_code" = 200 ] || echo "GET https://api.bitbucket.org/2.0/user answered HTTP $bb_code for BITBUCKET_EMAIL and BITBUCKET_API_TOKEN"
}

# Setup states (spec R8.4), one routine per provider, each printing one
# line: what it set up, or a warning naming what to create by hand.
# $1 host, $2 repo.
github_states() {
    local name color desc failed=""
    while IFS='|' read -r name color desc; do
        gh label create "$name" -R "$1/$2" -c "$color" -d "$desc" --force >/dev/null 2>&1 ||
            failed="$failed, $name"
    done <<EOF
$states
EOF
    if [ -n "$failed" ]; then
        failed=${failed#, }
        step warning "labels: $(count_list "$failed") of $states_total not created on $2; create them by hand in its Issues > Labels: $failed"
    else step labels "$states_total created or updated on $2"; fi
}

gitlab_states() {
    local api out have ok=1 name color desc failed="" created=0
    api="projects/${2//\//%2F}/labels"
    if out=$(glab api --hostname "$1" "$api?per_page=100" 2>/dev/null); then have=$(json_names "$out")
    else ok=0; have=""; fi
    while IFS='|' read -r name color desc; do
        if [ "$ok" = 1 ] && printf '%s\n' "$have" | grep -qxF -- "$name"; then continue; fi
        if [ "$ok" = 0 ]; then failed="$failed, $name"; continue; fi
        if glab api --hostname "$1" -X POST "$api" -f "name=$name" -f "color=#$color" -f "description=$desc" >/dev/null 2>&1
        then created=$((created + 1)); else failed="$failed, $name"; fi
    done <<EOF
$states
EOF
    if [ -n "$failed" ]; then
        failed=${failed#, }
        step warning "labels: $(count_list "$failed") of $states_total not created on $2; create them by hand in its Manage > Labels: $failed"
    else step labels "$created created, $((states_total - created)) already there on $2"; fi
}

# Bitbucket's API reads components and milestones but cannot create them,
# so this checks which exist and names the rest to create by hand. $1 repo.
bitbucket_states() {
    local kind wanted have absent w missing="" ncomp others=""
    for kind in components milestones; do
        if [ "$kind" = components ]; then
            wanted=$(printf '%s\n' "$states" | sed -n 's/^workflow:\([^|]*\)|.*/\1/p')
            ncomp=$(printf '%s\n' "$wanted" | grep -c .)
        else wanted=epic; fi
        bitbucket_get "repositories/$1/$kind?pagelen=100"
        have=""; [ "$bb_code" = 200 ] && have=$(json_names "$bb_body")
        absent=""
        while IFS= read -r w; do
            printf '%s\n' "$have" | grep -qxF -- "$w" || absent="$absent, $w"
        done <<EOF
$wanted
EOF
        [ -n "$absent" ] && missing="$missing; ${kind%s} ${absent#, }"
        # Components of the person's own: the workflow takes the field over.
        if [ "$kind" = components ]; then
            others=""
            while IFS= read -r w; do
                [ -n "$w" ] || continue
                printf '%s\n' "$wanted" | grep -qxF -- "$w" || others="$others, $w"
            done <<EOF
$have
EOF
        fi
    done
    if [ -n "$missing" ]; then
        step warning "states: Bitbucket's API cannot create components or milestones; create them by hand in https://bitbucket.org/$1/admin (Repository settings > Issues, with the issue tracker on): ${missing#; }"
    else step states "$ncomp components and the epic milestone found on $1"; fi
    if [ -n "$others" ]; then
        step note "states: $1 has components other than the workflow states: ${others#, }; the workflow takes components over (each issue's component holds its state)"
    fi
}

# The number of items in a ", "-separated list. $1 the list.
count_list() { printf '%s\n' "$1" | awk -F', ' '{ print NF }'; }

# The config upgrade (spec R39-R41). Reads a template, then the person's
# file, and writes the file with the settings and nested keys it lacks
# added to out. Prints one report line each: "A <text>" added,
# "W <text>" warning (R39.8), "N <text>" note (R40.3). Every line of the
# file is copied byte for byte; only whole new lines are inserted.
upgrade_awk='
function clean(s, first) {
    sub(/\r$/, "", s)
    if (first && bom != "" && substr(s, 1, length(bom)) == bom) s = substr(s, length(bom) + 1)
    return s
}
# An active key line: sets K_key, K_val (no trailing comment), K_ind, K_tab.
function parse(s,   ws, rest, p) {
    if (s ~ /^[ \t]*#/ || s ~ /^[ \t]*$/) return 0
    match(s, /^[ \t]*/); ws = substr(s, 1, RLENGTH); rest = substr(s, RLENGTH + 1)
    if (rest !~ /^[A-Za-z0-9_-]+:([ \t]|$)/) return 0
    p = index(rest, ":")
    K_key = substr(rest, 1, p - 1); K_val = substr(rest, p + 1)
    sub(/^[ \t]+/, "", K_val)
    if (K_val ~ /^#/) K_val = ""
    sub(/[ \t]+#.*$/, "", K_val); sub(/[ \t]+$/, "", K_val)
    K_ind = length(ws); K_tab = (ws ~ /\t/)
    return 1
}
# The <name> of a "# --- Setting: <name> ---" header line, else "".
function header(s,   r) {
    if (s !~ /^# --- Setting:[ \t]+[^ \t]/) return ""
    r = s; sub(/^# --- Setting:[ \t]+/, "", r); sub(/[ \t].*$/, "", r)
    return r
}
function spaces(n,   r) { r = ""; while (n-- > 0) r = r " "; return r }
# Records the keys written inside a flow-style value of q, {a: 1, b: 2},
# as flow[q, key]: they count as present (R39.5).
function flowkeys(q, v,   i, c, d, piece) {
    v = substr(v, 2); sub(/[}][ \t]*$/, "", v); d = 0; piece = ""
    for (i = 1; i <= length(v) + 1; i++) {
        c = (i <= length(v)) ? substr(v, i, 1) : ","
        if (c == "{" || c == "[") d++
        else if (c == "}" || c == "]") d--
        if (c == "," && d == 0) {
            sub(/^[ \t]+/, "", piece); sub(/^["\047]/, "", piece)
            if (match(piece, /^[A-Za-z0-9_-]+["\047]?:/)) {
                piece = substr(piece, 1, RLENGTH - 1); sub(/["\047]$/, "", piece)
                flow[q, piece] = 1
            }
            piece = ""
        } else piece = piece c
    }
}
# True when an ancestor of path p was inserted with its subtree.
function under(p,   x) {
    x = p
    while (sub(/\.[^.]*$/, "", x)) if (x in inserted) return 1
    return 0
}
function emit(s) {
    if (needbreak) { printf "%s", ((raw[N] ~ /\r$/) ? "\n" : eol) > out; needbreak = 0 }
    printf "%s", s > out
}
FILENAME == ARGV[1] { T++; traw[T] = $0; t[T] = clean($0, FNR == 1); next }
{ N++; raw[N] = $0; f[N] = clean($0, FNR == 1) }
END {
    # The template: its banner, its settings, and its active keys by path.
    tb = T + 1
    for (i = 1; i <= T; i++) if (t[i] ~ /^# ====/) { tb = i; break }
    ns = 0
    for (i = 1; i < tb; i++) {
        h = header(t[i])
        if (h != "") { ns++; sname[ns] = h; sstart[ns] = i; known[h] = 1 }
    }
    for (s = 1; s <= ns; s++) send[s] = (s < ns ? sstart[s + 1] : tb) - 1
    sp = 0; nk = 0
    for (i = 1; i < tb; i++) {
        if (!parse(t[i])) continue
        while (sp > 0 && sind[sp] >= K_ind) sp--
        p = sp ? spath[sp] "." K_key : K_key
        nk++; kpath[nk] = p; kline[nk] = i; kind[nk] = K_ind; kval[nk] = K_val
        kpar[nk] = sp ? spath[sp] : ""; kpind[nk] = sp ? sind[sp] : 0
        known[p] = 1
        sp++; sind[sp] = K_ind; spath[sp] = p
    }
    for (k = 1; k <= nk; k++) {
        kend[k] = kline[k]
        for (j = k + 1; j <= nk && kind[j] > kind[k]; j++) kend[k] = kline[j]
    }

    # The file: line endings, banner, headers, and its active keys by path.
    if (N > 1 || (N == 1 && !nofinal)) eol = (raw[1] ~ /\r$/) ? "\r\n" : "\n"
    else eol = (T > 1 && traw[1] ~ /\r$/) ? "\r\n" : "\n"
    fb = 0
    for (i = 1; i <= N; i++) if (f[i] ~ /^# ====/) { fb = i; break }
    for (i = 1; i <= N; i++) { h = header(f[i]); if (h != "") hdr[h] = 1 }
    sp = 0; notes = ""
    for (i = 1; i <= N; i++) {
        if (!parse(f[i])) continue
        while (sp > 0 && sind[sp] >= K_ind) sp--
        p = sp ? spath[sp] "." K_key : K_key
        cnt[p]++; hasval[p] = (K_val != ""); pind[p] = K_ind; last[p] = i
        if (K_val ~ /^[{]/) flowkeys(p, K_val)
        for (a = 1; a <= sp; a++) last[spath[a]] = i
        if (sp) {
            q = spath[sp]
            if (K_tab) tab[q] = 1
            if (q in cind) { if (cind[q] != K_ind) mixed[q] = 1 } else cind[q] = K_ind
        }
        if (!(p in known) && !(p in noted)) {
            noted[p] = 1
            notes = notes "N " disp ": " p " is not in the template; the orchestrator ignores it\n"
        }
        # A tab-indented key has no measurable depth: it parents nothing.
        if (!K_tab) { sp++; sind[sp] = K_ind; spath[sp] = p }
    }

    # A setting that was renamed keeps its former name readable (spec R8.4):
    # the new setting is added only when the file has neither name as an
    # active key, so a config carrying the old key is left to go on as it
    # is. No value of either name is ever written or changed. One line per
    # rename, and the same list as yngorch.ps1 holds. renamed reads that
    # list backwards: the setting a former name belongs to, so the
    # template block carrying that former name is reported as what it is
    # rather than as new.
    former["run-board"] = "handback-page"
    for (fn in former) renamed[former[fn]] = fn

    # Missing settings (R39.5, R39.6): whole sections, in template order.
    warns = ""; ins_set = ""
    for (s = 1; s <= ns; s++) {
        n = sname[s]
        if (cnt[n] > 0 || (n in hdr)) continue
        if ((n in former) && cnt[former[n]] > 0) {
            notes = notes "N " disp ": " n " not added; " former[n] ", its former name, is set in your file and is still read in its place\n"
            continue
        }
        missing[n] = 1
        for (i = sstart[s]; i <= send[s]; i++) ins_set = ins_set t[i] eol
        what = (n in renamed) ? "the former name of " renamed[n] : "new in the template"
        addl[sstart[s]] = "A " disp ": " n " (" what ")\n"
    }

    # Missing nested keys (R39.7, R39.8), in template order.
    for (k = 1; k <= nk; k++) {
        p = kpath[k]; q = kpar[k]
        if (q == "") continue
        top = p; sub(/\..*$/, "", top)
        if ((top in missing) || under(p) || cnt[p] > 0 || !(cnt[q] > 0)) continue
        kk = p; sub(/^.*[.]/, "", kk)
        if ((q, kk) in flow) continue
        why = ""
        if (cnt[q] > 1) why = q " is set more than once"
        else if (hasval[q]) why = q " has its value on the same line"
        else if (q in tab) why = "the keys under " q " are indented with a tab"
        else if (q in mixed) why = "the keys under " q " are not all at one indentation"
        if (why != "") {
            pk = q; sub(/^.*\./, "", pk)
            warns = warns "W " disp ": " p " not added, " why "; add it by hand under " pk ": as \"" t[kline[k]] "\"\n"
            continue
        }
        ind = (q in cind) ? cind[q] : pind[q] + kind[k] - kpind[k]
        pos = last[q]
        for (i = kline[k]; i <= kend[k]; i++) {
            l = t[i]; m = 0
            while (m < kind[k] && substr(l, m + 1, 1) == " ") m++
            ins[pos] = ins[pos] spaces(ind) substr(l, m + 1) eol
        }
        inserted[p] = 1
        addl[kline[k]] = "A " disp ": " p ": " kval[k] " (new in the template)\n"
    }

    # The file, every line as it was, with the new lines in place.
    printf "" > out
    needbreak = 0
    for (i = 1; i <= N; i++) {
        if (i == fb && ins_set != "") emit(ins_set)
        emit(raw[i])
        if (i < N || !nofinal) emit("\n"); else needbreak = 1
        if (i in ins) emit(ins[i])
    }
    if (!fb && ins_set != "") emit(ins_set)
    close(out)
    # Added lines, settings and nested keys mixed, in template order.
    adds = ""
    for (i = 1; i <= T; i++) if (i in addl) adds = adds addl[i]
    printf "%s%s%s", adds, warns, notes
}'

# Installs one config file from its template (spec R39-R41): writes it
# whole when absent, else adds what it lacks after a backup to <file>.bak.
# $1 template, $2 target, $3 the target as printed, $4 what a new copy holds.
install_config() {
    if [ ! -f "$2" ]; then
        cp "$1" "$2"; step created "$3 ($4)"; return
    fi
    nofinal=0
    [ -s "$2" ] && [ -n "$(tail -c1 "$2")" ] && nofinal=1
    report=$(LC_ALL=C awk -v BINMODE=3 -v bom="$(printf '\357\273\277')" -v nofinal="$nofinal" \
        -v disp="$3" -v out="$2.tmp" "$upgrade_awk" "$1" "$2")
    if printf '%s\n' "$report" | grep -q '^A '; then
        cp "$2" "$2.bak"; step "backed up" "$3 -> $(basename "$2").bak"
        cat "$2.tmp" > "$2"
    else
        step kept "$3 (yours, nothing new)"
    fi
    rm -f "$2.tmp"
    printf '%s\n' "$report" | while IFS= read -r line; do
        case "$line" in
            "A "*) step added "${line#A }" ;;
            "W "*) step warning "${line#W }" ;;
            "N "*) step note "${line#N }" ;;
        esac
    done
}

# Every config file yngorch installs from a template (spec R41.1), one per
# line: template (in the playbook) | file (in .yngaiplaybook/) | what a new
# copy holds. A config file added later is one more line here.
config_files='templates/yngorchestratorconfig.yml|yngorchestratorconfig.yml|auto-promote: no, every merge path required'

# 1. The project root: the folder holding .bare/.
common=$(git -C "$project" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)
[ -z "$common" ] && [ -d "$project/.bare" ] && common="$project/.bare"
if [ -z "$common" ] || [ "$(basename "$common")" != ".bare" ]; then
    echo "Not inside a bare-repository project (no .bare/ found from '$project'). See guides/epic-workflow.md, sections 7-8." >&2
    exit 1
fi
root=$(cd "$common/.." && pwd)
echo "YNG Orchestrator -> $root"

# 1b. The provider and its host (spec R2, R3), settled before anything is
# written: the config's value wins, then --provider, then detection from
# origin's host. Written in step 3, each key only when it has no value.
ynga="$root/.yngaiplaybook"
config="$ynga/yngorchestratorconfig.yml"
read_origin "$common"
provider_kept=$(config_value "$config" provider)
host_kept=$(config_value "$config" host)
detect_host=${host_kept:-$origin_host}
provider_from=""
if [ -n "$provider_kept" ]; then
    git_provider=$(lower "$provider_kept")
    if ! is_provider "$git_provider"; then
        echo "provider: '$provider_kept' in $config is not one of $provider_names; nothing was written." >&2
        exit 1
    fi
    if [ -n "$provider" ] && [ "$provider" != "$git_provider" ]; then
        step warning "--provider $provider differs from provider: $provider_kept in .yngaiplaybook/yngorchestratorconfig.yml; kept $provider_kept (the config wins; edit it by hand to change it)"
    fi
elif [ -n "$provider" ]; then
    git_provider=$provider; provider_from="from --provider"
elif [ -z "$detect_host" ]; then
    echo "Cannot detect the git provider: there is no origin remote. Run again with --provider github|gitlab|bitbucket; nothing was written." >&2
    exit 1
else
    git_provider=""
    for p in github gitlab bitbucket; do [ "$(cloud_host "$p")" = "$detect_host" ] && git_provider=$p; done
    if [ -z "$git_provider" ]; then
        gh_auth=$(cli_auth gh "$detect_host")
        glab_auth=$(cli_auth glab "$detect_host")
        if [ "$gh_auth" = "logged in" ] && [ "$glab_auth" != "logged in" ]; then git_provider=github
        elif [ "$glab_auth" = "logged in" ] && [ "$gh_auth" != "logged in" ]; then git_provider=gitlab
        else
            echo "Cannot tell the git provider of $detect_host (gh auth status: $gh_auth; glab auth status: $glab_auth). Run again with --provider github|gitlab|bitbucket; nothing was written." >&2
            exit 1
        fi
    fi
    provider_from="detected from origin"
fi
git_host=${detect_host:-$(cloud_host "$git_provider")}
if [ -n "$origin_host" ]; then git_host_from="from origin"; else git_host_from="$git_provider's cloud host"; fi
if [ "$git_provider" = bitbucket ] && [ "$git_host" != bitbucket.org ]; then
    echo "Bitbucket on $git_host is Bitbucket Data Center: planned, not supported. Only Bitbucket Cloud (bitbucket.org) is; nothing was written." >&2
    exit 1
fi
# The issues repo (spec R28, R31; yngproviders R11.2): the configured
# provider's path, checked before anything is written.
is_repo() { printf '%s' "$1" | grep -Eq "$(path_pattern "$git_provider")"; }
if [ -n "$issues_repo" ] && ! is_repo "$issues_repo"; then
    echo "--issues-repo '$issues_repo' is not a $git_provider path ($(path_form "$git_provider")); nothing was written." >&2
    exit 2
fi
# The launcher (spec R55, R56): --launcher checked before anything is
# written; the herdr products found, for the question in step 3 and the
# lines in step 8. Asked only when stdin and stdout are a terminal, so an
# agent or a script running the install is never left waiting.
if [ -n "$launcher" ]; then
    launcher=$(lower "$launcher")
    if ! is_launcher "$launcher"; then
        echo "--launcher '$launcher' is not one of ${launcher_names// /, }; nothing was written." >&2
        exit 2
    fi
fi
# The Spaces sidebar (spec R63), checked the same way and before anything
# is written.
if [ -n "$spaces_view" ]; then
    spaces_view=$(lower "$spaces_view")
    if ! is_spaces_view "$spaces_view"; then
        echo "--spaces-view '$spaces_view' is not one of ${spaces_view_names// /, }; nothing was written." >&2
        exit 2
    fi
fi
herdr_cli=$(command -v herdr 2>/dev/null || true)
herdr_app=$(command -v herdr-app 2>/dev/null || true)
can_ask=0; [ -t 0 ] && [ -t 1 ] && can_ask=1
# The Herdr app's home, and whether a sidebar is already in it: step 3 asks
# about a kept value again only when this machine shows it did not take, and
# step 7 writes here. One place, so the two cannot disagree.
app_home=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
spaces_installed=0
{ [ -f "$app_home/mods/yng-spaces/main.js" ] || [ -f "$app_home/mods/yng-sheet-side/spaces.js" ]; } \
    && spaces_installed=1
# GitLab and Bitbucket are worked with jq, besides glab or curl; GitHub
# needs none (gh reads JSON itself).
if [ "$git_provider" != github ] && ! command -v jq >/dev/null 2>&1; then
    echo "jq not found: the $git_provider provider needs jq on PATH, besides $(provider_cli "$git_provider"). Install jq and run again; nothing was written." >&2
    exit 1
fi

# 2. Skill and worker into .shared/.claude/.
mkdir -p "$root/.shared/.claude/skills/yngorchestrator" "$root/.shared/.claude/agents"
cp -R "$playbook"/skills/yngorchestrator/. "$root/.shared/.claude/skills/yngorchestrator/"
cp "$playbook/agents/slice-worker.md" "$root/.shared/.claude/agents/"
step copied ".shared/.claude/skills/yngorchestrator/, .shared/.claude/agents/slice-worker.md"
# The 1.1.0 skill folder, which only this installer writes.
if [ -d "$root/.shared/.claude/skills/orchestrate" ]; then
    rm -rf "$root/.shared/.claude/skills/orchestrate"; step removed ".shared/.claude/skills/orchestrate/ (renamed yngorchestrator)"
fi

# 3. The playbook's root folder, .yngaiplaybook/ (spec R23-R26). An older
# .yngorchestrator/ (1.2.0-1.4.0) or .orchestrator/ (1.1.0) moves into it
# first, item by item; when that is ambiguous, nothing moves or is created.
olds=""
for d in .yngorchestrator .orchestrator; do [ -d "$root/$d" ] && olds="$olds $d"; done
set -- $olds
if [ $# -gt 0 ] && { [ -d "$ynga" ] || [ $# -gt 1 ]; }; then
    names=""; [ -d "$ynga" ] && names=" .yngaiplaybook/"
    for d in "$@"; do names="$names $d/"; done
    step warning "found${names}; moved nothing and left each as it is: move what you need into .yngaiplaybook/ by hand"
    while IFS='|' read -r tpl name holds; do
        step skipped ".yngaiplaybook/$name not upgraded (move .yngaiplaybook/ by hand first, then run again)"
    done <<EOF
$config_files
EOF
    if [ -z "$provider_kept" ]; then
        step skipped "provider: $git_provider not written (move .yngaiplaybook/ by hand first, then run again)"
    fi
    if [ -z "$host_kept" ]; then
        step skipped "host: $git_host not written (move .yngaiplaybook/ by hand first, then run again)"
    fi
    if [ -n "$issues_repo" ]; then
        step skipped "issues: $issues_repo not written (move .yngaiplaybook/ by hand first, then run again)"
    fi
    if [ -n "$launcher" ]; then
        step skipped "launcher: $launcher not written (move .yngaiplaybook/ by hand first, then run again)"
    fi
    if [ -n "$spaces_view" ]; then
        step skipped "spaces-view: $spaces_view not written (move .yngaiplaybook/ by hand first, then run again)"
    fi
else
    if [ $# -eq 1 ]; then
        old=$1
        mkdir -p "$ynga"
        for item in "$root/$old"/* "$root/$old"/.[!.]* "$root/$old"/..?*; do
            [ -e "$item" ] || [ -L "$item" ] || continue
            name=$(basename "$item")
            case "$name" in
                config.yml) dest=yngorchestratorconfig.yml ;;
                runs) dest=yngorchestratorruns ;;
                *) dest=$name ;;
            esac
            s=""; [ -d "$item" ] && s=/
            mv "$item" "$ynga/$dest"; step moved "$old/$name$s -> .yngaiplaybook/$dest$s"
        done
        if rmdir "$root/$old" 2>/dev/null; then step removed "$old/ (empty)"
        else step warning "$old/ is not empty; left in place"; fi
    fi
    mkdir -p "$ynga/yngorchestratorruns"
    # Each config file: written whole when absent, else upgraded (R39-R41),
    # after the migration and before the provider:, host: and issues:
    # writes (R39.10; yngproviders R14.2).
    while IFS='|' read -r tpl name holds; do
        install_config "$playbook/$tpl" "$ynga/$name" ".yngaiplaybook/$name" "$holds"
    done <<EOF
$config_files
EOF
    # provider: and host:, each only when it has no value yet, one line
    # each (yngproviders R2.3, R3.2-3). A --provider the config contradicts
    # changes nothing (warned in step 1b).
    if [ -n "$provider_kept" ]; then step kept "provider: $provider_kept (yours)"
    else
        set_config_value "$config" provider "$git_provider"
        step wrote "provider: $git_provider ($provider_from)"
    fi
    if [ -n "$host_kept" ]; then step kept "host: $host_kept (yours)"
    else
        set_config_value "$config" host "$git_host"
        step wrote "host: $git_host ($git_host_from)"
    fi
    current=$(config_value "$config" issues)
    if [ -n "$issues_repo" ] && [ -z "$current" ]; then
        set_config_value "$config" issues "$issues_repo"
        step wrote "issues: $issues_repo into .yngaiplaybook/yngorchestratorconfig.yml"
    elif [ -n "$issues_repo" ] && [ "$(lower "$current")" != "$(lower "$issues_repo")" ]; then
        step kept "issues: $current in .yngaiplaybook/yngorchestratorconfig.yml (yours; --issues-repo $issues_repo not written)"
    elif [ -n "$current" ]; then
        step kept "issues: $current in .yngaiplaybook/yngorchestratorconfig.yml"
    fi
    # launcher:, only while it has no value (spec R56): from --launcher,
    # else asked when a herdr product is found and there is a terminal to
    # ask in; otherwise each run detects one.
    launcher_kept=$(config_value "$config" launcher)
    if [ -n "$launcher_kept" ]; then
        not=""
        [ -n "$launcher" ] && [ "$launcher" != "$(lower "$launcher_kept")" ] && not="; --launcher $launcher not written"
        step kept "launcher: $launcher_kept (yours$not)"
        if ! is_launcher "$(lower "$launcher_kept")"; then
            step warning "launcher: '$launcher_kept' is not one of ${launcher_names// /, }; each run detects one instead"
        fi
    elif [ -n "$launcher" ]; then
        set_config_value "$config" launcher "$launcher"
        step wrote "launcher: $launcher (from --launcher)"
    elif [ -z "$herdr_cli$herdr_app" ]; then
        :
    elif [ "$can_ask" -eq 0 ]; then
        step note "launcher: not set, and not asked (no terminal to ask in): each run detects one; run again with --launcher herdr-app|herdr|terminal to choose"
    else
        read_launcher "$herdr_app" "$herdr_cli"
        set_config_value "$config" launcher "$launcher_choice"
        step wrote "launcher: $launcher_choice (your choice)"
    fi
    # spaces-view: (spec R63.2): from --spaces-view, else asked when the Herdr
    # app is found and there is a terminal to ask in. Without the app there is
    # nothing to group. A value already set is kept -- unless --spaces-view is
    # given and says otherwise, which writes over it: the flag is the one way
    # to change this key without opening the config, and a machine that
    # declined once could not be grouped by any later install without it.
    spaces_kept=$(config_value "$config" spaces-view)
    spaces_low=$(lower "$spaces_kept")
    # A kept value is put again only when this machine shows it did not take:
    # the app is here, there is a terminal, no sidebar sits in the app's home,
    # and the value is not project -- project needs no question, step 7
    # installs it. That is the second machine, and the install that could not
    # ask: the key says one thing and the app home another. Enter keeps it.
    spaces_ask_again=0
    [ -n "$spaces_kept" ] && [ -z "$spaces_view" ] && [ -n "$herdr_app" ] \
        && [ "$can_ask" -eq 1 ] && [ "$spaces_low" != project ] \
        && [ "$spaces_installed" -eq 0 ] && spaces_ask_again=1
    if [ -n "$spaces_kept" ] && [ -n "$spaces_view" ] && [ "$spaces_view" != "$spaces_low" ]; then
        set_config_value "$config" spaces-view "$spaces_view"
        step wrote "spaces-view: $spaces_view (from --spaces-view, was $spaces_kept)"
        if [ "$spaces_view" = herdr ]; then
            step note "an installed sidebar is left where it is; to go back to Herdr's own, with the app open: herdr-app do layout.switch '{\"name\":\"main\"}'"
        fi
    elif [ "$spaces_ask_again" -eq 1 ]; then
        read_spaces_view "$spaces_kept"
        if [ "$spaces_view_choice" = "$spaces_low" ]; then
            step kept "spaces-view: $spaces_kept (yours, asked again)"
            if ! is_spaces_view "$spaces_low"; then
                step warning "spaces-view: '$spaces_kept' is not one of ${spaces_view_names// /, }; the Spaces sidebar is left as Herdr ships it"
            fi
        else
            set_config_value "$config" spaces-view "$spaces_view_choice"
            step wrote "spaces-view: $spaces_view_choice (your choice, was $spaces_kept)"
        fi
    elif [ -n "$spaces_kept" ]; then
        step kept "spaces-view: $spaces_kept (yours)"
        if ! is_spaces_view "$spaces_low"; then
            step warning "spaces-view: '$spaces_kept' is not one of ${spaces_view_names// /, }; the Spaces sidebar is left as Herdr ships it"
        fi
    elif [ -n "$spaces_view" ]; then
        set_config_value "$config" spaces-view "$spaces_view"
        step wrote "spaces-view: $spaces_view (from --spaces-view)"
    elif [ -z "$herdr_app" ]; then
        :
    elif [ "$can_ask" -eq 0 ]; then
        step note "spaces-view: not set, and not asked (no terminal to ask in): the Spaces sidebar is left as Herdr ships it; run again with --spaces-view project to group it"
    else
        read_spaces_view
        set_config_value "$config" spaces-view "$spaces_view_choice"
        step wrote "spaces-view: $spaces_view_choice (your choice)"
    fi
    version=$(tr -d '\r\n' < "$playbook/VERSION")
    sed "s/{{VERSION}}/$version/g" "$playbook/templates/yngaiplaybookreadme.md" > "$ynga/README.md"
    step wrote ".yngaiplaybook/README.md (the folder explained, $version)"
fi

# 4. Exclude lines, only if missing; the 1.1.0 line goes.
exclude="$root/.bare/info/exclude"
mkdir -p "$(dirname "$exclude")"; touch "$exclude"
if grep -qxF /.claude/skills/orchestrate/ "$exclude"; then
    grep -vxF /.claude/skills/orchestrate/ "$exclude" > "$exclude.tmp" || true
    mv "$exclude.tmp" "$exclude"; step removed ".bare/info/exclude: /.claude/skills/orchestrate/"
fi
added=""
for line in /.claude/skills/yngorchestrator/ /.claude/agents/slice-worker.md; do
    grep -qxF "$line" "$exclude" || { printf '%s\n' "$line" >> "$exclude"; added="$added $line"; }
done
if [ -n "$added" ]; then step added ".bare/info/exclude:$added"; else step kept ".bare/info/exclude"; fi

# 5. Remove the 1.1.0 skill links from every worktree (links only; a real
# file is left with a warning), then link every worktree through yngshared,
# which must sit at the project root.
git --git-dir="$common" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r wt; do
    dir="$wt/.claude/skills/orchestrate"
    [ -d "$dir" ] || continue
    find "$dir" -mindepth 1 -maxdepth 1 -type l -delete
    if rmdir "$dir" 2>/dev/null; then step removed "$dir (old links)"
    else step warning "$dir holds real files; left in place"; fi
done
cp "$here/yngshared.sh" "$root/yngshared.sh"; chmod +x "$root/yngshared.sh"
if out=$("$root/yngshared.sh" --link --all 2>&1); then step linked "every worktree and the root .claude/ (yngshared --link --all)"
else
    printf '%s\n' "$out" | grep -E '^(warn|error|ERROR)' | sed 's/^/  /' || true
    step warning "yngshared reported problems above"
fi

# 6. The provider's tool, and only its tool (yngproviders R6.1), then the
# workflow states (R8.4) in the issues repo: --issues-repo, else the
# config's issues: value, else origin's repo (spec R31.3).
tool_problem=$(provider_tool_problem "$git_provider" "$git_host")
if [ -n "$tool_problem" ]; then step warning "$git_provider: $tool_problem"
else step checked "$(check_text "$git_provider") on $git_host"; fi
config_issues=$(config_value "$config" issues)
if [ "$skip_labels" = 1 ]; then step skipped "workflow states (--skip-labels)"
elif [ -n "$tool_problem" ]; then step skipped "workflow states (the $git_provider check above failed)"
elif [ -z "$issues_repo" ] && [ -n "$config_issues" ] && ! is_repo "$config_issues"; then
    step warning "workflow states skipped: the config's issues: '$config_issues' is not a $git_provider path ($(path_form "$git_provider"))"
else
    repo=${issues_repo:-${config_issues:-$origin_path}}
    if [ -z "$repo" ]; then step skipped "workflow states (no origin remote)"
    elif [ "$git_provider" = github ]; then github_states "$git_host" "$repo"
    elif [ "$git_provider" = gitlab ]; then gitlab_states "$git_host" "$repo"
    else bitbucket_states "$repo"; fi
fi

# 7. The yngv viewer, the yngboard command and yngresume, per user (not per
# project).
#
# yngv and yngboard go together: yngboard opens a board with yngv, and finds
# it beside itself (yngboard R9.8), so --skip-viewer leaves out both. It does
# not leave out yngresume (yngresume R10.2): yngresume opens nothing in a
# browser and never calls yngv, so nothing about it depends on the viewer.
# That is why bin_dir is made, and reported for PATH, outside the
# skip_viewer branch -- yngresume goes there either way, and its line prints
# either way.
#
# The person's shell startup file is theirs: when bin_dir is not on PATH,
# print the line.
mkdir -p "$bin_dir"
bin_full=$(cd "$bin_dir" && pwd)

if [ "$skip_viewer" = 1 ]; then step skipped "yngv and yngboard (--skip-viewer)"
else
    for tool in yngv yngboard; do install_bin_tool "$tool" "$bin_dir"; done
    step copied "yngv, yngboard -> $bin_full/"
fi

# yngresume, whichever way that went (yngresume R10.2). It needs herdr-core's
# hc to read this machine's terminals, and jq to read hc's JSON and Claude
# Code's sessions. A machine without either still installs it: a warning
# apiece, never a stop (yngresume R10.3), since a machine without herdr has
# nothing for yngresume to recover and the rest of the install is unaffected.
install_bin_tool yngresume "$bin_dir"
step copied "yngresume -> $bin_full/"
command -v hc >/dev/null 2>&1 || \
    step warning "hc not found: yngresume is installed, and will exit 1 until herdr-core's hc is on PATH (https://herdr.dev)"
command -v jq >/dev/null 2>&1 || \
    step warning "jq not found: yngresume is installed, and will exit 1 until jq is on PATH (it reads hc's JSON and Claude Code's sessions with it)"

# The user PATH, for whichever of the three went into bin_dir.
case ":$PATH:" in
    *":$bin_full:"*|*":$bin_full/:"*) step kept "$bin_full already on PATH" ;;
    *) step note "$bin_full is not on PATH; add this line to your shell's startup file (~/.bashrc, ~/.zshrc), then open a new terminal:"
       printf '             export PATH="%s:$PATH"\n' "$bin_full" ;;
esac

# 7b. The grouped Spaces sidebar in the Herdr app (spec R63.4), per user and
# not per project, when the config says project and the app is installed.
# Pure file writes, so it works whether or not the app's window is open: the
# mod into its home, then a layout cloned from the app's own main.json -- the
# version it is running, not one shipped here -- with its Spaces block
# pointed at the mod. Switching to it needs the window, so an app that is not
# running is told where to find it instead.
#
# Which mod depends on how that main.json draws its Spaces list, looked at on
# every install: up to Herdr app 0.1.18 a block of its own spaces mod, which
# yng-spaces stands in for; from 0.1.20 the sheet layout, whose sidebar is
# one sheet-side mod in parts, where yng-sheet-side stands in for the spaces
# part alone and the top, agents and foot parts stay on Herdr's sheet-side.
# A main.json of neither shape is left alone, and nothing is written.
spaces_effective=$(lower "$(config_value "$config" spaces-view)")
if [ "$spaces_effective" != project ]; then :
elif [ -z "$herdr_app" ]; then
    step skipped "Spaces sidebar: herdr-app not found (spaces-view: project; install the Herdr app, then run again)"
else
    main_layout="$app_home/layouts/main.json"
    our_layout="$app_home/layouts/yng-main.json"
    mod_name=""
    if [ ! -f "$main_layout" ]; then
        step skipped "Spaces sidebar: $main_layout not found (open the Herdr app once so it writes its home, then run again)"
    elif grep -Eq '"mod"[[:space:]]*:[[:space:]]*"spaces"' "$main_layout"; then
        mod_name=yng-spaces
        how="its sidebar on yng-spaces"
        # awk, not sed, and each line's own ending put back: GNU sed on
        # Git Bash reads in text mode and drops every CR, which would
        # rewrite the app's file as well as the one reference. Same
        # idiom as set_config_value above.
        layout_new=$(awk -v BINMODE=3 '
            { cr = sub(/\r$/, "") ? "\r" : "" }
            { gsub(/"mod"[ \t]*:[ \t]*"spaces"/, "\"mod\": \"yng-spaces\""); print $0 cr }
        ' "$main_layout"; echo .)
    else
        # The sheet shape spans lines ("mod" on one, "props" and "part" on
        # the next ones), so the file is read whole, CRs and all, and only
        # the "sheet-side" inside the one matching span is changed. awk
        # exits 1 when there is no such span. The file's last line ending,
        # or its absence, is kept, so both installers write the same bytes.
        last_nl=1; [ -n "$(tail -c 1 "$main_layout")" ] && last_nl=0
        if layout_new=$(awk -v BINMODE=3 -v last_nl="$last_nl" '
            { s = s (NR > 1 ? "\n" : "") $0 }
            END {
                sp = "[[:space:]]*"
                if (!match(s, "\"mod\"" sp ":" sp "\"sheet-side\"" sp "," sp "\"props\"" sp ":" sp "[{]" sp "\"part\"" sp ":" sp "\"spaces\"")) exit 1
                span = substr(s, RSTART, RLENGTH)
                sub(/"sheet-side"/, "\"yng-sheet-side\"", span)
                printf "%s%s", substr(s, 1, RSTART - 1) span substr(s, RSTART + RLENGTH), (last_nl ? "\n" : "")
            }
        ' "$main_layout" && echo .); then
            mod_name=yng-sheet-side
            how="its Spaces block on yng-sheet-side, the rest of its sidebar on Herdr's sheet-side"
        else
            step warning "Spaces sidebar: no Spaces block this install knows in $main_layout (neither a spaces mod nor sheet-side's spaces part); wrote nothing, the sidebar stays as Herdr ships it"
        fi
    fi
    if [ -n "$mod_name" ]; then
        mod_dir="$app_home/mods/$mod_name"
        shipped="$playbook/templates/herdr/$mod_name"
        mkdir -p "$mod_dir"
        cp "$shipped"/* "$mod_dir/"
        step copied "$mod_name mod -> $mod_dir/"
        # The trailing "." kept the command substitution from eating the
        # file's last newline; it goes here, and nothing else changes.
        printf '%s' "${layout_new%.}" > "$our_layout"
        step wrote "$our_layout (Herdr's main layout, $how)"
        # Ask a running window to show it. Only a window can be switched,
        # and herdr-app answers the console it was started from, not a
        # script: its reply cannot be read here (captured, it exits 0
        # having printed nothing, or panics on the closed pipe), so this is
        # sent and not checked, and the note below says the one command
        # that always works.
        "$herdr_app" do layout.switch '{"name":"yng-main"}' >/dev/null 2>&1 || true
        step note "to show it, with the Herdr app open: herdr-app do layout.switch '{\"name\":\"yng-main\"}' (Ctrl-Shift-L cycles layouts)"
        # Herdr never updates a clone, so the mod stays on the version it was
        # taken from: the one just installed, whichever shape it was for. Say
        # so when the app has moved on.
        base=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$shipped/mod.json" | head -1)
        app_version=$("$herdr_app" --version 2>/dev/null | head -1 | awk '{print $NF}')
        if [ -n "$base" ] && [ -n "$app_version" ] && [ "$base" != "$app_version" ]; then
            step note "Spaces sidebar: $mod_name built from Herdr $base, you run $app_version; it keeps working, but anything Herdr changed in its own Spaces sidebar since $base is not in it"
        fi
    fi
fi

# 8. herdr and the Herdr app, both optional (spec R56.5): one line each
# found, nothing written. The config's agent: key stays the person's.
[ -n "$herdr_app" ] && step found "Herdr app at $herdr_app (launcher: herdr-app; spaces-view: project groups its Spaces sidebar)"
[ -n "$herdr_cli" ] && step found "herdr CLI at $herdr_cli (launcher: herdr)"
if [ -z "$herdr_cli$herdr_app" ]; then
    step note "herdr not found: runs open in a new terminal window (herdr and the Herdr app are optional: https://herdr.dev)"
fi

echo
echo "Done. Next:"
echo "  - Set auto-promote (Gate 1) and your merge rules (Gate 2) in $config"
echo "  - Anywhere in the project, start Claude Code and run: /yngorchestrator <issue>; each run opens in its own instance"
echo "  - To pick up a run again: /yngorchestrator continue"
echo "  - To see where a run has got to, in any worktree: yngboard"
echo "  - To bring back agents a reboot lost: yngresume"
echo "  - After creating a new worktree, run this script again to link it."
