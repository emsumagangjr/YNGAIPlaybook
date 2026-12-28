<#
.SYNOPSIS
    Bring back the agents this machine lost.
.DESCRIPTION
    A reboot, a logout or a crash kills herdr-core's holder, and every
    terminal it was keeping dies with it. Herdr restores the spaces, their
    tabs and their folders, then recovers each kept terminal using its OSC
    7577 resume command if it has one, or a shell if it does not. Claude
    Code announces no such command, so every pane comes back a bare shell:
    the spaces are right, the folders are right, and the agents are gone.

    Nothing is lost with them - a session outlives the agent that was
    reading it - but there is no way back to one except finding its id by
    hand, once per space. yngresume finds the panes that lost their agent,
    finds the sessions those panes could resume, prints the whole proposal,
    asks about each pane in turn, and types the resume into the panes you
    confirmed.

    NOTHING IS SENT UNTIL YOU ANSWER. The whole proposal is printed first,
    so you see the scale before deciding anything; then each pane is asked
    for separately, in the order proposed, and Enter is no. Nothing is
    confirmed in bulk, and with no terminal to ask in it prints the
    proposal, says confirming needs a terminal, and sends nothing.

    Stopping the holder before a planned restart (hc server stop) makes the
    loss deliberate - EOF, expected drain, lost=0 in the core log, against
    the stopped_by_restart, unexpected case - and restores no agents. It is
    hygiene, not a fix.

    WHICH TERMINALS ARE PROPOSED
    A terminal is a candidate when all four hold:

        local             its address holds no /; <machine>/<id> is
                          another machine's, and those are never offered
        live              its state is live
        lost its program  its argv is a shell carrying no program
        not this pane     it is not the terminal yngresume runs in
                          ($env:HC_TERMINAL_ID)

    An argv is a shell carrying no program when its leader's file name,
    without extension and folded for case, is one of pwsh, powershell,
    cmd, bash, zsh, sh or fish, and nothing after the leader names a
    program: every later element is either an option or the payload of a
    command switch (-Command, -c, /c, /k) that begins with herdr-core's
    prompt shim,

        $global:__hc_prompt

    which is what herdr-core installs in a pane whose program it could not
    bring back. The shim is matched by that prefix and not in full,
    because the shim is herdr's to change between versions and a literal
    match would quietly stop recognising lost panes after an upgrade -
    failing in the direction that loses agents.

    An option and a cmd switch are two tests, not one character class. A
    leading - is an option on every platform. A leading / is a switch only
    under a cmd leader and only in a cmd switch's shape (/c, /k, /v:on,
    /?), because on macOS and Linux a leading / is an absolute program
    path: reading one as an option made a pane running a live agent read
    as lost, and a resume would then have been typed into a running agent.

    The agent field cannot carry this test: a pane running a live agent
    inside a shell reports agent: pwsh.exe and status: null, exactly like
    a lost one, so testing on it would offer a live run as lost. It is
    read as an exclusion only - agent: claude-code is never a candidate.

    WHICH SESSIONS ARE PROPOSED
    Claude Code keeps sessions at ~\.claude\projects\<slug>\<id>.jsonl.
    A candidate's sessions are matched on the cwd recorded inside each
    session, never on the folder name: the slug is used only as a fast
    path, and every file it finds is confirmed by reading the cwd out of
    the file's head. Paths are compared with separators and any trailing
    separator normalised, and a drive-rooted path folded for case.

    Only substantive sessions are offered: a session is substantive when
    its head holds a user message that is more than local-command
    machinery - prose the person typed, or a tool result from a turn that
    ran. A session that is only a slash command and its output is a stub,
    and a candidate with no substantive session is dropped rather than
    shown. Size is not the test: the newest session in a worktree in daily
    use is routinely a 2.8 KB /clear stub beside a 1.6 MB conversation.

    The session proposed is the largest substantive one, not the newest.
    Any others are listed under it, newest first, at most five, with a
    line saying how many more there are.

    Where several panes came back on one folder, that folder's sessions
    are DEALT OUT: the first pane is offered the largest, the second the
    next largest, and a pane the folder has run out of sessions for is
    dropped like one whose folder had none. One session is resumed at most
    once in a run, because resuming one conversation into several panes
    would leave several agents writing to one session file.

    HOW A CONFIRMED PANE IS RESUMED
    The resume is typed into the pane that is already there:

        hc send --if idle <address> "claude --resume <id> --name ""<name>"""

    It is always hc send and never hc run: the pane survived the holder's
    death in the right space on the right folder, and adopting a fresh
    terminal would leave the space holding two where one was wanted.

    THE SEND IS GATED ON --if idle, and is never fired unconditionally, so
    a pane that is mid-command refuses the text rather than receiving it
    behind whatever is running. A shell pane reports status: null and
    turn: 0 in hc ls, which suggested --if idle might match nothing; it
    was measured on 2026-12-28 and it matches (decisions.md, R12.1).

    --name carries the pane's space name, escaped for the shell the send
    lands in - backtick for pwsh and powershell, doubling for cmd,
    backslash for bash, zsh, sh and fish - so the prompt box, the tab and
    /resume all say which worktree the conversation belongs to.

    Remote Control is OFF unless -RemoteControl is passed. It makes a
    session reachable from outside this machine, nothing on disk records
    which runs had it, and guessing it on for ten sessions at once is not
    a default. The flag applies to every resume in the run.

    One send per confirmed pane, in the order proposed, each followed by
    one line. A send that fails is reported with hc's own message and the
    run goes on to the next: one failure never stops the others, and a run
    with any failure still exits 0. It sends and does not wait.

    It never fires by itself - not from yngorch, not from a shell profile,
    not from the Herdr app's start, not from the orchestrator. Relaunching
    several agents that will then act on repositories is a person's
    decision, and the moment it would fire is the moment they are still
    logging in.

    THE ANSWERS
    y resumes, n skips, q stops asking and resumes what was already
    confirmed, and a number picks a different session from that pane's
    list. ENTER IS N: a default of yes would make a held-down Enter
    relaunch every agent on the machine. An answer it does not recognise
    asks the same pane again, so a question is never skipped past.
