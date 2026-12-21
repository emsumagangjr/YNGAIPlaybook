#!/usr/bin/env bash
#
# yngresume - propose the agents this machine lost.
#
#   Name:     yngresume.sh
#   Version:  1.0.0
#   Created:  2026-12-21
#   Author:   Emeterio M. Sumagang Jr.
#   Company:  YNGSoftware (www.yngsoftware.com)
#
# macOS / Linux counterpart of yngresume.ps1. The two behave alike, message
# for message.
#
# DESCRIPTION
#   A reboot, a logout or a crash kills herdr-core's holder, and every
#   terminal it was keeping dies with it. Herdr restores the spaces, their
#   tabs and their folders, then recovers each kept terminal using its OSC
#   7577 resume command if it has one, or a shell if it does not. Claude
#   Code announces no such command, so every pane comes back a bare shell:
#   the spaces are right, the folders are right, and the agents are gone.
#
#   Nothing is lost with them - a session outlives the agent that was
#   reading it - but there is no way back to one except finding its id by
#   hand, once per space. yngresume finds the panes that lost their agent,
#   finds the sessions those panes could resume, and prints the proposal.
#
#   THIS BUILD ONLY LOOKS. It reads hc ls, hc get and Claude Code's
#   sessions folder, and that is all it does: it sends nothing, starts
#   nothing, and writes nothing anywhere. Confirming and resuming are the
#   other half of yngresume.
#
#   Stopping the holder before a planned restart (hc server stop) makes the
#   loss deliberate - EOF, expected drain, lost=0 in the core log, against
#   the stopped_by_restart, unexpected case - and restores no agents. It is
#   hygiene, not a fix.
#
# WHICH TERMINALS ARE PROPOSED
#   A terminal is a candidate when all four hold:
#
#       local             its address holds no /; <machine>/<id> is
#                         another machine's, and those are never offered
#       live              its state is live
#       lost its program  its argv is a shell carrying no program
#       not this pane     it is not the terminal yngresume runs in
#                         ($HC_TERMINAL_ID)
#
#   An argv is a shell carrying no program when its leader's file name,
#   without extension and folded for case, is one of pwsh, powershell,
#   cmd, bash, zsh, sh or fish, and nothing after the leader names a
#   program: every later element is either an option (it begins with - or
#   /) or the payload of a command switch (-Command, -c, /c, /k) that
#   begins with herdr-core's prompt shim,
#
#       $global:__hc_prompt
#
#   which is what herdr-core installs in a pane whose program it could not
#   bring back. The shim is matched by that prefix and not in full,
#   because the shim is herdr's to change between versions and a literal
#   match would quietly stop recognising lost panes after an upgrade -
#   failing in the direction that loses agents.
#
#   The agent field cannot carry this test: a pane running a live agent
#   inside a shell reports agent: pwsh.exe and status: null, exactly like
#   a lost one, so testing on it would offer a live run as lost. It is
#   read as an exclusion only - agent: claude-code is never a candidate.
#
# WHICH SESSIONS ARE PROPOSED
#   Claude Code keeps sessions at ~/.claude/projects/<slug>/<id>.jsonl.
#   A candidate's sessions are matched on the cwd recorded inside each
#   session, never on the folder name: the slug is used only as a fast
#   path, and every file it finds is confirmed by reading the cwd out of
#   the file's head. Paths are compared with separators and any trailing
#   separator normalised, and a drive-rooted path folded for case.
#
#   Only substantive sessions are offered: a session is substantive when
#   its head holds a user message that is more than local-command
#   machinery - prose the person typed, or a tool result from a turn that
#   ran. A session that is only a slash command and its output is a stub,
#   and a candidate with no substantive session is dropped rather than
#   shown. Size is not the test: the newest session in a worktree in daily
#   use is routinely a 2.8 KB /clear stub beside a 1.6 MB conversation.
#
#   The session proposed is the largest substantive one, not the newest.
#   Any others are listed under it, newest first, at most five, with a
#   line saying how many more there are.
#
# ENVIRONMENT
#   CLAUDE_CONFIG_DIR   Claude Code's own variable for where it keeps its
#                       configuration. Set, sessions are read from
#                       $CLAUDE_CONFIG_DIR/projects; unset, from
#                       ~/.claude/projects.
#   YNGRESUME_RECORDING A recording of one machine's terminals, in the
#                       yngresume/lost-panes/1 schema that
#                       docs/specs/yngresume/fixtures/ holds, read
#                       instead of asking hc. It exists so the proposal
#                       can be checked against a recorded machine whose
#                       state cannot be made again; it is read, never
#                       written, and hc is not called at all while it is
#                       set.
#
# REQUIREMENTS
#   - bash 3.2+ (the macOS default is fine), jq, sed, grep, head, tail.
#   - hc (herdr-core) on PATH, with its server running.
#   - Claude Code's sessions folder.
#
# INSTALL
#   yngorch installs it. By hand it is the two steps yngv takes:
#       cp yngresume.sh ~/.local/bin/yngresume
#       chmod +x ~/.local/bin/yngresume
#   with ~/.local/bin on PATH.
#
# RUN
#   yngresume       print the proposal
#   yngresume -h    show this help
#
#   It takes no positional argument, runs from any folder, and may be run
#   again at any time: a pane that holds a live agent is no longer a
#   candidate, so a second run proposes only what is still lost.
#
# EXIT
#   0  the proposal was printed
#   0  nothing was lost: one line saying so
#   1  hc is not on PATH, its server is not running, jq is not on PATH,
#      or the sessions folder does not exist
#   2  an argument was given; yngresume takes none

