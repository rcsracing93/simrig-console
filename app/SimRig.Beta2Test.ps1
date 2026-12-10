<#
    SimRig.Beta2Test.ps1 - the rig test of SimRig Console 4.2 beta.2 (package P8)

    Runs after the ordinary self-test (SimRig.SelfTest.ps1), in the same window, with the same one administrator
    prompt. It grades the things that beta.2 added and that the Linux tests can only stand in for. Each item is one
    row, PASS, FAIL, WARN, NOTE or SKIP, in the report beta2-selftest.txt (and .json) in the folder of the run, and
    the first line of the summary is the GPU steering line.

      GPU steering   the state found, the Fix, the state after, and the state found put back (note P8-steering)
      Item 1         the task log in the snapshot, turned on by the Quiet, put back by the Restore
      Item 12        a step that Windows refuses on a protected item is shown as expected, and the verdict stays green
      Item 9         the preflight has no failed row that is not safe to ignore (UsoSvc first)
      Item 10        the session folder reaches the share
      Item 11        the deadman puts Windows back with a heartbeat that is stale on purpose
      Item 13        Ollama: the state read and graded (loaded, idle or not running)
      Item 5         a trace of about five minutes: file size against the cap, report valid, CPU before and during;
                     then one minute with the reduced flags, graded with and without FILE_IO
      Item 15        the start marks of the console (window, reading, check)

    What it changes: the same kind of thing as the self-test. A Quiet and a Restore limited to a few items (no
    program is closed), the deadman task, the NVIDIA steering values (put back at the end), a kernel trace that it stops
    and reads. It refuses while a v4 session is quiet. Do not run it while iRacing runs.

    Exit codes: as the self-test (Get-SelfTestExitCode).
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'TraceMinutes', Justification = 'Read in the run section after the definitions.')]
param(
    [string] $Root = 'C:\SimRacer',
    [string] $NasRoot = '',
    [string] $UserSid = '',
    # The long trace of item 5. 5 on the rig; the self-test of the self-test may use 1.
    [int] $TraceMinutes = 5,
    # Tests only: define the functions, run nothing.
    [switch] $DefineOnly
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

# The helpers of the self-test (Add-SelfTestResult, Invoke-ActionsChild, Get-SelfTestElevationArgument, Test-ConsoleStartup,
# Copy-SelfTestReportToShare, Get-SelfTestSummaryLine, Get-SelfTestExitCode ...) and every engine, discover and probe part.
# RIG-RESULT-P8 blocker 2: a dot-sourced script binds its parameters in THIS scope, so -DefineOnly would make $DefineOnly true here and the run
# section below would end with exit 0. The own values are saved first, tested from the saved copy, and put back after the load.
$beta2DefineOnly = $DefineOnly.IsPresent
$beta2Root = $Root; $beta2NasRoot = $NasRoot; $beta2UserSid = $UserSid
. (Join-Path -Path $PSScriptRoot -ChildPath 'SimRig.SelfTest.ps1') -DefineOnly -Root $Root -NasRoot $NasRoot -UserSid $UserSid
$Root = $beta2Root; $NasRoot = $beta2NasRoot; $UserSid = $beta2UserSid
# RIG-RESULT-P8 round 5: Copy-SimRigSessionToShare (item 10) is defined in SimRig.Share.ps1, which the self-test does not load. The test of "every command
# is defined" found it. The file has functions only and no top-level statement; the console loads it the same way.
. (Join-Path -Path $PSScriptRoot -ChildPath 'SimRig.Share.ps1')

# --------------------------------------------------------------------------
# The grades. Pure: each takes what the run read and answers Status and Detail. Tested on any PC.
# --------------------------------------------------------------------------

function Get-Beta2SteeringGrade {
    <#
        .SYNOPSIS
        The GPU steering line (note P8-steering). Found: the rows read at the start. After: the rows read after the Fix.
        OrphanedAfter: the preflight says the steering is missing or different. Fixed: the Fix ran. Restored: the found state
        was put back. Method says how it was checked, in words, as the note asks.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()] [object[]] $Found = @(), [AllowNull()] [object[]] $After = @(),
        # Review P8 fix 1: what the known-good file wants for each function that the Fix writes: InstanceId, Role ('GPU' or 'HD audio'),
        # DevicePolicy and Mask. RequireBoth: the scope asks for the GPU and the HD audio function, so both must be there.
        [AllowNull()] [object[]] $Expected = @(), [bool] $RequireBoth,
        [bool] $OrphanedAfter, [bool] $Fixed, [AllowNull()] [bool] $Restored = $true, [string] $Method = ''
    )
    $foundRows = @($Found | Where-Object { $null -ne $_ })
    $afterRows = @($After | Where-Object { $null -ne $_ })
    $expectedRows = @($Expected | Where-Object { $null -ne $_ })
    if ($foundRows.Count -eq 0) { return [pscustomobject]@{ Status = 'FAIL'; Detail = ('no NVIDIA instance was read. ' + $Method).Trim() } }
    $hex = { param($m) if ($null -eq $m) { 'none' } else { '0x{0:X}' -f [uint64]$m } }
    $describe = { param($r) 'DevicePolicy={0}, mask {1}' -f $(if ($null -eq $r.DevicePolicy) { 'none' } else { $r.DevicePolicy }), (& $hex $r.AssignmentSetOverride) }
    $problem = [System.Collections.Generic.List[string]]::new()
    $roles = @($expectedRows | ForEach-Object { [string]$_.Role } | Sort-Object -Unique)
    if ($RequireBoth -and ($roles -notcontains 'GPU' -or $roles -notcontains 'HD audio')) { $problem.Add(('only {0} was found; the GPU and the HD audio function must both be there' -f $(if ($roles.Count -eq 0) { 'no instance' } else { 'the ' + ($roles -join ' and ') + ' instance' }))) }
    if ($expectedRows.Count -eq 0) { $problem.Add('no function to check: nothing is in the scope of the Fix') }
    foreach ($e in $expectedRows) {
        $got = @($afterRows | Where-Object { [string]$_.InstanceId -eq [string]$e.InstanceId })
        if ($got.Count -eq 0) { $problem.Add(('{0} {1} is not there after the Fix' -f $e.Role, $e.InstanceId)); continue }
        if ($null -eq $got[0].DevicePolicy -or [int]$got[0].DevicePolicy -ne [int]$e.DevicePolicy) { $problem.Add(('{0} has DevicePolicy {1}, it must be {2}' -f $e.Role, $(if ($null -eq $got[0].DevicePolicy) { 'none' } else { $got[0].DevicePolicy }), $e.DevicePolicy)) }
        if ($null -eq $got[0].AssignmentSetOverride) { $problem.Add(('{0} has no mask, it must be {1}' -f $e.Role, (& $hex $e.Mask))) }
        elseif ([uint64]$got[0].AssignmentSetOverride -ne [uint64]$e.Mask) { $problem.Add(('{0} has mask {1}, it must be {2}' -f $e.Role, (& $hex $got[0].AssignmentSetOverride), (& $hex $e.Mask))) }
    }
    if ($OrphanedAfter) { $problem.Add('the preflight still says the steering is missing or different') }
    $text = '{0} instance(s); found {1}; after {2}; {3}; {4}' -f $foundRows.Count,
    (@($foundRows | ForEach-Object { & $describe $_ }) -join ' | '), (@($afterRows | ForEach-Object { & $describe $_ }) -join ' | '),
    $(if ($Fixed) { 'the Fix ran' } else { 'the Fix was not needed' }),
    $(if ($Restored) { 'put back and read again: matches found yes' } else { 'THE FOUND STATE WAS NOT PUT BACK (put back: matches found no)' })
    if ($problem.Count -gt 0) { return [pscustomobject]@{ Status = 'FAIL'; Detail = (($problem -join '; ') + '. ' + $text + '. ' + $Method).Trim() } }
    # Review P8 fix 4: with no Fix the path of the Start racing click was not run. That is a NOTE, not a PASS.
    # RIG-RESULT-P8 (2026-12-01) finding 3, corrected: nothing sets the steering at boot, and a restart does not clear it. The values are written by the
    # Fix and stay in the registry. On the rig, steering-history.jsonl has five starts (2026-09-29 to 2026-10-15) that found the GPU function with no
    # policy, so no task or driver sets it at start; since the Fix of 2026-10-15 06:28 every one of the later starts found it already right.
    # "Restart and run again" therefore never gives a fresh state.
    if (-not $Fixed) {
        $why = 'not proven: the steering was already set before this test, so the Fix (the path of the Start racing click) did not run. Nothing sets it at boot: ' +
        'once the Fix has written the two values they stay in the registry, so a restart does not clear them and running again gives the same answer. ' +
        'To prove the Fix the two values must be removed first, which this test does not do. '
        return [pscustomobject]@{ Status = 'NOTE'; Detail = ($why + $text + '. ' + $Method).Trim() }
    }
    $status = if ($Restored) { 'PASS' } else { 'WARN' }
    return [pscustomobject]@{ Status = $status; Detail = ($text + '. ' + $Method).Trim() }
}

