<#
.SYNOPSIS
    Propose the agents this machine lost.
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
    finds the sessions those panes could resume, and prints the proposal.

    THIS BUILD ONLY LOOKS. It reads hc ls, hc get and Claude Code's
    sessions folder, and that is all it does: it sends nothing, starts
    nothing, and writes nothing anywhere. Confirming and resuming are the
    other half of yngresume.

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
    program: every later element is either an option (it begins with - or
    /) or the payload of a command switch (-Command, -c, /c, /k) that
    begins with herdr-core's prompt shim,

        $global:__hc_prompt

    which is what herdr-core installs in a pane whose program it could not
    bring back. The shim is matched by that prefix and not in full,
    because the shim is herdr's to change between versions and a literal
    match would quietly stop recognising lost panes after an upgrade -
    failing in the direction that loses agents.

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
.PARAMETER Help
    Show this help.
.EXAMPLE
    yngresume
    Print the proposal: every pane that lost its agent, with the session
    that would bring it back.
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
                        set.

    RUN
    It takes no positional argument, runs from any folder, and may be run
    again at any time: a pane that holds a live agent is no longer a
    candidate, so a second run proposes only what is still lost.

    EXIT
    0  the proposal was printed
    0  nothing was lost: one line saying so
    1  hc is not on PATH, its server is not running, or the sessions
       folder does not exist
    2  an argument was given; yngresume takes none
#>
[CmdletBinding()]
param(
    [Alias('h')]
    [switch]$Help,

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
if ($Rest) {
    # The message and the usage, both on standard error, as yngresume.sh does.
    [Console]::Error.WriteLine("yngresume: takes no argument, and was given: $($Rest[0])")
    [Console]::Error.Write((Get-Help -Full $PSCommandPath | Out-String))
    exit 2
}

$ErrorActionPreference = 'Stop'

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
$Shells = @('pwsh', 'powershell', 'cmd', 'bash', 'zsh', 'sh', 'fish')
$ShimPrefixes = @('$global:__hc_prompt')

function Get-Stem([string]$Path) {
    if ([string]::IsNullOrEmpty($Path)) { return '' }
    $leaf = $Path -replace '^.*[\\/]', ''
    $leaf = $leaf -replace '\.[^.]*$', ''
    return $leaf.ToLowerInvariant()
}

function Test-LostItsProgram([string[]]$Argv) {
    if (-not $Argv -or $Argv.Count -eq 0) { return $false }
    if ($Shells -notcontains (Get-Stem $Argv[0])) { return $false }
    for ($i = 1; $i -lt $Argv.Count; $i++) {
        $element = [string]$Argv[$i]
        if ($element -match '^[-/]') { continue }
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

function Limit-Line([string]$Text) {
    if ($Text.Length -gt 70) { return ($Text.Substring(0, 67) + '...') }
    return $Text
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

function Get-LastStamp([string]$File) {
    $stamp = '-'
    foreach ($line in [System.IO.File]::ReadLines($File)) {
        $matched = [regex]::Matches($line, '"timestamp":"([^"]*)"')
        if ($matched.Count -gt 0) { $stamp = $matched[$matched.Count - 1].Groups[1].Value }
    }
    return $stamp
}

# One record for a session whose folder is already confirmed, and nothing
# at all when it is a stub.
function Get-Session([string]$File) {
    $sense = Get-SessionSense $File
    if (-not $sense.substantive) { return $null }
    # The opening line is the first message the person typed. A session
    # whose work was all done for a slash command has none, and shows the
    # command that started it instead.
    $opening = if ($sense.prose -ne '') { $sense.prose } else { $sense.command }
    $id = [System.IO.Path]::GetFileNameWithoutExtension($File)
    return [pscustomobject]@{
        size    = [long](Get-Item -LiteralPath $File).Length
        stamp   = Get-LastStamp $File
        short   = $(if ($id.Length -ge 8) { $id.Substring(0, 8) } else { $id })
        branch  = (Get-SessionHead $File).branch
        opening = $opening
    }
}

# Every session on this machine against the folder it records, read once
# and only when a slug could not answer: the heads of a few hundred files
# are cheap, and reading them for every candidate in turn is not.
$script:SessionIndex = $null
function Get-SessionIndex {
    if ($null -ne $script:SessionIndex) { return $script:SessionIndex }
    $index = @{}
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
            if ((Get-SessionHead $file.FullName).cwd -ne $want) { continue }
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
$rows = @{}
$keys = @()
foreach ($candidate in $candidates) {
    $key = (($candidate.cwd -replace '\\', '/').ToLowerInvariant()) + "`t" + $candidate.address
    $rows[$key] = $candidate
    $keys += $key
}

$cache = @{}
$proposal = @()
$proposedCount = 0

foreach ($key in (Sort-Ordinal $keys)) {
    $candidate = $rows[$key]
    if (-not $cache.ContainsKey($candidate.cwd)) {
        $cache[$candidate.cwd] = @(Get-SessionsFor $candidate.cwd)
    }
    $sessions = @($cache[$candidate.cwd])
    if ($sessions.Count -eq 0) { continue }

    # The largest substantive session is the one proposed, not the newest;
    # the others are listed newest first. Both orders are taken on an
    # ordinal key, so they are the orders yngresume.sh takes under LC_ALL=C.
    # The index keeps the key unique where two sessions agree on both parts.
    $bySizeKey = @{}
    $tie = 0
    foreach ($session in $sessions) {
        $tie++
        $bySizeKey[('{0:D20}' -f $session.size) + "`t" + $session.short + "`t" + $tie] = $session
    }
    $bySize = @(Sort-Ordinal @($bySizeKey.Keys) | ForEach-Object { $bySizeKey[$_] })
    [array]::Reverse($bySize)
    $proposed = $bySize[0]

    $byStampKey = @{}
    $tie = 0
    foreach ($session in @($bySize | Select-Object -Skip 1)) {
        $tie++
        $byStampKey[$session.stamp + "`t" + $session.short + "`t" + $tie] = $session
    }
    $others = @(Sort-Ordinal @($byStampKey.Keys) | ForEach-Object { $byStampKey[$_] })
    [array]::Reverse($others)

    $proposedCount++
    $proposal += ('{0,-49}  {1}' -f (Get-SpaceName $candidate), $candidate.address)
    if ($proposed.branch -ne '') {
        $proposal += ('  {0}   {1}' -f $candidate.cwd, $proposed.branch)
    } else {
        $proposal += ('  {0}' -f $candidate.cwd)
    }
    $number = 1
    foreach ($session in @($proposed) + $others) {
        if ($number -gt 6) { break }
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
Write-Output 'yngresume: nothing was sent - confirming and resuming are the other half of yngresume'
exit 0