set -u

usage() {
    # Print the header comment block (lines 2 up to the first non-comment line).
    sed -n '2,/^[^#]/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'
}

die() {
    printf 'yngresume: %s\n' "$1" >&2
    exit "$2"
}

while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        *) printf 'yngresume: takes no argument, and was given: %s\n' "$1" >&2
           usage >&2
           exit 2 ;;
    esac
done

tab=$(printf '\t')

command -v jq >/dev/null 2>&1 || \
    die "jq not found on PATH - yngresume reads hc's JSON and Claude Code's sessions with it" 1

# ---------------------------------------------------------------- sessions
claude_home=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
projects="$claude_home/projects"
[ -d "$projects" ] || \
    die "no sessions folder at $projects - there is nothing to resume until Claude Code has run for this user" 1

# --------------------------------------------------------------- terminals
# One object per terminal: address, agent, cwd, state, where and argv. argv
# is hc get's, asked for only where it can decide something - a local, live
# terminal - so another machine's panes are listed and never read.
JQ_MERGE='
  (reduce .[] as $g ({}; .[$g.address] = $g.argv)) as $argvs
  | [ $lsj.terminals[]?
      | { address: .address,
          agent:   (.agent // ""),
          cwd:     (.cwd // ""),
          state:   (.state // ""),
          where:   (.where // ""),
          argv:    (($argvs[.address]) // []) } ]'

JQ_RECORDING='
  [ .terminals[]?
    | { address: .address,
        agent:   (.ls.agent // ""),
        cwd:     (.ls.cwd // .get.cwd // ""),
        state:   (.ls.state // ""),
        where:   (.ls.where // ""),
        argv:    (.get.argv // []) } ]'

# The terminal yngresume is itself running in, which is never a candidate.
# A recording is another machine at another moment, so no pane of this one
# is in it and nothing is excluded.
self=${HC_TERMINAL_ID:-}

if [ -n "${YNGRESUME_RECORDING:-}" ]; then
    recording=$YNGRESUME_RECORDING
    [ -f "$recording" ] || die "no recording at $recording" 1
    terminals=$(jq -c "$JQ_RECORDING" "$recording" 2>/dev/null) || terminals=""
    [ -n "$terminals" ] || die "the recording at $recording could not be read as terminals" 1
    self=""
else
    command -v hc >/dev/null 2>&1 || \
        die "hc not found on PATH - yngresume reads this machine's terminals from herdr-core" 1
    ls_json=$(hc ls --json 2>/dev/null) || ls_json=""
    [ -n "$ls_json" ] || \
        die "hc ls said nothing - herdr-core's server may not be running: start it with 'hc server start'" 1
    gets=""
    # jq is a native program on Windows, where it ends its lines with a
    # carriage return: an address that kept one is an address hc never had.
    for address in $(printf '%s' "$ls_json" \
        | jq -r '.terminals[]? | select((.address | test("/")) | not) | select(.state == "live") | .address' 2>/dev/null \
        | tr -d '\r'); do
        one=$(hc get "$address" --json 2>/dev/null | jq -c '{address: .address, argv: (.argv // [])}' 2>/dev/null) || one=""
        [ -n "$one" ] || continue
        gets="$gets$one
"
    done
    terminals=$(printf '%s' "$gets" | jq -cs --argjson lsj "$ls_json" "$JQ_MERGE" 2>/dev/null) || terminals=""
    [ -n "$terminals" ] || \
        die "hc ls could not be read as JSON - herdr-core's server may not be running: start it with 'hc server start'" 1
fi

# --------------------------------------------------------------- the rule
# R3.2's four tests, and R3.3's rule for an argv that lost its program. The
# payload of a command switch is herdr-core's prompt shim when it begins
# with one of the prefixes below: the shim is herdr's to change between
# versions, so it is matched by prefix and never in full.
JQ_CANDIDATES='
  def leaf: sub("^.*[\\\\/]"; "");
  def stem: leaf | sub("\\.[^.]*$"; "") | ascii_downcase;
  def is_shell: . as $x | ["pwsh","powershell","cmd","bash","zsh","sh","fish"] | index($x) != null;
  def is_shim: . as $p | any(["$global:__hc_prompt"][]; . as $q | $p | startswith($q));
  def carries_program:
    . as $argv
    | any(range(1; ($argv | length));
          . as $i
          | $argv[$i] as $element
          | if ($element | test("^[-/]")) then false
            elif ($argv[$i - 1] | test("^(-Command|-c|/c|/k)$"; "i")) then (($element | is_shim) | not)
            else true end);
  def lost_its_program:
    (length > 0) and ((.[0] | stem) | is_shell) and ((carries_program) | not);
  def space_of:
    if ((.where | length) > 0) then (.where | sub(" / [0-9]+$"; ""))
    else (.cwd | sub("[\\\\/]+$"; "") | leaf) end;

  . as $all
  | [ $all[] | select((.address | test("/")) | not) ] as $local
  | [ $local[]
      | select(.state == "live")
      | select(.address != $self)
      | select((.agent | stem) != "claude-code")
      | select(.argv | lost_its_program) ] as $candidates
  | (["local", ($local | length | tostring)] | join("\t")),
    (["lost",  ($candidates | length | tostring)] | join("\t")),
    ([ $all[] | select(.address | test("/")) | (.address | sub("/.*$"; "")) ]
     | group_by(.) | .[] | ["remote", .[0], (length | tostring)] | join("\t")),
    ($candidates[]
     | ["cand", .address, space_of, .cwd, (.cwd | gsub("\\\\"; "/") | ascii_downcase)]
     | join("\t"))'

# jq is a native program on Windows, where it ends its lines with a
# carriage return; nothing read out of it keeps one.
report=$(printf '%s' "$terminals" \
    | jq -r --arg self "$self" "$JQ_CANDIDATES" 2>/dev/null | tr -d '\r') || report=""

local_count=0
lost_count=0
remote_lines=""
candidate_lines=""
while IFS= read -r line; do
    [ -n "$line" ] || continue
    kind=${line%%$tab*}
    rest=${line#*$tab}
    case "$kind" in
        local)  local_count=$rest ;;
        lost)   lost_count=$rest ;;
        remote) remote_lines="$remote_lines$rest
" ;;
        cand)   candidate_lines="$candidate_lines$rest
" ;;
    esac
done <<EOF
$report
EOF

# ------------------------------------------------------------------ paths
# R4.3's normalisation: separators, a trailing separator, and case where the
# path is drive-rooted, which is the only shape whose case does not matter.
norm_path() {
    printf '%s\n' "$1" | awk '{
        s = $0
        gsub(/\\/, "/", s); gsub(/\/+/, "/", s); sub(/\/$/, "", s)
        if (s ~ /^[A-Za-z]:/) { s = tolower(s) }
        print s
    }'
}

# Claude Code's own encoding of a path into a folder name. A fast path only:
# every file it finds is confirmed against the cwd inside the file.
slug_for() {
    printf '%s\n' "$1" | awk '{ gsub(/[^A-Za-z0-9]/, "-"); print }'
}

# ---------------------------------------------------------- session heads
# One line per user message that says something, from the head of a session:
#   P<tab><text>   prose the person typed
#   C<tab></name>  a slash command, and its arguments
#   T<tab>         a tool result: a turn ran in this session
# Local-command machinery - the caveat, the command wrappers, a session
# reminder, a hook's output - is stripped before the verdict, so a session
# that is only a slash command and its output says nothing here.
JQ_SESSION='
  fromjson?
  | select(.type == "user")
  | select(.isMeta != true)
  | (.message.content) as $content
  | (if ($content | type) == "string" then $content
     elif ($content | type) == "array"
     then ([$content[] | select((type == "object") and .type == "text") | .text] | join("\n"))
     else "" end) as $text
  | (($content | type) == "array"
     and (any($content[]; (type == "object") and .type == "tool_result"))) as $tool
  | ($text
     | gsub("Caveat: The messages below were generated by the user while running local commands\\.[^\n]*"; ""; "im")
     | gsub("<system-reminder>.*?</system-reminder>"; ""; "im")
     | gsub("<local-command-stdout>.*?</local-command-stdout>"; ""; "im")
     | gsub("<local-command-stderr>.*?</local-command-stderr>"; ""; "im")
     | gsub("<user-prompt-submit-hook>.*?</user-prompt-submit-hook>"; ""; "im")
     | gsub("<command-message>.*?</command-message>"; ""; "im")
     | gsub("<command-args>.*?</command-args>"; ""; "im")
     | gsub("<command-name>.*?</command-name>"; ""; "im")
     | gsub("\\s+"; " ") | ltrimstr(" ") | rtrimstr(" ")) as $prose
  | ([$text | scan("<command-name>(.*?)</command-name>"; "im") | .[0]] | first) as $name
  | ([$text | scan("<command-args>(.*?)</command-args>"; "im") | .[0]] | first) as $args
  | (if ($prose | length) > 0 then ["P", $prose]
     elif $name != null then ["C", (($name + " " + ($args // "")) | gsub("\\s+"; " ") | ltrimstr(" ") | rtrimstr(" "))]
     elif $tool then ["T", ""]
     else empty end)
  | (.[0] + "\t" + (.[1] | if (length > 70) then (.[0:67] + "...") else . end))'

# The cwd recorded in a session's head, normalised as R4.3 normalises, with
# JSON's escaping undone. Reading the head is enough for this, so the scan
# stays cheap across files of any size.
file_cwd() {
    head -n 100 "$1" 2>/dev/null | awk '
        match($0, /"cwd":"([^"\\]|\\.)*"/) {
            s = substr($0, RSTART + 7, RLENGTH - 8)
            gsub(/\\\\/, "/", s); gsub(/\\\//, "/", s)
            gsub(/\/+/, "/", s); sub(/\/$/, "", s)
            if (s ~ /^[A-Za-z]:/) { s = tolower(s) }
            print s
            exit
        }'
}

# One line for a session whose folder is already confirmed, and nothing at
# all when it is a stub:
#   <size><tab><timestamp><tab><short id><tab><branch><tab><opening line>
emit_session() {
    local file=$1
    local verdicts opening branch size stamp id
    # The head is the first two hundred records, and of those only the
    # user ones are read: Claude Code writes one compact record per line,
    # so a line with no user record in it can be passed over without
    # parsing it. yngresume.ps1 passes over the same lines.
    verdicts=$(head -n 200 "$file" 2>/dev/null | grep '"type":"user"' \
        | jq -rR "$JQ_SESSION" 2>/dev/null | tr -d '\r') || verdicts=""
    printf '%s\n' "$verdicts" | grep -qE "^[PT]$tab" || return 0

    # The opening line is the first message the person typed. A session
    # whose work was all done for a slash command has none, and shows the
    # command that started it instead.
    opening=$(printf '%s\n' "$verdicts" | grep -m1 -E "^P$tab" | sed 's/^..//') || opening=""
    if [ -z "$opening" ]; then
        opening=$(printf '%s\n' "$verdicts" | grep -m1 -E "^C$tab" | sed 's/^..//') || opening=""
    fi
    branch=$(head -n 100 "$file" 2>/dev/null | grep -m1 -oE '"gitBranch":"([^"\\]|\\.)*"') || branch=""
    branch=${branch#\"gitBranch\":\"}
    branch=${branch%\"}
    size=$(wc -c < "$file" | tr -d ' ')
    stamp=$(grep -oE '"timestamp":"[^"]*"' "$file" 2>/dev/null | tail -1) || stamp=""
    stamp=${stamp#\"timestamp\":\"}
    stamp=${stamp%\"}
    [ -n "$stamp" ] || stamp="-"
    id=${file##*/}
    id=${id%.jsonl}
    printf '%s\t%s\t%s\t%s\t%s\n' "$size" "$stamp" "${id:0:8}" "$branch" "$opening"
}

# Every session on this machine against the folder it records, read once
# and only when a slug could not answer: the heads of a few hundred files
# are cheap, and reading them for every candidate in turn is not.
sessions_index=""
sessions_indexed=0
build_index() {
    [ "$sessions_indexed" -eq 0 ] || return 0
    sessions_indexed=1
    sessions_index=$(find "$projects" -mindepth 2 -maxdepth 2 -type f -name '*.jsonl' 2>/dev/null \
        | while IFS= read -r file; do
            [ -n "$file" ] || continue
            folder_cwd=$(file_cwd "$file") || continue
            [ -n "$folder_cwd" ] || continue
            printf '%s\t%s\n' "$folder_cwd" "$file"
        done)
}

# Every substantive session of one folder, into SESSIONS_OUT. The slug is
# the fast path and nothing more: every file it offers is confirmed against
# the cwd inside the file, and a slug that confirms nothing falls back to
# the whole index, as R4.2 requires.
SESSIONS_OUT=""
sessions_for() {
    local want slug_dir file entry
    want=$(norm_path "$1")
    SESSIONS_OUT=""
    slug_dir="$projects/$(slug_for "$1")"
    if [ -d "$slug_dir" ]; then
        SESSIONS_OUT=$(for file in "$slug_dir"/*.jsonl; do
            [ -f "$file" ] || continue
            [ "$(file_cwd "$file")" = "$want" ] || continue
            emit_session "$file"
        done)
    fi
    [ -n "$SESSIONS_OUT" ] && return 0

    build_index
    SESSIONS_OUT=$(printf '%s\n' "$sessions_index" | while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        [ "${entry%%$tab*}" = "$want" ] || continue
        emit_session "${entry#*$tab}"
    done)
}

# A folder's sessions are read once, however many panes came back on it.
cache_count=0
cache_value() {   # cache_value KEY  -> prints the cached value, or fails
    local at=1
    local key
    while [ "$at" -le "$cache_count" ]; do
        eval "key=\$cache_key_$at"
        if [ "$key" = "$1" ]; then
            eval "printf '%s' \"\$cache_val_$at\""
            return 0
        fi
        at=$((at + 1))
    done
    return 1
}
cache_put() {
    cache_count=$((cache_count + 1))
    eval "cache_key_$cache_count=\$1"
    eval "cache_val_$cache_count=\$2"
}

# ------------------------------------------------------------------ sizes
# Whole units with one decimal, worked out in integers so this script and
# yngresume.ps1 round the same way on every input.
human_size() {
    local bytes=$1
    if [ "$bytes" -lt 1024 ]; then
        printf '%s B' "$bytes"
        return
    fi
    if [ "$bytes" -lt 1048576 ]; then
        printf '%s.%s KB' "$((bytes / 1024))" "$(((bytes * 10 / 1024) % 10))"
        return
    fi
    if [ "$bytes" -lt 1073741824 ]; then
        printf '%s.%s MB' "$((bytes / 1048576))" "$(((bytes * 10 / 1048576) % 10))"
        return
    fi
    printf '%s.%s GB' "$((bytes / 1073741824))" "$(((bytes * 10 / 1073741824) % 10))"
}

# ---------------------------------------------------------- the proposal
proposal=""
proposed_count=0

while IFS= read -r candidate; do
    [ -n "$candidate" ] || continue
    address=${candidate%%$tab*}
    rest=${candidate#*$tab}
    space=${rest%%$tab*}
    rest=${rest#*$tab}
    cwd=${rest%%$tab*}

    if ! sessions=$(cache_value "$cwd"); then
        sessions_for "$cwd"
        sessions=$SESSIONS_OUT
        cache_put "$cwd" "$sessions"
    fi
    sessions=$(printf '%s' "$sessions" | grep -v '^$') || sessions=""
    [ -n "$sessions" ] || continue

    ordered=$(printf '%s\n' "$sessions" | LC_ALL=C sort -t"$tab" -k1,1nr -k3,3r)
    proposed=$(printf '%s\n' "$ordered" | sed -n 1p)
    others=$(printf '%s\n' "$ordered" | sed '1d' | LC_ALL=C sort -t"$tab" -k2,2r -k3,3r)

    proposed_count=$((proposed_count + 1))
    block=$(
        printf '%-49s  %s\n' "$space" "$address"
        branch=${proposed#*$tab}
        branch=${branch#*$tab}
        branch=${branch#*$tab}
        branch=${branch%%$tab*}
        if [ -n "$branch" ]; then
            printf '  %s   %s\n' "$cwd" "$branch"
        else
            printf '  %s\n' "$cwd"
        fi
        number=1
        printf '%s\n' "$proposed" "$others" | grep -v '^$' | while IFS= read -r session; do
            if [ "$number" -gt 6 ]; then
                break
            fi
            size=${session%%$tab*}
            field=${session#*$tab}
            stamp=${field%%$tab*}
            field=${field#*$tab}
            short=${field%%$tab*}
            field=${field#*$tab}
            opening=${field#*$tab}
            printf '  [%s] %s  %s  %s  "%s"\n' \
                "$number" "$short" "$(human_size "$size")" "${stamp%%T*}" "$opening"
            number=$((number + 1))
        done
        extra=$(printf '%s\n' "$others" | grep -c '^..*$')
        if [ "$extra" -gt 5 ]; then
            if [ "$extra" -eq 6 ]; then
                printf '  (1 more session in this folder)\n'
            else
                printf '  (%s more sessions in this folder)\n' "$((extra - 5))"
            fi
        fi
    )
    proposal="$proposal$block

"
done <<EOF
$(printf '%s' "$candidate_lines" | grep -v '^$' | LC_ALL=C sort -t"$tab" -k4,4 -k1,1)
EOF

remote_total=0
remote_names=""
while IFS= read -r remote; do
    [ -n "$remote" ] || continue
    name=${remote%%$tab*}
    count=${remote#*$tab}
    remote_total=$((remote_total + count))
    if [ -n "$remote_names" ]; then
        remote_names="$remote_names, $name"
    else
        remote_names=$name
    fi
done <<EOF
$(printf '%s' "$remote_lines" | grep -v '^$')
EOF

remote_line() {
    [ "$remote_total" -gt 0 ] || return 0
    printf '%s terminals on %s not offered: yngresume is local only\n' "$remote_total" "$remote_names"
}

if [ "$proposed_count" -eq 0 ]; then
    if [ "$lost_count" -eq 0 ]; then
        printf 'nothing to bring back: no terminal on this machine lost an agent\n'
    else
        printf 'nothing to bring back: %s terminals lost their program, and no folder of theirs has a session to resume\n' "$lost_count"
    fi
    remote_line
    exit 0
fi

printf 'yngresume: %s of %s local terminals lost their program; %s have a session to resume\n\n' \
    "$lost_count" "$local_count" "$proposed_count"
printf '%s' "$proposal"
remote_line
printf 'yngresume: nothing was sent - confirming and resuming are the other half of yngresume\n'
exit 0