function Get-Beta2GpuScope {
    <# The scope that the console passes with FixGpu (Get-GpuFixScope in SimRigConsole.ps1): All only when the profile asks for it. #>
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] $RigProfile)
    $values = Get-KnownGoodField -Entry $RigProfile -Name 'Values'
    if ([string](Get-KnownGoodField -Entry $values -Name 'GpuSteeringScope') -eq 'All') { return 'All' }
    return 'Display'
}

function Get-Beta2SteeringExpected {
    <# What the Fix writes on this PC, per function: the in-scope rows of Get-GpuSteeringTarget, with the role. HD audio = a DeviceId with its own override. #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)] [hashtable] $KnownGood, [AllowNull()] [object[]] $Affinity, [ValidateSet('Display', 'All')] [string] $Scope = 'Display')
    [object[]]$target = Get-GpuSteeringTarget -KnownGood $KnownGood -Affinity @($Affinity) -Scope $Scope
    $overrideId = @(@($KnownGood['GpuSteering'].Overrides) | ForEach-Object { [string]$_.DeviceId })
    $out = foreach ($t in @($target | Where-Object { $_.InScope })) {
        [pscustomobject]@{ InstanceId = [string]$t.InstanceId; Role = $(if ($overrideId -contains [string]$t.DeviceId) { 'HD audio' } else { 'GPU' })
            DevicePolicy = [int]$t.DevicePolicy; Mask = [uint64]$t.Mask }
    }
    return , @($out)
}

function Test-Beta2SteeringMatch {
    <# True when every function of Found is, in Read, exactly as found: same policy (or none) and same mask (or none). #>
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [object[]] $Found = @(), [AllowNull()] [object[]] $Read = @())
    foreach ($f in @($Found | Where-Object { $null -ne $_ })) {
        $r = @(@($Read) | Where-Object { $null -ne $_ -and [string]$_.InstanceId -eq [string]$f.InstanceId })
        if ($r.Count -eq 0) { return $false }
        if (($null -eq $f.DevicePolicy) -ne ($null -eq $r[0].DevicePolicy)) { return $false }
        if ($null -ne $f.DevicePolicy -and [int]$f.DevicePolicy -ne [int]$r[0].DevicePolicy) { return $false }
        if (($null -eq $f.AssignmentSetOverride) -ne ($null -eq $r[0].AssignmentSetOverride)) { return $false }
        if ($null -ne $f.AssignmentSetOverride -and [uint64]$f.AssignmentSetOverride -ne [uint64]$r[0].AssignmentSetOverride) { return $false }
    }
    return $true
}

function Get-Beta2TaskLogGrade {
    <# Item 1. The snapshot holds the log state from before; the quiet turned it on; the restore put it back. #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()] $Snapshot, [AllowNull()] [object[]] $QuietStep = @(), [AllowNull()] [object[]] $RestoreStep = @(),
        [AllowNull()] $LogBefore, [AllowNull()] $LogDuring, [AllowNull()] $LogAfter
    )
    $problem = [System.Collections.Generic.List[string]]::new()
    $hasField = ($null -ne $Snapshot -and $null -ne $Snapshot.PSObject.Properties['TaskLogEnabled'])
    if ($null -eq $LogBefore) { return [pscustomobject]@{ Status = 'WARN'; Detail = 'the task log could not be read before the Quiet, so nothing is saved and nothing is put back (the designed behaviour)' } }
    if (-not $hasField) { $problem.Add('the snapshot has no TaskLogEnabled field') }
    elseif ([bool]$Snapshot.TaskLogEnabled -ne [bool]$LogBefore) { $problem.Add(('the snapshot says {0}, the log was {1}' -f $Snapshot.TaskLogEnabled, $LogBefore)) }
    if (@($QuietStep | Where-Object { $_.Op -eq 'EnableTaskLog' -and $_.Status -eq 'Done' }).Count -ne 1) { $problem.Add('no EnableTaskLog step is Done') }
    if ($LogDuring -ne $true) { $problem.Add('the log was not on during the Quiet') }
    if (-not [bool]$LogBefore -and @($RestoreStep | Where-Object { $_.Op -eq 'SetTaskLog' -and $_.Status -eq 'Done' }).Count -ne 1) { $problem.Add('no SetTaskLog step is Done in the Restore') }
    if ($LogAfter -ne $LogBefore) { $problem.Add(('the log is {0} after the Restore, it was {1}' -f $LogAfter, $LogBefore)) }
    if ($problem.Count -eq 0) { return [pscustomobject]@{ Status = 'PASS'; Detail = 'log was {0}; on during the Quiet; {1} after the Restore' -f $LogBefore, $LogAfter } }
    return [pscustomobject]@{ Status = 'FAIL'; Detail = ($problem -join '; ') }
}

function Get-Beta2ProtectedGrade {
    <# Item 12. Quiet rows: a refused step of a protected item is Info; no Fail row; the restore verdict is green. #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([AllowNull()] [object[]] $Row = @(), [AllowNull()] $Verdict, [int] $RefusedCount = 0)
    $fail = @($Row | Where-Object { $null -ne $_ -and $_.Verdict -eq 'Fail' })
    $info = @($Row | Where-Object { $null -ne $_ -and $_.Verdict -eq 'Info' })
    if ($fail.Count -gt 0) { return [pscustomobject]@{ Status = 'FAIL'; Detail = ('failed rows: ' + (@($fail | ForEach-Object { $_.Name }) -join ', ')) } }
    if ($null -eq $Verdict -or -not [bool]$Verdict.Green) { return [pscustomobject]@{ Status = 'FAIL'; Detail = ('the restore verdict is not green: ' + $(if ($Verdict) { $Verdict.Line } else { 'none' })) } }
    if ($RefusedCount -eq 0) { return [pscustomobject]@{ Status = 'NOTE'; Detail = 'Windows refused nothing in this run, so no protected row was shown; the verdict is green' } }
    if ($info.Count -lt $RefusedCount) { return [pscustomobject]@{ Status = 'FAIL'; Detail = ('{0} refused step(s) but {1} Info row(s)' -f $RefusedCount, $info.Count) } }
    return [pscustomobject]@{ Status = 'PASS'; Detail = ('{0} refused step(s) shown as protected and expected; the verdict is green' -f $RefusedCount) }
}