.PARAMETER Help
    Show this help.
.PARAMETER RemoteControl
    Resume with Remote Control on, for every pane confirmed in this run.
    Off unless this is passed. --remote-control is accepted too, so the
    yngresume.cmd shim and yngresume.sh take the same word.
.EXAMPLE
    yngresume
    Propose every pane that lost its agent, ask about each in turn, and
    resume the ones confirmed.
.EXAMPLE
    yngresume -RemoteControl
    The same, with Remote Control on for every pane confirmed.
.NOTES
    Name:         yngresume
    Version:      1.0.0
    Created:      2026-12-21
    Author:       Emeterio M. Sumagang Jr.
    Company:      YNGSoftware (www.yngsoftware.com)

    Windows counterpart of yngresume.sh. The two behave alike, message for
    message.

    REQUIREMENTS
    - Windows PowerShell 5.1 or PowerShell 7+.
    - hc (herdr-core) on PATH, with its server running.
    - Claude Code's sessions folder.

    INSTALL
    yngorch installs it: yngresume.ps1 and a yngresume.cmd shim beside
    yngv and yngboard in -BinDir, which it puts on your user PATH.

    ENVIRONMENT
    CLAUDE_CONFIG_DIR   Claude Code's own variable for where it keeps its
                        configuration. Set, sessions are read from
                        $env:CLAUDE_CONFIG_DIR\projects; unset, from
                        ~\.claude\projects.
    YNGRESUME_RECORDING A recording of one machine's terminals, in the
                        yngresume/lost-panes/1 schema that
                        docs\specs\yngresume\fixtures\ holds, read
                        instead of asking hc. It exists so the proposal
                        can be checked against a recorded machine whose
                        state cannot be made again; it is read, never
                        written, and hc is not called at all while it is
                        set. A recording is another machine at another
                        moment, so a run that reads one PROPOSES AND
                        STOPS: it asks nothing and sends nothing, and the
                        addresses in it are never sent to.

    RUN
    It takes no positional argument, runs from any folder, and may be run
    again at any time: a pane that holds a live agent is no longer a
    candidate, so a second run proposes only what is still lost.

    EXIT
    0  the proposal was printed, and every confirmed resume was sent -
       including when nothing was confirmed, and when a send failed
    0  nothing was lost: one line saying so
    1  hc is not on PATH, its server is not running, or the sessions
       folder does not exist
    2  an argument it does not take
#>
[CmdletBinding()]
param(
    [Alias('h')]
    [switch]$Help,

    # R8.3: off unless passed, and then it applies to every resume in the
    # run rather than to one candidate.
    [switch]$RemoteControl,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Rest
)

# One line, on standard error, then the exit code: the whole of what this
# script says when it cannot make a proposal.
function Stop-Yngresume([string]$Message, [int]$Code) {
    [Console]::Error.WriteLine("yngresume: $Message")
    exit $Code
}

if ($Help -or ($Rest -and @('-h', '-help', '--help', '-?', '/?') -contains $Rest[0])) {
    Get-Help -Full $PSCommandPath
    exit 0
}

# The yngresume.cmd shim passes its words through untouched, so the flag
# arrives spelled the way yngresume.sh spells it. Take it either way, and
# refuse everything else.
$remoteControl = [bool]$RemoteControl
if ($Rest) {
    $left = @()
    foreach ($word in $Rest) {
        if ($word -eq '--remote-control') { $remoteControl = $true } else { $left += $word }
    }
    $Rest = $left
}
if ($Rest) {
    # The message and the usage, both on standard error, as yngresume.sh does.
    [Console]::Error.WriteLine("yngresume: takes no argument, and was given: $($Rest[0])")
    [Console]::Error.Write((Get-Help -Full $PSCommandPath | Out-String))
    exit 2
}

