# engine/Engine.SessionEnd.ps1 - SimRig Console v4.2, unit U4.13.
#
# When is a session over?
#
# Until now the console answered that with one line: the sim process is gone,
# so end the watch and restore Windows. That is wrong, and Rick found it by
# racing. Going back to the iRacing selection menu EXITS iRacingSim64DX11.exe
# while the iRacing UI stays open - so practice, back to the menu, then qualify
# is three sims in one evening, and the console tore the session down after the
# first one. Windows came out of quiet, the watch stopped, and the bundle was
# never pushed, all while he was still sitting at the rig picking the next
# session.
#
# PURE. No clock, no processes: the caller reads the machine and hands in what
# it saw, this file decides what it means.

function Get-SimRigSessionEndVerdict {
    <#
        .SYNOPSIS
        What the sim and UI processes mean for the session: still racing,
        between sessions, or finished.
        .DESCRIPTION
        Three verdicts:

          Racing           the sim is running. Nothing to decide.
          BetweenSessions  the sim is gone but the iRacing UI is still open, so
                           he is at the selection menu choosing what to do next.
                           The session stays open and Windows stays quiet. This
                           is the case that used to end the evening.
          Ended            the sim is gone and the UI is gone, and has been for
                           longer than the grace period. Only now is the session
                           over.

        The grace period exists because closing the sim and the UI takes a few
        seconds and they do not exit in a fixed order; without it, a blink
        between the two would read as the end.

        Leaving Windows quiet while he is at the menu is deliberate and is not
        the same as leaving it quiet forever: the deadman task still restores at
        the next logon (flag 4), and the console's End session button is always
        there for "I am done now".
        .PARAMETER SimRunning
        Is iRacingSim64DX11.exe running.
        .PARAMETER UiRunning
        Is the iRacing UI running.
        .PARAMETER SimSeen
        Has the sim been seen at all this session. Before it has, nothing is
        over - the racer may still be loading it.
        .PARAMETER QuietSecondsSoFar
        How long both have been absent, in seconds.
        .PARAMETER GraceSeconds
        How long both must be absent before the session ends. Default 120.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [bool] $SimRunning,
        [bool] $UiRunning,
        [bool] $SimSeen,
        [double] $QuietSecondsSoFar = 0,
        [double] $GraceSeconds = 120
    )

    if ($SimRunning) {
        return [pscustomobject]@{
            Verdict = 'Racing'; StringKey = 'Session_Racing'
            Detail = $null; SecondsLeft = $null
        }
    }

    if (-not $SimSeen) {
        # The sim has not started yet. A session that has never seen the sim is
        # not one that has finished it.
        return [pscustomobject]@{
            Verdict = 'Racing'; StringKey = 'Session_WaitingForSim'
            Detail = $null; SecondsLeft = $null
        }
    }

    if ($UiRunning) {
        return [pscustomobject]@{
            Verdict = 'BetweenSessions'; StringKey = 'Session_BetweenSessions'
            Detail = 'The sim closed but iRacing is still open, so this is the selection menu, not the end of the night.'
            SecondsLeft = $null
        }
    }

    $left = [Math]::Max(0, $GraceSeconds - $QuietSecondsSoFar)
    if ($left -gt 0) {
        return [pscustomobject]@{
            Verdict = 'Ending'; StringKey = 'Session_Ending'
            Detail = 'iRacing has closed. Ending the session shortly unless it comes back.'
            SecondsLeft = [int][Math]::Ceiling($left)
        }
    }

    return [pscustomobject]@{
        Verdict = 'Ended'; StringKey = 'Session_Ended'
        Detail = 'iRacing and its UI are both closed.'
        SecondsLeft = 0
    }
}

# --------------------------------------------------------------------------
# Restore that must never block racing (2026-11-08, beta.2 restore fixes)
#
# On 2026-11-08 the console started on a session that was quieted two days
# before and never restored. Rick clicked Restore, the elevated step put
# Windows back and returned a verdict, and then the console threw while it
# wrote the report (SessionStart was never set on the "Unfinished session"
# path). The screen said "elevated step failed", no button let him race, and
# he lost the evening. The functions below are the decisions that go wrong
# in that story. They are pure, so the console, the self-test and the tests
# all ask the same code.
# --------------------------------------------------------------------------