function Get-Beta2IniDir {
    <#
        RIG-RESULT-P8-2026-12-01-rc3 finding 1. The ini folder of the preflight of item 9, chosen the way the console chooses it (the profile first, then the
        discovered one), so that item 9 reads the same iRacing ini files and the same documents drive as the console. The test passed an empty folder, so
        five ini rows and "Free space (documents drive)" had nothing to read and failed. A path is not read here, only chosen. Pure.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] $RigProfile, [AllowNull()] $Machine)
    $fromProfile = [string](Get-KnownGoodField -Entry $RigProfile -Name 'IniDir')
    $discovered = [string](Get-KnownGoodField -Entry (Get-KnownGoodField -Entry $Machine -Name 'IRacing') -Name 'IniDir')
    return [string](Get-SimRigIniDirChoice -FromProfile $fromProfile -Discovered $discovered).Path
}

# REVIEW-P8 round 6 fix 1. The tasks that an UNELEVATED read cannot see. `Protected = $true` in the quiet list means "Windows refuses the change at
# quiet time"; it does not mean "hidden from an unelevated read". Only Schedule Work is hidden (the rig read of 2026-11-29; SimRig.Probe.ps1
# lines 221 to 227). The other protected tasks have known-good rows that the console reads and grades, so they stay as read.
$script:Beta2HiddenTaskId = @('Task:\Microsoft\Windows\UpdateOrchestrator\Schedule Work')
# Set on the first preflight read, so that the NOTE row of a converted task is added once per run (round 6 fix 2).
$script:Beta2HiddenNoted = $false

function Convert-Beta2TaskFactToConsoleRead {
    <#
        RIG-RESULT-P8-2026-12-01-rc3 finding 1, the row "Task: \Microsoft\Windows\UpdateOrchestrator\Schedule Work". The console reads the preflight
        UNELEVATED, and an unelevated Get-ScheduledTask leaves out the tasks that Windows protects, so for a protected task the console has the row
        "protected, not readable" (Info; SimRig.Probe.ps1, item 9c). This test runs elevated and sees the real state of that task, which is not the
        state the quiet list wants, so the row failed (the picture console of 20:38, also elevated, showed the same fail). To grade the same rows as
        the console for the same facts, the state of a task that the unelevated read cannot see is given the shape of the unelevated read. That is a
        task whose Id is in $script:Beta2HiddenTaskId AND whose quiet item has Protected = $true. Every other task, protected or not, is not changed.
        Returns new objects; the input is not changed. Pure.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param([AllowNull()] [object[]] $Task = @(), [AllowNull()] [object[]] $Item = @())
    $protectedId = @(@($Item) | Where-Object { $null -ne $_ -and [string]$_.Kind -eq 'Task' -and $null -ne $_.PSObject.Properties['Protected'] -and [bool]$_.Protected -and
            $script:Beta2HiddenTaskId -contains [string]$_.Id } | ForEach-Object { [string]$_.Id })
    $out = foreach ($t in @($Task)) {
        if ($null -eq $t) { continue }
        if ($protectedId -contains [string]$t.Id -and [bool]$t.Exists) {
            $copy = $t | Select-Object -Property *
            $copy.Enabled = $null
            if ($null -ne $copy.PSObject.Properties['TaskState']) { $copy.TaskState = $null }
            $copy | Add-Member -NotePropertyName ReadError -NotePropertyValue 'protected' -Force
            $copy
        }
        else { $t }
    }
    return @($out)
}

function Get-Beta2PreflightGrade {
    <# Item 9. No Fail row. UsoSvc is named first, because it failed on the rig of 2026-11-29. #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    # Review P8 fix 5: ExcludeName = rows that another line of this test grades (the GPU steering, Ollama). A Fail there is not a fault of
    # item 9: the GPU line puts the found state back before this preflight is read, and item 13 asks Rick to load a model.
    param([AllowNull()] [object[]] $Row = @(), [string[]] $ExcludeName = @())
    $all = @($Row | Where-Object { $null -ne $_ })
    $rows = @($all | Where-Object { $ExcludeName -notcontains [string]$_.Name })
    $left = @($all | Where-Object { $ExcludeName -contains [string]$_.Name })
    if ($rows.Count -eq 0) { return [pscustomobject]@{ Status = 'FAIL'; Detail = 'the preflight made no rows' } }
    $uso = @($rows | Where-Object { $_.Name -like '*UsoSvc*' })
    $fail = @($rows | Where-Object { $_.Verdict -eq 'Fail' })
    $usoText = if ($uso.Count -eq 0) { 'UsoSvc: no row' } else { 'UsoSvc: {0}' -f $uso[0].Verdict }
    $own = if ($left.Count -gt 0) { '; left out, graded on their own lines: ' + ((@($left | ForEach-Object { '{0} ({1})' -f $_.Name, $_.Verdict }) | Sort-Object -Unique) -join ', ') } else { '' }
    if ($fail.Count -eq 0) { return [pscustomobject]@{ Status = 'PASS'; Detail = ('{0} rows, none failed; {1}{2}' -f $rows.Count, $usoText, $own) } }
    return [pscustomobject]@{ Status = 'FAIL'; Detail = ('{0} failed row(s): {1}; {2}{3}' -f $fail.Count, (@($fail | ForEach-Object { $_.Name }) -join ', '), $usoText, $own) }
}

function Get-Beta2ShareGrade {
    <# Item 10. The copy of the session folder: Copied, with the files there. #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([AllowNull()] $Copy, [string] $NasRoot, [int] $FilesOnShare = 0)
    if ([string]::IsNullOrWhiteSpace($NasRoot)) { return [pscustomobject]@{ Status = 'SKIP'; Detail = 'no share is set on this PC (no -NasRoot, no profile share)' } }
    if ($null -eq $Copy) { return [pscustomobject]@{ Status = 'FAIL'; Detail = 'the copy gave no answer' } }
    if ($Copy.Status -eq 'Copied' -and $FilesOnShare -ge 1 -and $FilesOnShare -eq [int]$Copy.Count) { return [pscustomobject]@{ Status = 'PASS'; Detail = ('{0} file(s) copied to {1}' -f $Copy.Count, $Copy.Destination) } }
    return [pscustomobject]@{ Status = 'FAIL'; Detail = ('status {0}, {1} file(s) reported, {2} found on the share: {3}' -f $Copy.Status, $Copy.Count, $FilesOnShare, $Copy.Message) }
}