$ErrorActionPreference = 'Stop'

# Every space name this playbook builds carries a middle dot, and Windows
# PowerShell writes its output in the OEM code page, which turns that dot
# into a different character: the pane a run says it resumed would then be
# named one way here and another way in yngresume.sh, against R2.1. The
# text sent to hc is a process argument and was never affected; this is
# what the person reads. Guarded, because there is not always a console to
# set it on.
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

# ---------------------------------------------------------------- sessions
$claudeHome = if ([string]::IsNullOrWhiteSpace($env:CLAUDE_CONFIG_DIR)) {
    Join-Path $HOME '.claude'
} else {
    $env:CLAUDE_CONFIG_DIR
}
$projects = Join-Path $claudeHome 'projects'
if (-not (Test-Path -LiteralPath $projects -PathType Container)) {
    Stop-Yngresume "no sessions folder at $projects - there is nothing to resume until Claude Code has run for this user" 1
}

# --------------------------------------------------------------- terminals
# One object per terminal: address, agent, cwd, state, where and argv. argv
# is hc get's, asked for only where it can decide something - a local, live
# terminal - so another machine's panes are listed and never read.
function New-Terminal($Address, $Agent, $Cwd, $State, $Where, $Argv) {
    $elements = @()
    if ($null -ne $Argv) { $elements = @($Argv | ForEach-Object { [string]$_ }) }
    [pscustomobject]@{
        address = [string]$Address
        agent   = [string]$Agent
        cwd     = [string]$Cwd
        state   = [string]$State
        where   = [string]$Where
        argv    = $elements
    }
}

# A native command's output, with its own errors dropped rather than turned
# into error records: hc saying nothing is an answer this script reads, not
# a failure to stop on.
function Invoke-Hc([string[]]$Arguments) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'SilentlyContinue'
    $out = & hc @Arguments 2>$null | Out-String
    $ErrorActionPreference = $previous
    return [string]$out
}

# The terminal yngresume is itself running in, which is never a candidate.
# A recording is another machine at another moment, so no pane of this one
# is in it and nothing is excluded.
$self = [string]$env:HC_TERMINAL_ID
$terminals = @()

if (-not [string]::IsNullOrWhiteSpace($env:YNGRESUME_RECORDING)) {
    $recording = $env:YNGRESUME_RECORDING
    if (-not (Test-Path -LiteralPath $recording -PathType Leaf)) {
        Stop-Yngresume "no recording at $recording" 1
    }
    try {
        $recorded = (Get-Content -LiteralPath $recording -Raw) | ConvertFrom-Json
    } catch {
        Stop-Yngresume "the recording at $recording could not be read as terminals" 1
    }
    $terminals = @(foreach ($one in @($recorded.terminals)) {
        $cwd = if ($one.ls.cwd) { $one.ls.cwd } else { $one.get.cwd }
        New-Terminal $one.address $one.ls.agent $cwd $one.ls.state $one.ls.where $one.get.argv
    })
    $self = ''
} else {
    if (-not (Get-Command hc -ErrorAction SilentlyContinue)) {
        Stop-Yngresume "hc not found on PATH - yngresume reads this machine's terminals from herdr-core" 1
    }
    $listed = Invoke-Hc @('ls', '--json')
    if ([string]::IsNullOrWhiteSpace($listed)) {
        Stop-Yngresume "hc ls said nothing - herdr-core's server may not be running: start it with 'hc server start'" 1
    }
    try {
        $listing = $listed | ConvertFrom-Json
    } catch {
        Stop-Yngresume "hc ls could not be read as JSON - herdr-core's server may not be running: start it with 'hc server start'" 1
    }
    $terminals = @(foreach ($one in @($listing.terminals)) {
        $argv = @()
        if (([string]$one.address) -notmatch '/' -and $one.state -eq 'live') {
            $read = Invoke-Hc @('get', [string]$one.address, '--json')
            if (-not [string]::IsNullOrWhiteSpace($read)) {
                try {
                    $got = $read | ConvertFrom-Json
                    if ($got.argv) { $argv = @($got.argv) }
                } catch {
                    $argv = @()
                }
            }
        }
        New-Terminal $one.address $one.agent $one.cwd $one.state $one.where $argv
    })
}

# --------------------------------------------------------------- the rule
# R3.2's four tests, and R3.3's rule for an argv that lost its program. The
# payload of a command switch is herdr-core's prompt shim when it begins
# with one of the prefixes below: the shim is herdr's to change between
# versions, so it is matched by prefix and never in full.
#
# An option and a cmd switch are two tests, not one character class. A
# leading - is an option on every platform; a leading / is a switch only
# under a cmd leader and only in a cmd switch's shape (/c, /k, /v:on, /?).
# On macOS and Linux a leading / is an absolute program path, so reading
# one as an option made a pane running a live agent read as lost - which
# is what R3.4 exists to prevent, and what the send below would have typed
# a resume into.
$Shells = @('pwsh', 'powershell', 'cmd', 'bash', 'zsh', 'sh', 'fish')
$ShimPrefixes = @('$global:__hc_prompt')
$CmdSwitch = '^/[A-Za-z?]([:=][A-Za-z0-9]+)?$'