function ConvertTo-SimRigSessionStart {
    <#
        .SYNOPSIS
        The start time of an old session, read from the QuietAt field of its
        marker. $null when the value is missing or is not a time.
        .DESCRIPTION
        The console set SessionDir and Stamp from the marker at start-up and
        left SessionStart $null. Every report path then passed $null to a
        [datetime] parameter. A marker is a file on disk, so its QuietAt can be
        a string (Format-SimRigTime wrote it), a [datetime] (ConvertFrom-Json
        turns an ISO string into one) or garbage. None of them may throw here:
        the answer for garbage is "unknown", and the report copes with unknown.
    #>
    [CmdletBinding()]
    param([AllowNull()] $QuietAt)

    if ($null -eq $QuietAt) { return $null }
    if ($QuietAt -is [datetime]) { return $QuietAt }
    # -as, not [datetime]::TryParse: it returns $null for text that is not a time, uses the invariant
    # culture, and keeps this file free of a static .NET call (the RF-1a lint lists them).
    return ([string]$QuietAt) -as [datetime]
}

function Get-SimRigReportTiming {
    <#
        .SYNOPSIS
        The three time-dependent facts of a session report, with and without a
        known session start.
        .DESCRIPTION
        Known start: the stamp is that start, WallSeconds is the time since it,
        and the console may look for a CapFrameX capture newer than it.
        Unknown start (the session is an old one and its marker had no usable
        QuietAt): the stamp is the time of the report, WallSeconds is $null and
        there is no capture search, because "newer than what" has no answer.
    #>
    [CmdletBinding()]
    param([AllowNull()] $SessionStart, [Parameter(Mandatory)] [datetime] $Now)

    $known = $null -ne $SessionStart
    return [pscustomobject]@{
        StartKnown  = $known
        StampTime   = $(if ($known) { [datetime]$SessionStart } else { $Now })
        WallSeconds = $(if ($known) { [Math]::Round(($Now - [datetime]$SessionStart).TotalSeconds, 0) } else { $null })
    }
}

function Get-SimRigRestoreEndMode {
    <#
        .SYNOPSIS
        The button set that a finished restore ends in, decided from the
        verdict alone.
        .DESCRIPTION
        Rick's rule: the green or red end state comes from what the restore
        READ BACK, never from whether the screen or the report managed to
        write. Anything that is not a verdict with Green = $true is red, which
        is the safe side: red offers Fix, Restore and "Race anyway".
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] $Verdict)

    $green = Get-KnownGoodField -Entry $Verdict -Name 'Green'
    if ($green -is [bool] -and $green) { return 'Restored' }
    return 'RestoredRed'
}

function Get-SimRigUnfinishedStartup {
    <#
        .SYNOPSIS
        What the console takes from the active-session marker when it starts and finds a session that
        was quieted and never restored: the folder, the id, the start time, and the button set.
        .DESCRIPTION
        The mode is always RestoredRed: Fix, Restore, Race anyway, Undo. "Nothing else can start until it
        is restored" was true until 2026-11-08 and cost Rick an evening; the way on is now Race anyway,
        which builds on this session instead of refusing it. Pure, so the self-test can ask it with a
        made-up marker.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Marker)

    $quietAt = Get-KnownGoodField -Entry $Marker -Name 'QuietAt'
    return [pscustomobject]@{
        SessionDir   = [string](Get-KnownGoodField -Entry $Marker -Name 'SessionDir')
        SessionId    = [string](Get-KnownGoodField -Entry $Marker -Name 'SessionId')
        SessionStart = ConvertTo-SimRigSessionStart -QuietAt $quietAt
        QuietAtText  = [string]$quietAt
        Mode         = 'RestoredRed'
    }
}

# --------------------------------------------------------------------------
# A night that ends at the menu (2026-11-05, 2026-11-06)
#
# The rig stayed quiet overnight twice. Rick closes the sim and leaves the iRacing UI open, so the
# verdict is BetweenSessions for as long as the UI lives, and that is "stay quiet, he is choosing the
# next session". The only other way back was the deadman task, which had a sign-in trigger and nothing
# else, on a PC that stays signed in. Two repairs, and the pure rules for them are here:
#
#   - the console restores when the sim has been gone, with the UI open, for 45 minutes;
#   - the deadman task also runs every 30 minutes, and skips while a race is plainly on.
# --------------------------------------------------------------------------