function Get-Beta2DeadmanGrade {
    <# Item 11. The heartbeat was stale on purpose; the deadman restored, went green and removed itself. #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([bool] $HeartbeatMadeStale, [bool] $MarkerGone, [bool] $TaskGone, [AllowNull()] $Verdict, [int] $Seconds)
    if (-not $HeartbeatMadeStale) { return [pscustomobject]@{ Status = 'FAIL'; Detail = 'the heartbeat file could not be made stale, so the test proves nothing' } }
    $good = ($MarkerGone -and $TaskGone -and $null -ne $Verdict -and [bool]$Verdict.Green)
    $text = 'stale heartbeat (10 minutes old); marker {0}; task {1}; verdict {2}; {3} s' -f $(if ($MarkerGone) { 'gone' } else { 'STILL THERE' }), $(if ($TaskGone) { 'gone' } else { 'STILL THERE' }), $(if ($Verdict) { $Verdict.Line } else { 'none' }), $Seconds
    return [pscustomobject]@{ Status = $(if ($good) { 'PASS' } else { 'FAIL' }); Detail = $text }
}

function Get-Beta2OllamaGrade {
    <# Item 13. The state of Ollama and the row the preflight makes of it. #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([AllowNull()] $Fact, [AllowNull()] $Row)
    if ($null -eq $Fact) { return [pscustomobject]@{ Status = 'FAIL'; Detail = 'the Ollama state could not be read' } }
    $state = [string]$Fact.State
    $verdict = if ($null -ne $Row) { [string]$Row.Verdict } else { 'no row' }
    switch ($state) {
        'ModelInGpu' { return [pscustomobject]@{ Status = $(if ($verdict -eq 'Fail') { 'PASS' } else { 'FAIL' }); Detail = ('a model is in GPU memory ({0}); the row is {1}, and it must be Fail (not race-ready). Unload it and run this test again to see it Pass.' -f (@($Fact.Model) -join ', '), $verdict) } }
        'Idle' { return [pscustomobject]@{ Status = $(if ($verdict -eq 'Pass') { 'PASS' } else { 'FAIL' }); Detail = ('Ollama runs, no model in GPU memory; the row is {0} (it must be Pass)' -f $verdict) } }
        'NotRunning' { return [pscustomobject]@{ Status = $(if ($verdict -eq 'Pass') { 'NOTE' } else { 'FAIL' }); Detail = ('Ollama is not running; the row is {0}. Only this half was tested. To test the loaded half: run "ollama run <a model>", leave it loaded, run this test again, then unload it.' -f $verdict) } }
        default { return [pscustomobject]@{ Status = $(if ($verdict -eq 'Info') { 'PASS' } else { 'FAIL' }); Detail = ('Ollama runs but its API did not answer; the row is {0} (it must be Info)' -f $verdict) } }
    }
}

function Get-Beta2TraceGrade {
    <#
        .SYNOPSIS
        Item 5. The long trace: the file is within the cap, the report is valid, the CPU use went up by less than the limit.
        CpuBefore and CpuDuring are mean percentages. A change above the limit is a WARN, not a FAIL: it is a number to read.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([double] $EtlMb, [int] $CapMb, [bool] $ReportValid, [AllowNull()] [object] $CpuBefore, [AllowNull()] [object] $CpuDuring, [double] $CpuLimit = 5.0, [int] $Minutes = 5)
    $problem = [System.Collections.Generic.List[string]]::new()
    if (-not $ReportValid) { $problem.Add('the report is not valid') }
    if ($EtlMb -gt ($CapMb * 1.1)) { $problem.Add(('the trace file is {0:N0} MB, over the cap of {1} MB' -f $EtlMb, $CapMb)) }
    $cpu = if ($null -eq $CpuBefore -or $null -eq $CpuDuring) { 'CPU not measured' } else { 'CPU {0:N1} % before, {1:N1} % during ({2:+0.0;-0.0} points)' -f [double]$CpuBefore, [double]$CpuDuring, ([double]$CpuDuring - [double]$CpuBefore) }
    $text = '{0} min; file {1:N0} MB of {2} MB; report {3}; {4}' -f $Minutes, $EtlMb, $CapMb, $(if ($ReportValid) { 'valid' } else { 'NOT valid' }), $cpu
    if ($problem.Count -gt 0) { return [pscustomobject]@{ Status = 'FAIL'; Detail = ($problem -join '; ') + '; ' + $text } }
    if ($null -ne $CpuBefore -and $null -ne $CpuDuring -and ([double]$CpuDuring - [double]$CpuBefore) -gt $CpuLimit) { return [pscustomobject]@{ Status = 'WARN'; Detail = ('CPU use went up by more than {0} points; {1}' -f $CpuLimit, $text) } }
    return [pscustomobject]@{ Status = 'PASS'; Detail = $text }
}

function Get-Beta2ReducedTraceGrade {
    <# Item 5, the reduced flags: a valid report, the default (long) report has a FILE_IO column or row, the reduced one does not. #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([bool] $ReducedReportValid, [bool] $ReducedHasFileIo, [bool] $DefaultHasFileIo, [double] $ReducedMb, [double] $Minutes)
    if (-not $ReducedReportValid) { return [pscustomobject]@{ Status = 'FAIL'; Detail = 'the report of the reduced trace is not valid' } }
    $text = 'reduced flags {0:N1} min, {1:N1} MB; file names in the report: reduced {2}, default {3}' -f $Minutes, $ReducedMb, $(if ($ReducedHasFileIo) { 'yes' } else { 'no' }), $(if ($DefaultHasFileIo) { 'yes' } else { 'no' })
    # Review P8 fix 9: the default trace must name files, or "the reduced one has none" proves nothing about leaving FILE_IO out.
    if (-not $DefaultHasFileIo) { return [pscustomobject]@{ Status = 'NOTE'; Detail = 'cannot tell: the default trace named no files either; ' + $text } }
    if ($ReducedHasFileIo) { return [pscustomobject]@{ Status = 'WARN'; Detail = 'the reduced trace still names files, so FILE_IO was not left out; ' + $text } }
    return [pscustomobject]@{ Status = 'PASS'; Detail = $text }
}

function Get-Beta2SummaryLine {
    <# The first line of the report: the GPU steering line, as the note asks: "GPU steering: PASS / FAIL - <how it was checked>". #>
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [object[]] $Check)
    $row = @($Check | Where-Object { $null -ne $_ -and $_.Name -eq 'GPU steering' })
    if ($row.Count -eq 0) { return 'GPU steering: FAIL - the check did not run' }
    return ('GPU steering: {0} - {1}' -f $row[0].Status, $row[0].Detail)
}

function Get-Beta2StaleHeartbeatTime {
    <# The last write time that the test gives the heartbeat file: 10 minutes before now, past the 5 minutes that the deadman allows. #>
    [CmdletBinding()]
    [OutputType([datetime])]
    param([datetime] $Now = (Get-Date))
    return $Now.AddMinutes(-10)
}