# ASCII only, as jq's ascii_downcase is, so this script and yngresume.sh
# fold the same letters and no others (R5.6).
function ConvertTo-AsciiLower([string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    return [regex]::Replace($Text, '[A-Z]', { param($m) $m.Value.ToLowerInvariant() })
}

function Get-Stem([string]$Path) {
    if ([string]::IsNullOrEmpty($Path)) { return '' }
    $leaf = $Path -replace '^.*[\\/]', ''
    $leaf = $leaf -replace '\.[^.]*$', ''
    return (ConvertTo-AsciiLower $leaf)
}

function Test-LostItsProgram([string[]]$Argv) {
    if (-not $Argv -or $Argv.Count -eq 0) { return $false }
    if ($Shells -notcontains (Get-Stem $Argv[0])) { return $false }
    $cmdLeader = (Get-Stem $Argv[0]) -eq 'cmd'
    for ($i = 1; $i -lt $Argv.Count; $i++) {
        $element = [string]$Argv[$i]
        if ($element.StartsWith('-', [System.StringComparison]::Ordinal)) { continue }
        if ($cmdLeader -and $element -match $CmdSwitch) { continue }
        if ([string]$Argv[$i - 1] -match '^(-Command|-c|/c|/k)$') {
            $shim = $false
            foreach ($prefix in $ShimPrefixes) {
                if ($element.StartsWith($prefix, [System.StringComparison]::Ordinal)) { $shim = $true }
            }
            if ($shim) { continue }
        }
        return $false   # this element names a program, so the pane kept one
    }
    return $true
}

function Get-SpaceName($Terminal) {
    if (-not [string]::IsNullOrEmpty($Terminal.where)) {
        return ($Terminal.where -replace ' / [0-9]+$', '')
    }
    return (($Terminal.cwd -replace '[\\/]+$', '') -replace '^.*[\\/]', '')
}

$here = @($terminals | Where-Object { $_.address -notmatch '/' })
$remote = @($terminals | Where-Object { $_.address -match '/' })
$candidates = @($here | Where-Object {
    $_.state -eq 'live' -and
    $_.address -ne $self -and
    (Get-Stem $_.agent) -ne 'claude-code' -and
    (Test-LostItsProgram $_.argv)
})

# ------------------------------------------------------------------ paths
# R4.3's normalisation: separators, a trailing separator, and case where the
# path is drive-rooted, which is the only shape whose case does not matter.
function Get-NormalPath([string]$Path) {
    $normalised = $Path -replace '\\', '/'
    $normalised = $normalised -replace '/+', '/'
    $normalised = $normalised -replace '/$', ''
    if ($normalised -match '^[A-Za-z]:') { $normalised = $normalised.ToLowerInvariant() }
    return $normalised
}

# Claude Code's own encoding of a path into a folder name. A fast path only:
# every file it finds is confirmed against the cwd inside the file.
function Get-Slug([string]$Path) {
    return ($Path -replace '[^A-Za-z0-9]', '-')
}

# --------------------------------------------------------- session heads
$RegexOptions = [System.Text.RegularExpressions.RegexOptions]::Singleline -bor
                [System.Text.RegularExpressions.RegexOptions]::IgnoreCase

# Local-command machinery - the caveat, the command wrappers, a session
# reminder, a hook's output - says nothing about what a session holds, so
# it is stripped before a message is judged.
$Machinery = @(
    'Caveat: The messages below were generated by the user while running local commands\.[^\n]*',
    '<system-reminder>.*?</system-reminder>',
    '<local-command-stdout>.*?</local-command-stdout>',
    '<local-command-stderr>.*?</local-command-stderr>',
    '<user-prompt-submit-hook>.*?</user-prompt-submit-hook>',
    '<command-message>.*?</command-message>',
    '<command-args>.*?</command-args>',
    '<command-name>.*?</command-name>'
)

function Get-Prose([string]$Text) {
    $stripped = $Text
    foreach ($pattern in $Machinery) {
        $stripped = [regex]::Replace($stripped, $pattern, '', $RegexOptions)
    }
    return ([regex]::Replace($stripped, '\s+', ' ')).Trim()
}

# Trimmed by CODEPOINT, as jq's length and slice count codepoints, and not
# by the UTF-16 code units .NET counts: an opening line carrying an emoji
# or any other character outside the basic plane would otherwise be cut at
# a different place here than in yngresume.sh, and could be cut through the
# middle of a surrogate pair (R5.6).
function Limit-Line([string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    $utf32 = [System.Text.Encoding]::UTF32.GetBytes($Text)
    if (($utf32.Length / 4) -le 70) { return $Text }
    return ([System.Text.Encoding]::UTF32.GetString($utf32, 0, 67 * 4) + '...')
}

# The cwd and the branch a session records, read out of its head. Reading
# the head is enough for this, so the scan stays cheap across files of any
# size.
function Get-SessionHead([string]$File) {
    $head = [pscustomobject]@{ cwd = ''; branch = '' }
    $number = 0
    foreach ($line in [System.IO.File]::ReadLines($File)) {
        $number++
        if ($number -gt 100) { break }
        if ($head.cwd -eq '') {
            $match = [regex]::Match($line, '"cwd":"((?:[^"\\]|\\.)*)"')
            if ($match.Success) {
                $value = $match.Groups[1].Value -replace '\\\\', '/' -replace '\\/', '/'
                $value = $value -replace '/+', '/'
                $value = $value -replace '/$', ''
                if ($value -match '^[A-Za-z]:') { $value = $value.ToLowerInvariant() }
                $head.cwd = $value
            }
        }
        if ($head.branch -eq '') {
            $match = [regex]::Match($line, '"gitBranch":"((?:[^"\\]|\\.)*)"')
            if ($match.Success) { $head.branch = $match.Groups[1].Value }
        }
    }
    return $head
}

# What a session's head says it holds: the first message the person typed,
# the command that started it, and whether anything in it is more than
# local-command machinery.
function Get-SessionSense([string]$File) {
    $sense = [pscustomobject]@{ substantive = $false; prose = ''; command = '' }
    $number = 0
    foreach ($line in [System.IO.File]::ReadLines($File)) {
        $number++
        if ($number -gt 200) { break }
        # Claude Code writes one compact record per line, so a line with no
        # user record in it can be passed over without parsing it.
        # yngresume.sh passes over the same lines.
        if ($line -notmatch '"type":"user"') { continue }
        try { $record = $line | ConvertFrom-Json } catch { continue }
        if ($record.type -ne 'user') { continue }
        if ($record.isMeta -eq $true) { continue }

        $content = $record.message.content
        $text = ''
        $tool = $false
        if ($content -is [string]) {
            $text = $content
        } elseif ($null -ne $content) {
            $parts = @()
            foreach ($block in @($content)) {
                if ($null -eq $block) { continue }
                if ($block.type -eq 'text') { $parts += [string]$block.text }
                if ($block.type -eq 'tool_result') { $tool = $true }
            }
            $text = ($parts -join "`n")
        }

        $prose = Get-Prose $text
        if ($prose.Length -gt 0) {
            $sense.substantive = $true
            if ($sense.prose -eq '') { $sense.prose = Limit-Line $prose }
        } else {
            $name = [regex]::Match($text, '<command-name>(.*?)</command-name>', $RegexOptions)
            if ($name.Success) {
                if ($sense.command -eq '') {
                    $arguments = [regex]::Match($text, '<command-args>(.*?)</command-args>', $RegexOptions)
                    $whole = ($name.Groups[1].Value + ' ' + $arguments.Groups[1].Value)
                    $sense.command = Limit-Line (([regex]::Replace($whole, '\s+', ' ')).Trim())
                }
            } elseif ($tool) {
                $sense.substantive = $true
            }
        }
        if ($sense.substantive -and $sense.prose -ne '') { break }
    }
    return $sense
}

# The last record's timestamp comes out of a bounded tail, not out of the
# whole file: a session in daily use runs to megabytes, and reading every
# one of them end to end cost 96 s on a 110-file tree. The window holds the
# last record of any session Claude Code writes; a file whose last record
# somehow sits outside it falls back to the whole file.
$StampWindow = 65536
function Get-LastStamp([string]$File) {
    $text = ''
    $stream = [System.IO.File]::Open($File, [System.IO.FileMode]::Open,
        [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    try {
        $from = [math]::Max(0L, $stream.Length - $StampWindow)
        [void]$stream.Seek($from, [System.IO.SeekOrigin]::Begin)
        $want = [int]($stream.Length - $from)
        if ($want -gt 0) {
            $buffer = New-Object byte[] $want
            $read = $stream.Read($buffer, 0, $want)
            # A window that begins mid-character decodes with a
            # replacement character in front of it, which no timestamp
            # match can run through.
            $text = [System.Text.Encoding]::UTF8.GetString($buffer, 0, $read)
        }
    } finally {
        $stream.Dispose()
    }
    $matched = [regex]::Matches($text, '"timestamp":"([^"]*)"')
    if ($matched.Count -gt 0) { return $matched[$matched.Count - 1].Groups[1].Value }

    $stamp = '-'
    foreach ($line in [System.IO.File]::ReadLines($File)) {
        $all = [regex]::Matches($line, '"timestamp":"([^"]*)"')
        if ($all.Count -gt 0) { $stamp = $all[$all.Count - 1].Groups[1].Value }
    }
    return $stamp
}

# One record for a session whose folder is already confirmed, and nothing
# at all when it is a stub.
function Get-Session([string]$File) {
    # The id goes into a command typed at a shell prompt, so a file name
    # that is not one of Claude Code's session ids is dropped rather than
    # passed on. Every session id is a UUID; nothing else is accepted.
    $id = [System.IO.Path]::GetFileNameWithoutExtension($File)
    if ($id -notmatch '^[0-9A-Za-z][0-9A-Za-z._-]*$') { return $null }
    $sense = Get-SessionSense $File
    if (-not $sense.substantive) { return $null }
    # The opening line is the first message the person typed. A session
    # whose work was all done for a slash command has none, and shows the
    # command that started it instead.
    $opening = if ($sense.prose -ne '') { $sense.prose } else { $sense.command }
    return [pscustomobject]@{
        size    = [long](Get-Item -LiteralPath $File).Length
        stamp   = Get-LastStamp $File
        short   = $(if ($id.Length -ge 8) { $id.Substring(0, 8) } else { $id })
        id      = $id
        branch  = (Get-SessionHead $File).branch
        opening = $opening
    }
}

# A map keyed the way yngresume.sh keys one: by the bytes of the key, and
# not by PowerShell's default, which folds case. R4.3 folds the case of a
# drive-rooted path and of nothing else, so on macOS and Linux two folders
# differing only in case are two folders here as they are there (R5.6).
function New-OrdinalMap {
    return [System.Collections.Hashtable]::new([System.StringComparer]::Ordinal)
}

# Every session on this machine against the folder it records, read once
# and only when a slug could not answer: the heads of a few hundred files
# are cheap, and reading them for every candidate in turn is not.
$script:SessionIndex = $null
function Get-SessionIndex {
    if ($null -ne $script:SessionIndex) { return $script:SessionIndex }
    $index = New-OrdinalMap
    foreach ($file in Get-ChildItem -LiteralPath $projects -Directory -ErrorAction SilentlyContinue |
                      ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Filter '*.jsonl' -File -ErrorAction SilentlyContinue }) {
        $cwd = (Get-SessionHead $file.FullName).cwd
        if ($cwd -eq '') { continue }
        if (-not $index.ContainsKey($cwd)) { $index[$cwd] = @() }
        $index[$cwd] += $file.FullName
    }
    $script:SessionIndex = $index
    return $script:SessionIndex
}

# Every substantive session of one folder. The slug is the fast path and
# nothing more: every file it offers is confirmed against the cwd inside
# the file, and a slug that confirms nothing falls back to the whole index,
# as R4.2 requires.
function Get-SessionsFor([string]$Cwd) {
    $want = Get-NormalPath $Cwd
    $found = @()
    $slug = Join-Path $projects (Get-Slug $Cwd)
    if (Test-Path -LiteralPath $slug -PathType Container) {
        foreach ($file in Get-ChildItem -LiteralPath $slug -Filter '*.jsonl' -File -ErrorAction SilentlyContinue) {
            # -cne, not -ne: the comparison is case-sensitive, as the one
            # in yngresume.sh is, and R4.3 has already folded the case of
            # the only shape whose case does not matter.
            if ((Get-SessionHead $file.FullName).cwd -cne $want) { continue }
            $session = Get-Session $file.FullName
            if ($null -ne $session) { $found += $session }
        }
    }
    if ($found.Count -gt 0) { return $found }

    $index = Get-SessionIndex
    if ($index.ContainsKey($want)) {
        foreach ($file in $index[$want]) {
            $session = Get-Session $file
            if ($null -ne $session) { $found += $session }
        }
    }
    return $found
}

# ------------------------------------------------------------------ sizes
# Whole units with one decimal, worked out in integers so this script and
# yngresume.sh round the same way on every input.
function Format-Size([long]$Bytes) {
    foreach ($unit in @(@(1073741824L, 'GB'), @(1048576L, 'MB'), @(1024L, 'KB'))) {
        if ($Bytes -ge $unit[0]) {
            $whole = [long][math]::Floor($Bytes / $unit[0])
            $tenth = [long]([math]::Floor($Bytes * 10 / $unit[0]) % 10)
            return "$whole.$tenth $($unit[1])"
        }
    }
    return "$Bytes B"
}

# Ordinal, so this script and yngresume.sh under LC_ALL=C order alike.
function Sort-Ordinal([string[]]$Keys) {
    $list = [System.Collections.Generic.List[string]]::new()
    foreach ($key in $Keys) { [void]$list.Add($key) }
    $list.Sort([System.StringComparer]::Ordinal)
    return $list
}

# ---------------------------------------------------------- the proposal
# Rows are ordered by folder and then by address, so the panes that came
# back on one worktree sit together - which is also what lets a folder's
# sessions be dealt out across them in the order they are shown. The
# ordering key folds ASCII letters only, as jq's ascii_downcase does, so
# this script and yngresume.sh take the same order (R5.6).
$rows = New-OrdinalMap
$keys = @()
foreach ($candidate in $candidates) {
    $key = (ConvertTo-AsciiLower ($candidate.cwd -replace '\\', '/')) + "`t" + $candidate.address
    $rows[$key] = $candidate
    $keys += $key
}

$cache = New-OrdinalMap
$dealt = New-OrdinalMap
$proposal = @()
$proposedCount = 0
$order = @()

foreach ($key in (Sort-Ordinal $keys)) {
    $candidate = $rows[$key]
    $folder = Get-NormalPath $candidate.cwd
    if (-not $cache.ContainsKey($folder)) {
        $cache[$folder] = @(Get-SessionsFor $candidate.cwd)
        $dealt[$folder] = 0
    }
    $sessions = @($cache[$folder])
    if ($sessions.Count -eq 0) { continue }

    # The largest substantive session is the one proposed, not the newest;
    # the others are listed newest first. Both orders are taken on an
    # ordinal key, so they are the orders yngresume.sh takes under LC_ALL=C.
    # The index keeps the key unique where two sessions agree on both parts.
    $bySizeKey = New-OrdinalMap
    $tie = 0
    foreach ($session in $sessions) {
        $tie++
        $bySizeKey[('{0:D20}' -f $session.size) + "`t" + $session.short + "`t" + $tie] = $session
    }
    $bySize = @(Sort-Ordinal @($bySizeKey.Keys) | ForEach-Object { $bySizeKey[$_] })
    [array]::Reverse($bySize)

    # R5.3, and the shared-folder rule: the k-th pane on a folder takes the
    # k-th largest of its sessions, so one session is never proposed to two
    # panes. A pane the folder has run out of sessions for is dropped, like
    # one whose folder had none at all (R4.5).
    $take = [int]$dealt[$folder]
    if ($take -ge $bySize.Count) { continue }
    $dealt[$folder] = $take + 1
    $proposed = $bySize[$take]

    # R5.4: the folder's other conversations, newest first, so a person who
    # recognises one can pick it by number.
    $byStampKey = New-OrdinalMap
    $tie = 0
    for ($at = 0; $at -lt $bySize.Count; $at++) {
        # By position, not by id, so a folder holding two files of the
        # same name under two slugs still loses exactly the one dealt.
        if ($at -eq $take) { continue }
        $tie++
        $byStampKey[$bySize[$at].stamp + "`t" + $bySize[$at].short + "`t" + $tie] = $bySize[$at]
    }
    $others = @(Sort-Ordinal @($byStampKey.Keys) | ForEach-Object { $byStampKey[$_] })
    [array]::Reverse($others)
    $shown = @(@($proposed) + $others | Select-Object -First 6)

    $proposedCount++
    $order += [pscustomobject]@{
        space    = (Get-SpaceName $candidate)
        address  = $candidate.address
        shell    = (Get-Stem $candidate.argv[0])
        sessions = $shown
    }

    $proposal += ('{0,-49}  {1}' -f (Get-SpaceName $candidate), $candidate.address)
    if ($proposed.branch -ne '') {
        $proposal += ('  {0}   {1}' -f $candidate.cwd, $proposed.branch)
    } else {
        $proposal += ('  {0}' -f $candidate.cwd)
    }
    $number = 1
    foreach ($session in $shown) {
        $proposal += ('  [{0}] {1}  {2}  {3}  "{4}"' -f `
            $number, $session.short, (Format-Size $session.size), ($session.stamp -split 'T')[0], $session.opening)
        $number++
    }
    if ($others.Count -gt 5) {
        if ($others.Count -eq 6) {
            $proposal += '  (1 more session in this folder)'
        } else {
            $proposal += ('  ({0} more sessions in this folder)' -f ($others.Count - 5))
        }
    }
    $proposal += ''
}

$remoteTotal = 0
$remoteNames = @()
foreach ($name in (Sort-Ordinal @($remote | ForEach-Object { ($_.address -replace '/.*$', '') } | Select-Object -Unique))) {
    $remoteTotal += @($remote | Where-Object { ($_.address -replace '/.*$', '') -eq $name }).Count
    $remoteNames += $name
}

function Write-RemoteLine {
    if ($remoteTotal -le 0) { return }
    Write-Output ('{0} terminals on {1} not offered: yngresume is local only' -f $remoteTotal, ($remoteNames -join ', '))
}

if ($proposedCount -eq 0) {
    if ($candidates.Count -eq 0) {
        Write-Output 'nothing to bring back: no terminal on this machine lost an agent'
    } else {
        Write-Output ('nothing to bring back: {0} terminals lost their program, and no folder of theirs has a session to resume' -f $candidates.Count)
    }
    Write-RemoteLine
    exit 0
}

Write-Output ('yngresume: {0} of {1} local terminals lost their program; {2} have a session to resume' -f `
    $candidates.Count, $here.Count, $proposedCount)
Write-Output ''
foreach ($line in $proposal) { Write-Output $line }
Write-RemoteLine

# --------------------------------------------------------------- the name
# R8.2: the name is escaped for the shell the send lands in, which is the
# pane's own shell and not the one yngresume is running in.
function ConvertTo-ShellName([string]$Name, [string]$ShellStem) {
    if ($ShellStem -eq 'pwsh' -or $ShellStem -eq 'powershell') {
        return $Name.Replace('`', '``').Replace('"', '`"').Replace('$', '`$')
    }
    if ($ShellStem -eq 'cmd') {
        return $Name.Replace('"', '""')
    }
    return $Name.Replace('\', '\\').Replace('"', '\"').Replace('$', '\$').Replace('`', '\`')
}

# ------------------------------------------------------------ confirming
# R9.3: a recording is another machine at another moment. Its addresses
# are not this machine's, so a run that read one proposes and stops, and
# hc stays uncalled for the whole run.
if (-not [string]::IsNullOrWhiteSpace($env:YNGRESUME_RECORDING)) {
    Write-Output 'yngresume: a recording was read, not this machine - nothing was asked and nothing was sent'
    exit 0
}

# R6.5: with no terminal to ask in it never falls back to resuming unasked.
if ([Console]::IsInputRedirected) {
    Write-Output 'yngresume: confirming needs a terminal - nothing was sent'
    exit 0
}

$confirmed = @()
$stopped = $false
foreach ($row in $order) {
    if ($stopped) { break }
    $choices = $row.sessions.Count
    while ($true) {
        $first = $row.sessions[0]
        if ($choices -gt 1) {
            [Console]::Write("yngresume: resume $($row.space) in $($row.address) with [1] $($first.short)? [y/N/1-$choices/q] ")
        } else {
            [Console]::Write("yngresume: resume $($row.space) in $($row.address) with [1] $($first.short)? [y/N/q] ")
        }
        # No terminal left to read from is the same answer as q: stop
        # asking, and resume what was already confirmed.
        $answer = [Console]::ReadLine()
        if ($null -eq $answer) {
            $answer = 'q'
            [Console]::WriteLine()
        }
        $answer = (ConvertTo-AsciiLower ([regex]::Replace($answer, '\s', '')))

        $pick = 0
        if ($answer -eq '' -or $answer -eq 'n') { break }
        elseif ($answer -eq 'y') { $pick = 1 }
        elseif ($answer -eq 'q') { $stopped = $true; break }
        elseif ($answer -match '^[0-9]+$') {
            $number = [int]$answer
            if ($number -ge 1 -and $number -le $choices) { $pick = $number }
        }
        # R6.4: anything else asks the same pane again.
        if ($pick -eq 0) {
            Write-Output "yngresume: answer y, n, q, or a number from 1 to $choices"
            continue
        }

        $session = $row.sessions[$pick - 1]
        # One session is resumed at most once in a run: two agents reading
        # one session file is the thing dealing a folder's sessions out
        # across its panes exists to prevent, and a number can still reach
        # a session an earlier pane took.
        $already = @($confirmed | Where-Object { $_.id -eq $session.id })
        if ($already.Count -gt 0) {
            Write-Output "yngresume: $($session.short) is already being resumed in $($already[0].address) - pick another"
            continue
        }

        $confirmed += [pscustomobject]@{
            space   = $row.space
            address = $row.address
            shell   = $row.shell
            short   = $session.short
            id      = $session.id
        }
        break
    }
}

if ($confirmed.Count -eq 0) {
    Write-Output 'yngresume: nothing was confirmed - nothing was sent'
    exit 0
}

# -------------------------------------------------------------- resuming
# R7: one hc send per confirmed pane, in the order proposed, into the pane
# that is already there. The send is gated on --if idle (R12.1), so a pane
# that is mid-command refuses the text rather than receiving it behind
# whatever is running, and it never waits for the turn it starts (R7.5).
Write-Output ''
foreach ($one in $confirmed) {
    $name = ConvertTo-ShellName $one.space $one.shell
    $text = 'claude --resume ' + $one.id + ' --name "' + $name + '"'
    if ($remoteControl) { $text = $text + ' --remote-control "' + $name + '"' }

    # hc's own words are what R7.4 reports, so its standard error is
    # merged into the output and read back as text. 'Continue' while it
    # runs, because a native command writing to standard error is an
    # answer this script reads and not a failure to stop on.
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $spoke = & hc send --if idle $one.address $text 2>&1
    $code = $LASTEXITCODE
    $ErrorActionPreference = $previous

    # R7.4: a send that fails is reported with hc's own message and the
    # run goes on to the next; one failure never stops the others.
    if ($code -eq 0) {
        Write-Output "yngresume: resumed $($one.space)  $($one.address)  $($one.short)"
    } else {
        $words = @(@($spoke) | ForEach-Object {
            if ($_ -is [System.Management.Automation.ErrorRecord]) { $_.Exception.Message } else { [string]$_ }
        })
        $told = ([regex]::Replace(($words -join ' '), '\s+', ' ')).Trim()
        if ($told -eq '') { $told = 'hc said nothing' }
        Write-Output "yngresume: not resumed $($one.space)  $($one.address)  $($one.short): $told"
    }
}
exit 0