function Get-SimRigIRacingProcessName {
    <# The two process names of iRacing, as Get-Process spells them (no .exe). One place, for the deadman. #>
    [CmdletBinding()]
    param()
    return [pscustomobject]@{ Sim = 'iRacingSim64DX11'; Ui = 'iRacingUI' }
}

function Get-SimRigBetweenSessionsTimeout {
    <#
        .SYNOPSIS
        Has the sim been gone, with the iRacing UI still open, for longer than the limit (45 minutes)?
        -Since is when BetweenSessions began without a break, or $null when it is not the case now.
        .DESCRIPTION
        "Longer than", not "at least": the limit itself is still the menu. A break (the sim runs again,
        or the UI closes) resets Since to $null in the caller, so this only ever sees an unbroken stay.
        Pure.
    #>
    [CmdletBinding()]
    param([AllowNull()] $Since, [Parameter(Mandatory)] [datetime] $Now, [double] $LimitMinutes = 45)

    if ($null -eq $Since) { return [pscustomobject]@{ TimedOut = $false; Minutes = 0.0 } }
    $minutes = ($Now - [datetime]$Since).TotalMinutes
    return [pscustomobject]@{ TimedOut = ($minutes -gt $LimitMinutes); Minutes = [Math]::Round($minutes, 1) }
}

function Get-SimRigBetweenSessionsLimit {
    <#
        .SYNOPSIS
        The BetweenSessions timeout in minutes: 45, or the self-test value (beta.2 item 11, P8). The test value
        counts only from 1 to 45; 0 or anything else is the real 45, so the timeout can be made shorter for a
        test and never longer. Pure.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param([int] $TestMinutes = 0)
    if ($TestMinutes -ge 1 -and $TestMinutes -le 45) { return $TestMinutes }
    return 45
}

function Get-SimRigQuietAgainOffer {
    <#
        .SYNOPSIS
        After a restore that the 45 minute timeout started: does the console offer "Quiet again" now?
        Yes when the restore was that one, it was green, and the sim runs again. Pure.
    #>
    [CmdletBinding()]
    param([bool] $TimeoutRestored, [bool] $SimRunning)
    return [pscustomobject]@{ Offer = ($TimeoutRestored -and $SimRunning) }
}

function Get-SimRigDeadmanSkipReason {
    <#
        .SYNOPSIS
        Why the deadman must not restore right now, or $null when it may.
        .DESCRIPTION
        The deadman task now runs every 30 minutes as well as at sign-in. A session that is plainly in
        progress must not be restored under the racer. Two signs of one:

          - the sim process runs;
          - the console's race watch is alive: it rewrites a heartbeat file every 15 seconds, and the
            deadman trusts a heartbeat that is not older than FreshSeconds (5 minutes).

        The iRacing UI alone is NOT a sign (Opus review, 2026-11-08). The UI left open at the menu all
        night is the exact case of 2026-11-05 and 2026-11-06. A live console in BetweenSessions still
        writes the heartbeat, so the deadman waits for the console's own 45 minute timeout. After that
        the heartbeat is gone; if nobody approves the console's Windows prompt, or the console has
        died, the deadman (SYSTEM, no prompt) restores at its next run. UiRunning is kept as a
        parameter so that the log can say the UI was open.

        The heartbeat is the sign that does not depend on iRacing at all: a console that watches a
        session of another tool (or one that sees a sim process the deadman cannot, such as one in
        another session) still says so. It goes stale by itself when the console dies, which is the
        case the deadman exists for, so a crashed console never holds Windows quiet for longer than the
        five minutes plus the 30 minute cycle. A file time in the future (clock change) counts as fresh.
        Pure.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'UiRunning',
        Justification = 'On purpose (Opus review 2026-11-08, rc.9): the iRacing UI alone is not a reason to skip. The parameter stays so that the caller and the log can say the UI was open.')]
    [CmdletBinding()]
    param(
        [bool] $SimRunning, [bool] $UiRunning, [AllowNull()] $HeartbeatAt,
        [Parameter(Mandatory)] [datetime] $Now, [int] $FreshSeconds = 300
    )

    if ($SimRunning) { return 'the iRacing sim is running' }
    if ($null -ne $HeartbeatAt) {
        $age = ($Now - [datetime]$HeartbeatAt).TotalSeconds
        if ($age -le $FreshSeconds) { return ('the race watch of the console is live (heartbeat {0:N0} s old)' -f [Math]::Max(0, $age)) }
    }
    return $null
}