function Convert-Beta2ShareToUnc {
    <#
        .SYNOPSIS
        RIG-RESULT-P8 finding 4. A share path that starts with a mapped drive letter, as its UNC path. DriveMap: drive letter (no colon) to the
        UNC root that the user's session has for it. A path that is already UNC, has no drive, or whose drive is not in the map is returned as it
        was. Pure.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [string] $NasRoot, [AllowNull()] [hashtable] $DriveMap = @{})
    if ([string]::IsNullOrWhiteSpace($NasRoot)) { return '' }
    $found = [regex]::Match($NasRoot, '^([A-Za-z]):([\\/].*)?$')
    if (-not $found.Success) { return $NasRoot }
    $letter = $found.Groups[1].Value.ToUpperInvariant()
    $rest = $found.Groups[2].Value
    $unc = $null
    foreach ($key in @($DriveMap.Keys)) { if ([string]$key -ieq $letter) { $unc = [string]$DriveMap[$key] } }
    if ([string]::IsNullOrWhiteSpace($unc) -or $unc -notmatch '^\\\\') { return $NasRoot }
    return ($unc.TrimEnd('\') + $rest.Replace('/', '\'))
}

if ($beta2DefineOnly) { return }

# --------------------------------------------------------------------------
# The run (Windows, elevated). Each item is in its own try block: one that fails to run is one FAIL row, and the rest go on.
# --------------------------------------------------------------------------

if (-not $IsWindows) { Write-Output 'The rig test of beta.2 runs on Windows only.'; exit 2 }

# Review P8 fix 11: this script is installed on every PC, but it quiets protected items, arms the deadman task and starts a trace. It runs
# only where the profile allows tuning (the check that hides the GPU ask on a tester profile). Checked before the administrator prompt.
$profileDocument = Get-SimRigProfileDocument -Directory (Join-Path $PSScriptRoot 'profiles')
$rigProfile = Select-SimRigProfile -RigProfile $profileDocument.Document -Machine @{ ComputerName = $env:COMPUTERNAME }
$tuningAllowed = Test-ProfileTuningAllowed -RigProfile $rigProfile
if (-not $tuningAllowed) {
    Write-Output 'This PC does not allow tuning (it is not a rig profile PC), so the beta.2 rig test does not run here. Nothing was changed.'
    exit 2
}

if (-not (Test-SimRigAdmin)) {
    $racerSid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    Write-Output 'The beta.2 rig test needs administrator rights. Windows will ask once.'
    # RIG-RESULT-P8 finding 4: a drive letter that the user mapped is not visible to the administrator token. The share is resolved here, before
    # the prompt (from the profile when it was not given), and a mapped drive goes on as its UNC path.
    if ([string]::IsNullOrWhiteSpace($NasRoot)) { $NasRoot = [string](Get-SimRigShareRoot -Given '' -RigProfile $rigProfile).Path }
    $driveMap = @{}
    foreach ($drive in @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) {
        if (-not [string]::IsNullOrWhiteSpace([string]$drive.DisplayRoot)) { $driveMap[[string]$drive.Name] = [string]$drive.DisplayRoot }
    }
    $NasRoot = Convert-Beta2ShareToUnc -NasRoot $NasRoot -DriveMap $driveMap
    $childArgument = (Get-SelfTestElevationArgument -ScriptPath $PSCommandPath -Root $Root -NasRoot $NasRoot -UserSid $racerSid) + (' -TraceMinutes {0}' -f $TraceMinutes)
    try {
        $elevated = Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList $childArgument -Verb RunAs -PassThru -Wait
        exit $elevated.ExitCode
    }
    catch { Write-Output 'That prompt was declined, so the rig test cannot run.'; exit 3 }
}
$script:RacerSid = $UserSid

$paths = Get-SimRigPath -Root $Root
$started = Get-Date
$outDir = Join-Path -Path ($paths.Logs + '\selftest') -ChildPath ((Get-SessionStamp -Time $started) + '_beta2')
[void](New-Item -ItemType Directory -Path $outDir -Force)
# RIG-RESULT-P8 blocker 1 item 5: the elevated window is closed by the time anybody can read it, and its output went nowhere. A transcript beside the
# report, from the first line, so that a crash leaves its message on disk (and on the share with the folder).
$runLog = Join-Path $outDir 'beta2-run.log'
$transcriptOn = $false
try { [void](Start-Transcript -LiteralPath $runLog -Force); $transcriptOn = $true } catch { Write-Output ('No run log could be started: ' + $_.Exception.Message) }
Write-Output ('SimRig beta.2 rig test - {0}. Leave this window open. The trace takes about {1} minutes.' -f $started.ToString('yyyy-MM-dd HH:mm'), ($TraceMinutes + 8))
Write-Output ''

# RIG-RESULT-P8 finding 5: say whether the PC was restarted before the test (the GPU steering is proven only from a fresh start).
try {
    $boot = (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime
    Add-SelfTestResult -Name 'PC restarted before the test' -Status 'NOTE' -Detail ('last start {0}, {1:N1} hours ago' -f $boot.ToString('yyyy-MM-dd HH:mm'), ((Get-Date) - $boot).TotalHours)
}
catch { Add-SelfTestResult -Name 'PC restarted before the test' -Status 'NOTE' -Detail ('the start time of Windows was not read: ' + $_.Exception.Message) }

if (Test-Path -LiteralPath $paths.ActiveMarker) {
    Write-Output 'A v4 session is still quiet (its marker is there). Put Windows back first (Restore), then run this again.'
    exit 2
}
if (Get-Process -Name 'iRacingSim64DX11' -ErrorAction SilentlyContinue) { Write-Output 'iRacing is running. Close it and run this again.'; exit 2 }

# RIG-RESULT-P8 blocker 1 item 3: from here to the report, a fault of the script itself is one FAIL row and the run goes on to the last
# Restore and to the report. Before this, one missing function ended the script after item 11 with no report at all.
try {
$listData = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot 'quiet-list.psd1')
$kg = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot 'known-good.psd1')
$items = ConvertTo-QuietItem -Data $listData
$script:HashFile = Get-SimRigHashFileName -ScriptDir $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($NasRoot)) { $NasRoot = [string](Get-SimRigShareRoot -Given '' -RigProfile $rigProfile).Path }
$ruleDocument = @((Get-SimRigRuleDocument -Directory (Join-Path $PSScriptRoot 'rules')).Document)
$context = Get-SimRigMachineContext -ProfileDocument @($profileDocument.Document) -MachineName $env:COMPUTERNAME -Settings $null
$support = Get-SelfTestTuningSupport -TuningAllowed $tuningAllowed -Machine $context.Machine -RigProfile $context.RigProfile
$preflightValue = Get-SimRigPreflightValue -KnownGood $kg -Support $support -Rule @($ruleDocument) -RigProfile $context.RigProfile -Machine $context.Machine
$textTable = Get-SimRigPreflightText
$script:Beta2IniDir = Get-Beta2IniDir -RigProfile $context.RigProfile -Machine $context.Machine
$script:ItemById = @{}
foreach ($i in $items) { $script:ItemById[[string]$i.Id] = $i }

function Get-Beta2Preflight {
    <# One preflight, read now, as the console reads it. #>
    # Finding 1: the ini folder of the profile (as the console), and the protected tasks as the unelevated console reads them.
    $fact = Get-SimRigPreflightFact -QuietItem $items -KnownGood $kg -ScriptDir $PSScriptRoot -HashFile $script:HashFile -IniDir $script:Beta2IniDir
    $taskRead = @(Convert-Beta2TaskFactToConsoleRead -Task @($fact.Tasks) -Item $items)
    # REVIEW-P8 round 6 fix 2: the real state of a converted task is not lost. One NOTE row for each, on the first read only.
    if (-not $script:Beta2HiddenNoted) {
        $script:Beta2HiddenNoted = $true
        foreach ($was in @(@($fact.Tasks) | Where-Object { $null -ne $_ -and $script:Beta2HiddenTaskId -contains [string]$_.Id -and [bool]$_.Exists })) {
            $leaf = ([string]$was.Id -split '\\')[-1]
            Add-SelfTestResult -Name ('{0}, elevated read' -f $leaf) -Status 'NOTE' -Detail ('Enabled {0}, state {1}; the console cannot read this task and shows Info' -f $was.Enabled, $was.TaskState)
        }
    }
    $fact.Tasks = $taskRead
    $rows = Get-PreflightCheck -Fact $fact -KnownGood $preflightValue -QuietItem $items -Machine $context.Machine -TuningState $support.State `
        -OllamaFixText (Get-SimRigString -Key 'Ollama_FixLine') -PreflightText $textTable
    return [pscustomobject]@{ Fact = $fact; Row = @($rows) }
}

function Get-Beta2CpuMean {
    <# Mean of the total processor time over a number of seconds, one sample a second. $null when it cannot be read. #>
    param([int] $Seconds)
    try {
        $samples = @(Get-Counter -Counter '\Processor(_Total)\% Processor Time' -SampleInterval 1 -MaxSamples $Seconds -ErrorAction Stop | ForEach-Object { $_.CounterSamples[0].CookedValue })
        if ($samples.Count -eq 0) { return $null }
        return [double](($samples | Measure-Object -Average).Average)
    }
    catch { return $null }
}

# ---- 1. GPU steering ------------------------------------------------------------------------------------------------
$steeringFound = @()
$steeringRestored = $true
$fixAttempted = $false
$gpuDir = Join-Path $outDir 'gpufix'
$gpuScope = Get-Beta2GpuScope -RigProfile $context.RigProfile
$gpuGrade = $null
try {
    # Assign, then use: Get-SimRigGpuAffinity returns the comma form, and piping the call itself would hand over one object.
    $affFound = Get-SimRigGpuAffinity -VendorId 'VEN_10DE'
    $steeringFound = @($affFound | Where-Object { $null -ne $_ })
    $pre = Get-Beta2Preflight
    $orphanedBefore = Test-GpuSteeringOrphaned -Check $pre.Row
    $fixed = $false
    $method = 'How: the state at the start was read (instance, DevicePolicy, mask); '
    if ($orphanedBefore) {
        # Review P8 fixes 2 and 3: the flag is set before the Fix is called, so the put back in the finally runs whatever happens to the
        # Fix or to the read after it. The Fix is the same elevated step, with the scope that the console would pass.
        $fixAttempted = $true
        $r = Invoke-ActionsChild -Operation FixGpu -SessionDir $gpuDir -GpuScope $gpuScope
        $fixed = $true
        $method += ('the same elevated FixGpu step as the Start racing click, scope {0} (exit {1}); the click, the one confirm and the order of the dialogs were not tested (method 3 of the note); ' -f $gpuScope, $r.ExitCode)
    }
    else { $method += 'the steering was already right at the start (the boot state), so no Fix was run; ' }
    $post = Get-Beta2Preflight
    $affRead = Get-SimRigGpuAffinity -VendorId 'VEN_10DE'
    $affAfter = @($affRead | Where-Object { $null -ne $_ })
    $orphanedAfter = Test-GpuSteeringOrphaned -Check $post.Row
    $gpuExpected = Get-Beta2SteeringExpected -KnownGood $kg -Affinity $affAfter -Scope $gpuScope
    $gpuGrade = @{ After = $affAfter; Orphaned = $orphanedAfter; Fixed = $fixed; Method = $method; Expected = $gpuExpected }
}
catch { Add-SelfTestResult -Name 'GPU steering' -Status FAIL -Detail $_.Exception.Message }
finally {
    # Put the found state back (note P8-steering item 5), through the Actions child (UndoGpu), and read it again.
    if ($fixAttempted) {
        try {
            $u = Invoke-ActionsChild -Operation UndoGpu -SessionDir $gpuDir
            $affBackRead = Get-SimRigGpuAffinity -VendorId 'VEN_10DE'
            $affBack = @($affBackRead | Where-Object { $null -ne $_ })
            $steeringRestored = ($u.ExitCode -eq 0 -and (Test-Beta2SteeringMatch -Found $steeringFound -Read $affBack))
        }
        catch { $steeringRestored = $false }
    }
}
if ($null -ne $gpuGrade) {
    try {
        $gpuMethod = $gpuGrade.Method
        if ($fixAttempted) { $gpuMethod += 'the found values were put back through the elevated UndoGpu step and read again; the new device IDs of the next start are checked by the console again. ' }
        $g = Get-Beta2SteeringGrade -Found $steeringFound -After $gpuGrade.After -Expected $gpuGrade.Expected -RequireBoth ($gpuScope -eq 'All') `
            -OrphanedAfter $gpuGrade.Orphaned -Fixed $gpuGrade.Fixed -Restored $steeringRestored -Method $gpuMethod
        Add-SelfTestResult -Name 'GPU steering' -Status $g.Status -Detail $g.Detail
        Add-SelfTestResult -Name '  S.1 (CPU 7 under the S4 Physics Islands change)' -Status NOTE -Detail 'still open; not part of this check'
    }
    catch { Add-SelfTestResult -Name 'GPU steering' -Status FAIL -Detail $_.Exception.Message }
}

# ---- 9 and 13. The preflight, and Ollama ----------------------------------------------------------------------------
$preflight = $null
try {
    $preflight = Get-Beta2Preflight
    $g = Get-Beta2PreflightGrade -Row $preflight.Row -ExcludeName @('GPU interrupt steering', 'Ollama model in GPU memory', (Get-SimRigString -Key 'Preflight_OllamaName'))
    Add-SelfTestResult -Name 'Item 9: the preflight has no failed row' -Status $g.Status -Detail $g.Detail
}
catch { Add-SelfTestResult -Name 'Item 9: the preflight has no failed row' -Status FAIL -Detail $_.Exception.Message }
try {
    $ollama = Get-SimRigOllamaState
    $row = if ($null -ne $preflight) { @($preflight.Row | Where-Object { $_.Name -eq 'Ollama model in GPU memory' -or $_.Name -eq (Get-SimRigString -Key 'Preflight_OllamaName') })[0] } else { $null }
    $g = Get-Beta2OllamaGrade -Fact $ollama -Row $row
    Add-SelfTestResult -Name 'Item 13: Ollama' -Status $g.Status -Detail $g.Detail
}
catch { Add-SelfTestResult -Name 'Item 13: Ollama' -Status FAIL -Detail $_.Exception.Message }

# ---- 1, 12, 10. A Quiet and a Restore of the protected items only ----------------------------------------------------------
$quietDir = Join-Path $outDir 'quiet'
$protectedId = @($items | Where-Object { $null -ne $_.PSObject.Properties['Protected'] -and $_.Protected } | ForEach-Object { [string]$_.Id })
$only = @($protectedId | Select-Object -First 3)
try {
    # Review P8 fix 7: Actions reads an empty -Only as "no list", which is a full Quiet that closes programs. With no protected item
    # there is no Quiet at all.
    if ($only.Count -eq 0) { throw 'no protected item in the quiet list; the quiet was not run' }
    $logBefore = Get-SimRigTaskLogState
    $q = Invoke-ActionsChild -Operation Quiet -SessionDir $quietDir -Only $only
    $logDuring = Get-SimRigTaskLogState
    $snapshotFile = @(Get-ChildItem -LiteralPath $quietDir -Recurse -File -Filter 'snapshot.json' -ErrorAction SilentlyContinue)
    $snapshot = if ($snapshotFile.Count -ge 1) { Read-SimRigJson -Path $snapshotFile[0].FullName } else { $null }
    $rs = Invoke-ActionsChild -Operation Restore -SessionDir $quietDir
    $logAfter = Get-SimRigTaskLogState
    $g = Get-Beta2TaskLogGrade -Snapshot $snapshot -QuietStep @($q.Result.Steps) -RestoreStep @($rs.Result.Steps) -LogBefore $logBefore -LogDuring $logDuring -LogAfter $logAfter
    Add-SelfTestResult -Name 'Item 1: the task log, saved, turned on, put back' -Status $g.Status -Detail $g.Detail
    $rows = ConvertTo-QuietViewRow -Result $q.Result -QuietItem @($items) -Text (Get-SimRigQuietRowText)
    $refused = @($q.Result.Steps | Where-Object { $_.Status -eq 'Refused' }).Count
    $g = Get-Beta2ProtectedGrade -Row @($rows) -Verdict $rs.Result.Verdict -RefusedCount $refused
    Add-SelfTestResult -Name 'Item 12: protected rows are expected, the verdict is green' -Status $g.Status -Detail $g.Detail
    # Item 10, with the files of this session.
    $dest = if ([string]::IsNullOrWhiteSpace($NasRoot)) { 'x' } else { Get-NasBundlePath -NasRoot $NasRoot -SessionStamp ((Get-SessionStamp -Time $started) + '_beta2test') }
    $copy = if ([string]::IsNullOrWhiteSpace($NasRoot)) { $null } else {
        Copy-SimRigSessionToShare -NasRoot $NasRoot -SessionDir $quietDir -Destination $dest -Text @{
            NoSession = (Get-SimRigString -Key 'ShareCopy_MsgNoSession'); Unreachable = (Get-SimRigString -Key 'ShareCopy_MsgUnreachable')
            Copied = (Get-SimRigString -Key 'ShareCopy_MsgCopied'); Partial = (Get-SimRigString -Key 'ShareCopy_MsgPartial')
        }
    }
    $onShare = if ($null -ne $copy -and (Test-Path -LiteralPath $dest)) { @(Get-ChildItem -LiteralPath $dest -File).Count } else { 0 }
    $g = Get-Beta2ShareGrade -Copy $copy -NasRoot $NasRoot -FilesOnShare $onShare
    Add-SelfTestResult -Name 'Item 10: the session folder reaches the share' -Status $g.Status -Detail $g.Detail
}
catch {
    Add-SelfTestResult -Name 'Items 1, 12, 10: Quiet, Restore, share' -Status FAIL -Detail $_.Exception.Message
    if (Test-Path -LiteralPath $paths.ActiveMarker) { try { [void](Invoke-ActionsChild -Operation Restore -SessionDir $quietDir) } catch { Write-Output 'The restore after the failure also failed. Run Restore in the console.' } }
}

# ---- 11. The deadman with a stale heartbeat ---------------------------------------------------------------------------------
try {
    $deadDir = Join-Path $outDir 'deadman'
    if ($only.Count -eq 0) { throw 'no protected item in the quiet list; the quiet was not run' }
    $q = Invoke-ActionsChild -Operation Quiet -SessionDir $deadDir -Only $only
    $stale = $false
    try {
        [System.IO.File]::WriteAllText($paths.WatchHeartbeat, ('{0} stale on purpose' -f $PID))
        [System.IO.File]::SetLastWriteTime($paths.WatchHeartbeat, (Get-Beta2StaleHeartbeatTime))
        $stale = (((Get-Date) - (Get-Item -LiteralPath $paths.WatchHeartbeat).LastWriteTime).TotalMinutes -gt 5)
    }
    catch { $stale = $false }
    $t0 = Get-Date
    Start-ScheduledTask -TaskPath '\SimRig\' -TaskName 'SimRigV4-Deadman'
    $deadline = $t0.AddMinutes(4)
    while ((Get-Date) -lt $deadline -and (Test-Path -LiteralPath $paths.ActiveMarker)) { Start-Sleep -Seconds 3 }
    Start-Sleep -Seconds 5
    $result = @(Get-ChildItem -LiteralPath $paths.Results -Filter 'Deadman-*.json' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $t0 } | Sort-Object LastWriteTime -Descending)
    $verdict = if ($result.Count -ge 1) { (Read-SimRigJson -Path $result[0].FullName).Verdict } else { $null }
    $taskGone = ($null -eq (Get-ScheduledTask -TaskPath '\SimRig\' -TaskName 'SimRigV4-Deadman' -ErrorAction SilentlyContinue))
    $g = Get-Beta2DeadmanGrade -HeartbeatMadeStale $stale -MarkerGone (-not (Test-Path -LiteralPath $paths.ActiveMarker)) -TaskGone $taskGone -Verdict $verdict -Seconds ([int]((Get-Date) - $t0).TotalSeconds)
    Add-SelfTestResult -Name 'Item 11: the deadman restores with a stale heartbeat' -Status $g.Status -Detail $g.Detail
}
catch { Add-SelfTestResult -Name 'Item 11: the deadman restores with a stale heartbeat' -Status FAIL -Detail $_.Exception.Message }
finally {
    Remove-Item -LiteralPath $paths.WatchHeartbeat -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $paths.ActiveMarker) {
        Write-Output 'The deadman did not finish: running a normal Restore so that Windows is not left quiet.'
        try { [void](Invoke-ActionsChild -Operation Restore -SessionDir (Join-Path $outDir 'deadman')) } catch { Write-Output 'That Restore failed too. Run Restore in the console.' }
    }
}

# ---- 5. The trace ---------------------------------------------------------------------------------------------------------------
# RIG-RESULT-P8 blocker 1 item 2: the look for xperf is its own try. A fault there is one FAIL row, not the end of the run.
$xperf = $null
$xperfFault = $false
try { $xperf = Resolve-XperfPath }
catch { $xperfFault = $true; Add-SelfTestResult -Name 'Item 5: the trace' -Status FAIL -Detail ('the look for xperf.exe failed: ' + $_.Exception.Message) }
if ($xperfFault) { }
elseif (-not $xperf) { Add-SelfTestResult -Name 'Item 5: the trace' -Status SKIP -Detail 'xperf.exe is not installed (Windows Performance Toolkit)' }
else {
    $traceDir = Join-Path $outDir 'trace'
    $redDir = Join-Path $outDir 'trace-reduced'
    $traceOpen = $null
    try {
        [void](New-Item -ItemType Directory -Path $traceDir -Force)
        $cpuBefore = Get-Beta2CpuMean -Seconds 30
        $traceOpen = $traceDir
        $s = Invoke-ActionsChild -Operation TraceStart -SessionDir $traceDir
        $cpuDuring = $null
        if ($s.ExitCode -eq 0) {
            Write-Output ('Trace running for {0} minutes. Leave the PC alone. If you close this window early, restart the PC before racing.' -f $TraceMinutes)
            $cpuDuring = Get-Beta2CpuMean -Seconds 30
            Start-Sleep -Seconds ([Math]::Max(1, ($TraceMinutes * 60) - 30))
        }
        $etl = @(Get-ChildItem -LiteralPath $traceDir -Filter 'hardfaults.*.etl' -File -ErrorAction SilentlyContinue)
        $etlMb = if ($etl.Count -ge 1) { [double]($etl[0].Length / 1MB) } else { 0.0 }
        $e = Invoke-ActionsChild -Operation TraceStop -SessionDir $traceDir
        $traceOpen = $null
        $reportPath = Join-Path $traceDir 'hardfaults.json'
        $report = if (Test-Path -LiteralPath $reportPath) { Read-SimRigJson -Path $reportPath } else { $null }
        $valid = ($null -ne $report -and [bool]$report.IsValid)
        $g = Get-Beta2TraceGrade -EtlMb $etlMb -CapMb (Get-SimRigHardFaultMaxFileMb) -ReportValid $valid -CpuBefore $cpuBefore -CpuDuring $cpuDuring -Minutes $TraceMinutes
        Add-SelfTestResult -Name 'Item 5: the trace, size and CPU' -Status $g.Status -Detail ($g.Detail + ('; start exit {0}, stop exit {1}' -f $s.ExitCode, $e.ExitCode))
        # The reduced flags, one minute, through the same Actions child (TraceStart -Reduced, TraceStop), in a folder of their own.
        [void](New-Item -ItemType Directory -Path $redDir -Force)
        $traceOpen = $redDir
        $rs = Invoke-ActionsChild -Operation TraceStart -SessionDir $redDir -Reduced
        if ($rs.ExitCode -eq 0) { Start-Sleep -Seconds 60 }
        $redEtl = @(Get-ChildItem -LiteralPath $redDir -Filter 'hardfaults.*.etl' -File -ErrorAction SilentlyContinue)
        $redMb = if ($redEtl.Count -ge 1) { [double]($redEtl[0].Length / 1MB) } else { 0.0 }
        $re = Invoke-ActionsChild -Operation TraceStop -SessionDir $redDir
        $traceOpen = $null
        $redReportPath = Join-Path $redDir 'hardfaults.json'
        $redReport = if (Test-Path -LiteralPath $redReportPath) { Read-SimRigJson -Path $redReportPath } else { $null }
        $redValid = ($null -ne $redReport -and [bool]$redReport.IsValid)
        $hasFile = { param($r) $null -ne $r -and @($r.ByFile).Count -gt 0 }
        $g = Get-Beta2ReducedTraceGrade -ReducedReportValid $redValid -ReducedHasFileIo (& $hasFile $redReport) -DefaultHasFileIo (& $hasFile $report) -ReducedMb $redMb -Minutes 1
        Add-SelfTestResult -Name 'Item 5: the reduced flags' -Status $g.Status -Detail ($g.Detail + ('; start exit {0}, stop exit {1}' -f $rs.ExitCode, $re.ExitCode))
    }
    catch {
        Add-SelfTestResult -Name 'Item 5: the trace' -Status FAIL -Detail $_.Exception.Message
    }
    finally {
        # Review P8 fix 6: whatever happened above, a trace that is still open is stopped through the Actions child (it checks that the logger
        # runs; a logger that somebody else runs is left alone: the child stops only a trace file of the app).
        # The read of the loggers is in a try too (review P8 round 2, nit 4): a throw here must not end the script before the last Restore.
        try {
            if ($null -ne $traceOpen -and (((& $xperf -loggers 2>&1) | Out-String) -match 'NT Kernel Logger')) {
                [void](Invoke-ActionsChild -Operation TraceStop -SessionDir $traceOpen)
            }
        }
        catch { Write-Output 'The trace could not be stopped. Restart the PC before racing.' }
    }
}

# ---- 15. The start marks ----------------------------------------------------------------------------------------------------------
try {
    [void](Test-ConsoleStartup -ReportPath (Join-Path $outDir 'startup.json') -Limit $(if ($kg.ContainsKey('Startup')) { $kg['Startup'] } else { $null }))
    $doc = Read-SimRigJson -Path (Join-Path $outDir 'startup.json')
    $marks = if ($null -ne $doc) { ($doc.Seconds.PSObject.Properties | ForEach-Object { '{0} {1} s' -f $_.Name, $_.Value }) -join ', ' } else { 'no startup report' }
    Add-SelfTestResult -Name 'Item 15: the start marks' -Status $(if ($null -ne $doc) { 'NOTE' } else { 'FAIL' }) -Detail ('recorded, not graded: ' + $marks)
}
catch { Add-SelfTestResult -Name 'Item 15: the start marks' -Status FAIL -Detail $_.Exception.Message }

}
catch {
    Add-SelfTestResult -Name 'The beta.2 test itself' -Status FAIL -Detail ('the script stopped: {0} (line {1})' -f $_.Exception.Message, $_.InvocationInfo.ScriptLineNumber)
    Write-Output ('The beta.2 test stopped by itself: {0}' -f $_.Exception.Message)
}
finally {
# ---- A last safety Restore (review P8 fix 8) ------------------------------------------------------------------------------------
# A Restore that came back with a bad exit code, without a throw, leaves the marker. Nothing above checks it again, so it is checked here.
# It is in the finally: it runs whatever happened above.
try {
    if (Test-Path -LiteralPath $paths.ActiveMarker) {
        $last = Invoke-ActionsChild -Operation Restore -SessionDir (Join-Path $outDir 'final-restore')
        Add-SelfTestResult -Name 'Windows was put back at the end' -Status FAIL -Detail ('Windows was still quiet at the end; a Restore was run (exit {0}, marker {1})' -f $last.ExitCode, $(if (Test-Path -LiteralPath $paths.ActiveMarker) { 'STILL THERE' } else { 'gone' }))
        Write-Output 'Windows was still quiet at the end; a Restore was run.'
    }
}
catch {
    Add-SelfTestResult -Name 'Windows was put back at the end' -Status FAIL -Detail ('Windows was still quiet at the end and the Restore failed: ' + $_.Exception.Message)
    Write-Output 'Windows was still quiet at the end and the Restore failed. Run Restore in the console.'
}

# ---- The report -----------------------------------------------------------------------------------------------------------------
# Also in the finally, so that a stop of the script still leaves a report with its FAIL row.
try {
$summary = Get-Beta2SummaryLine -Check $script:Checks.ToArray()
$lines = @($summary, '') + @($script:Checks | ForEach-Object { '{0,-4}  {1}{2}' -f $_.Status, $_.Name, $(if ($_.Detail) { " - $($_.Detail)" } else { '' }) })
[System.IO.File]::WriteAllText((Join-Path $outDir 'beta2-selftest.txt'), ($lines -join "`r`n"), [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText((Join-Path $outDir 'beta2-selftest.json'), ([ordered]@{ Schema = 'simrig.beta2-selftest/1'; Started = (Format-SimRigTime -Time $started); Summary = $summary; Check = @($script:Checks) } | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
Write-Output ''
Write-Output $summary
Write-Output (Get-SelfTestSummaryLine -Check $script:Checks.ToArray())
if ($transcriptOn) { try { [void](Stop-Transcript) } catch { Write-Output 'The run log could not be closed.' }; $transcriptOn = $false }
if (-not [string]::IsNullOrWhiteSpace($NasRoot)) {
    try { Write-Output (Copy-SelfTestReportToShare -NasRoot $NasRoot -Source 'Profile' -OutDir $outDir -Stamp ((Get-SessionStamp -Time $started) + '_beta2') -SelfTestDir ($paths.Logs + '\selftest')) } catch { Write-Output ('The report was not copied to the share: {0}' -f $_.Exception.Message) }
}
Write-Output ('Report: {0}' -f (Join-Path $outDir 'beta2-selftest.txt'))
}
catch { Write-Output ('The report could not be written: {0}' -f $_.Exception.Message) }
}
exit (Get-SelfTestExitCode -Check $script:Checks.ToArray())
