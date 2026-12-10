#requires -Version 7.0
<#
    SimRig.Strings.ps1

    Every user-visible string shown by SimRigConsole.View.ps1, in one file
    (requirement G-19). No string literal shown to a person may stay in
    the view or the controller - both look up their text here by key, so
    a later version can translate the app by replacing this one file.

    $script:SimRigStrings is a flat hashtable: Key (string) -> Text
    (string). Get-SimRigString resolves a key and never throws: a
    missing key logs to the verbose stream and returns the key itself,
    so a screen never shows a blank space when a key is misspelled.
#>

Set-StrictMode -Version 3.0

$script:SimRigStrings = @{

    # -- First run ----------------------------------------------------
    FirstRun_Title           = 'Welcome to SimRig Console'
    FirstRun_ChangesHeading  = 'What this app changes'
    # Text 1 of PUSH2-TEXTS-FOR-RICK-2026-10-03.md (Rick's "Yes"). On the rig, Initialize-ScreenText adds text 7.
    FirstRun_ChangesBody     = 'With your OK, it can turn off Multiplane Overlay and hardware-accelerated GPU scheduling (HAGS), and in one case change the power plan. It saves the old values first, and Undo tuning puts them back. On a PC that this version does not support, it changes no tuning settings.'
    FirstRun_NeverHeading    = 'What this app never does'
    FirstRun_NeverBody       = 'It never runs a fix without asking first. It never deletes a race session. It never sends anything off this PC unless you choose to share a report.'
    FirstRun_SessionFolder   = 'Your sessions save to:'
    FirstRun_ChangeFolder    = 'Change folder'
    FirstRun_DryRun          = 'Dry run (no changes)'
    FirstRun_Guide           = 'Open the guide'
    FirstRun_Continue        = 'Continue'
    FirstRun_ChangeFolderNote = 'To change this folder, open {0}, change the value SavePath.Session, and start SimRig again.'
    FirstRun_ChangeFolderNoFile = 'To change this folder, make the file {0} with the value SavePath.Session, and start SimRig again. Confirm the display layout once, on the My PC screen, and SimRig makes that file for you.'
    Screen_Back              = 'Back'

    # -- My PC ----------------------------------------------------------
    MyPc_Title               = 'My PC'
    MyPc_CpuCardTitle        = 'CPU'
    MyPc_GpuCardTitle        = 'GPU'
    MyPc_DisplayCardTitle    = 'Displays'
    MyPc_IracingCardTitle    = 'iRacing'
    MyPc_PeripheralsTitle    = 'Peripherals'
    MyPc_ConfirmDisplayLabel = 'Confirm display layout'
    # The layout on the card is an inference. These say what confirming it does, and
    # what it cannot do - correcting a wrong reading needs a picker that is not built.
    MyPc_ConfirmDisplayDoneTitle = 'Display layout confirmed'
    MyPc_ConfirmDisplayDoneText  = 'Saved as {0}. The gap table now grades against your answer instead of what this app worked out on its own. If that is not your layout, the app cannot be corrected here yet - tell Claude.'
    MyPc_ConfirmDisplayNoneTitle = 'Nothing to confirm'
    MyPc_ConfirmDisplayNoneText  = 'No display layout was read, so there is nothing to confirm yet. The Gaps screen says why it could not be read.'
    MyPc_ToolsCardTitle      = 'Tools'
    MyPc_InstallTool         = 'Install'
    MyPc_SessionSizeWarn     = 'Your session folder is large. Nothing is deleted automatically.'
    MyPc_OpenSessionFolder   = 'Open session folder'
    Session_Racing           = 'racing'
    Session_WaitingForSim    = 'waiting for iRacing'
    Session_BetweenSessions  = 'between sessions - still quiet'
    Session_Ending           = 'iRacing closed - finishing up'
    Session_Ended            = 'finished'
    MyPc_HardFaultTitle      = 'Hard-fault trace'
    MyPc_HardFaultStart      = 'Start hard-fault trace'
    MyPc_HardFaultStop       = 'Stop the trace and read it'
    MyPc_HardFaultIdle       = 'Records which programs wait on the disk while you drive. Start it before you go out, stop it when you come in. It writes to the session folder as it goes, so an interrupted trace still keeps what it had.'
    MyPc_HardFaultRunning    = 'Recording. Drive your stint, then come back and stop it.'
    MyPc_HardFaultNoSession  = 'Start a session first - the trace is saved with the session it covers.'
    MyPc_HardFaultDone       = '{0} hard fault(s) in {1}. Saved with the session.'
    MyPc_HardFaultNone       = 'No hard faults at all. On a warmed machine that is the answer to hope for.'

    # -- Gaps -------------------------------------------------------------
    Gaps_Title               = 'What SimRig checks'
    Gaps_FilterLabel         = 'Filter by severity'
    Gaps_FilterAutomationName = 'Filter gaps by severity'
    Gaps_Export              = 'Export table'
    Gaps_FixLabel            = 'Fix'

    # -- Score ------------------------------------------------------------
    Score_Title              = 'Score'
    Score_BeforeTitle        = 'Before'
    Score_AfterTitle         = 'After'
    Score_Limits             = 'This score is one session on one track. The iRacing-side engine stall does not go away with any Windows change.'
    Score_CaptureBefore      = 'Capture before'
    Score_CaptureAfter       = 'Capture after'

    # -- Share --------------------------------------------------------------
    Share_Title              = 'Share a report'
    Share_Why                = 'Your report helps people with your hardware. We publish the results on the site.'
    Share_PreviewLabel       = 'This is exactly what would be shared:'
    Share_Save               = 'Save report'
    Share_OpenIssue          = 'Open a rig report on GitHub'
    Share_Disable            = "Don't ask again"

    # -- About ---------------------------------------------------------------
    About_Title              = 'About SimRig Console'
    About_VersionLabel       = 'Version'
    About_CommitLabel        = 'Commit'
    About_HashLabel          = 'File hash'
    About_UpdateChecking     = 'Checking for updates...'
    # The update check is note only: it never downloads and never installs, so every
    # sentence here ends with the user deciding. 'Unknown' is said plainly rather than
    # dressed up as 'up to date', which is a claim the app would not have earned.
    About_UpdateNotChecked   = 'Not checked yet. Use Check for updates.'
    About_UpdateOff          = 'Update check is off. You can turn it on in settings.'
    About_UpdateNoAnswer     = 'Could not reach the update list. Nothing was sent from this PC.'
    About_UpdateUnreadable   = 'Could not read the update list: {0}'
    About_UpdateNoVersion    = 'This build does not say which version it is, so it cannot be checked.'
    About_UpdateNoLatest     = 'The update list does not say which version is newest.'
    About_UpdateCurrent      = 'Version {0} is the newest.'
    About_UpdateAvailable    = 'Version {0} is available. You have {1}. Download it from the site when you are ready.'
    About_UpdateProblem      = 'This version has a known problem: {0} Update to {1}.'
    About_UpdateProblemNoFix = 'This version has a known problem: {0} A fixed build is not out yet.'
    About_Credits            = 'Credits: no6969el, Tom Brice'
    About_BuyMeACoffee       = 'Buy Me a Coffee'
    About_CheckUpdate        = 'Check for updates'

    # -- Uninstall ------------------------------------------------------------
    Uninstall_Title          = 'Uninstall SimRig Console'
    Uninstall_Text           = 'This removes the app files. It does not touch your saved sessions, snapshots or settings. This cannot undo a tuning change that is still applied - use Undo tuning first.'
    Uninstall_Open           = 'Uninstall this app'
    Uninstall_Confirm        = 'Uninstall'
    # Shown instead of the dialog when something this app changed is still applied.
    # Not a warning on the dialog: a confirmation for something that cannot proceed
    # teaches people to click through confirmations.
    Uninstall_BlockedTitle   = 'Not yet - one thing first'
    Uninstall_StartedTitle   = 'Uninstall started'
    Uninstall_StartedText    = 'Setup is removing the program folder, the shortcuts and the sign-in task. Your sessions, settings and profiles stay where they are. This window closes when it is done.'
    Uninstall_NoSetupTitle   = 'Setup not found'
    Uninstall_NoSetupText    = 'Uninstalling is done by Setup.cmd, and it is not next to this app. Run Setup.cmd /uninstall from wherever you installed from.'
    Uninstall_Cancel         = 'Cancel'

    # -- Apply tuning: the second confirmation (A-FIX-02, spec 6) ---------------
    # {0} is the number of values, {1} the list of names. The restart sentence is
    # added only when the plan actually holds an item that needs one, because a
    # warning that is always there stops being read.
    # Push 2 of the unit tune, step 7b: the texts of PUSH2-TEXTS-FOR-RICK-2026-10-03.md (Rick's "Yes"),
    # word for word. The row number of the sheet is at the end of each line.
    Tuning_ConfirmTitle      = 'Confirm tuning changes'
    Tuning_ConfirmOne        = 'Apply tuning writes this value to Windows. It stays until you press Undo tuning:'   # 3
    Tuning_ConfirmMany       = 'Apply tuning writes these {0} values to Windows. They stay until you press Undo tuning:'   # 4
    Tuning_ConfirmItem       = '{0}: now {1}, new {2}.'   # 5
    Tuning_ConfirmUndo       = 'The app saves the old values first. Undo tuning puts back each value in this list. It works also after you close the app and open it again.'   # 6
    Tuning_ConfirmNoUndoSteering = 'Undo tuning does not put GPU interrupt steering back.'   # 7
    Tuning_ConfirmRestart    = 'Needs a Windows restart before it takes effect: {0}.'   # 8
    Tuning_ConfirmSkipOne    = 'One item already has a value that the app accepts. The app does not change it.'   # 9
    Tuning_ConfirmSkipMany   = '{0} items already have a value that the app accepts. The app does not change them.'   # 10
    Tuning_ApplySubtitle     = 'Writing the values that you ticked. Approve the Windows prompt.'   # 17
    # -- Apply tuning: the first ask, the tick list (step 7b) -------------------
    Tuning_TickTitle         = 'Apply tuning'
    Tuning_TickText          = 'Tick each change that you want. No item is ticked at the start.'   # 26
    Tuning_TickValue         = 'now {0}, new {1}'   # 27
    Tuning_ValueMpoNotSet    = 'on (not set)'   # 28
    Tuning_ValueHagsNotSet   = 'not set (Windows decides)'   # 28
    Tuning_ValueOff          = 'off ({0})'   # 28
    Tuning_ValueOn           = 'on ({0})'   # 28
    Tuning_ValuePlan         = '{0} ({1})'   # 28
    Tuning_PlanBalanced      = 'Windows Balanced'   # 28
    Tuning_NoChange          = 'No change. The value is already {0}, and the app accepts it.'   # 30
    Tuning_DetailMpo         = 'Turns Multiplane Overlay off.'   # 31
    Tuning_DetailPlan        = 'This PC has two CCDs, and the active plan parks no cores. Windows Balanced parks cores, so the game can stay on the V-Cache die.'   # 32
    Tuning_DetailHags        = 'Turning HAGS off stops frame generation in games that use it, and Windows needs a restart before the change takes effect.'   # 33
    # -- Fix GPU steering: the second confirmation (flag 7) ---------------------
    GpuFix_ConfirmTitle      = 'Confirm the GPU steering fix'
    GpuFix_ConfirmText       = 'This writes the interrupt steering policy and then restarts the graphics device so it takes effect now. Your screens will go black for a few seconds, and a program using the GPU can reset - close anything you care about first. {0} Undo tuning does not put this policy back.'   # 11
    GpuFix_ScopeDisplay      = 'Only the display function of the card is changed; its audio and USB functions are recorded and left alone.'
    GpuFix_ScopeAll          = 'Every function of the card is changed, because this profile asks for that.'

    Tuning_NothingTitle      = 'Nothing to apply'
    Tuning_NothingText       = 'Each tuning value on this PC already has a value that the app accepts. There is nothing to write.'   # 13

    # -- Race anyway (2026-11-08): an unfinished or partly restored session never blocks racing -------
    Banner_StillOnTitle      = 'Windows is still set up for racing'
    Unfinished_Text          = 'Put Windows back puts every setting back from the saved copy. Undo does the same. Race anyway starts a new session on top of this one: the saved copy of this session becomes the starting point of the new one, so putting the new session back still returns what this one saw before it changed anything.'
    RaceAnyway_StartTitle    = 'Racing on top of an unfinished session'
    RaceAnyway_StartText     = 'Session {0} was not fully put back. It stays on disk with its saved copy and the sign-in task. The new session uses that saved copy as its starting point, and the sign-in task stays armed until the new session is put back.'
    RaceAnyway_NoMarkerText  = 'No unfinished session is on disk, so the new session has no baseline.'
    RaceAnyway_TimelineEntry = 'Started on top of unfinished session {0}: its saved copy is the starting point'

    # -- The menu timeout and Quiet again (2026-11-08) -----------------------------------------------
    Timeout_Log              = 'the sim has been closed with the iRacing UI open for more than {0} minutes - restoring Windows'
    Timeout_Timeline         = 'At the iRacing menu for {0} minutes with no sim running - putting Windows back'
    QuietAgain_Title         = 'iRacing started again'
    QuietAgain_Text          = 'Windows was put back after the sim stayed closed for more than {0} minutes. Use the button to set it up for racing again.'

    # -- Strings of the main screen that were in code (review P5 fix 4) -----------------------------------
    Main_Tools_WatchTitle    = 'Watching {0} items'
    Main_Tools_WatchText     = 'Start the CapFrameX capture yourself. You can minimize this window. It also ends by itself about two minutes after you close iRacing completely.'
    Detail_ReadBackTitle     = 'Settings read back'
    Side_ThisSession_Title   = 'This session'
    Side_List_Key            = 'Settings list'
    Side_List_Value          = '{0} items'
    Side_Saved_Key           = 'Saved copy'
    Side_Saved_Value         = 'taken before anything changes'
    Side_Back_Key            = 'Put back'
    Side_Back_Value          = 'at the end of the session, or at your next sign-in'
    Side_Watch_Key           = 'Race watch'
    Side_Watch_Value         = 'event logs every 15 s, no action'
    Side_Report_Key          = 'Report'
    Side_Session_Title       = 'Session'
    Side_Elapsed             = 'Elapsed'
    Side_TurnedBack          = 'Turned back on'
    Side_TurnedBackValue     = '{0}, logged'
    Side_TasksFired          = 'Tasks fired'
    Side_Notes               = 'Notes'
    Side_IRacingSim          = 'iRacing sim'
    Side_SimRunning          = 'running'
    Side_SimClosed           = 'closed'
    Side_SimNotStarted       = 'not started yet'
    Side_CapFrameX           = 'CapFrameX'
    Side_CapFrameXValue      = 'start the capture yourself'
    Side_StepWatching        = '{0} - {1} turned back on'
    Close_Title              = 'SimRig Console'
    Close_WatchText          = 'A race is being watched and SimRig has Windows set up for it. Close anyway? SimRig puts everything back at your next sign-in.'

    # -- After the GPU steering fix ends: what to do next (review P5 fix 1, ANSWER-P5) ----------------------
    Main_Gpu_Done_Title      = 'GPU steering is set'
    Main_Gpu_Done_Text       = 'Each NVIDIA device reads back at the policy of this rig, and was restarted, so the policy is active now. On this rig Windows gives the GPU a new device ID at each restart, so SimRig checks again at each start. Undo tuning does not put this policy back. Click Start racing to start.'
    Main_Gpu_Nothing_Title   = 'GPU steering already reads right'
    Main_Gpu_Nothing_Text    = 'Each NVIDIA device already reads back at the policy of this rig. Nothing was written. Click Start racing to start.'
    Main_Gpu_Declined_Title  = 'GPU steering left as it is'
    Main_Gpu_Declined_Text   = 'You chose not to change it. Click Start racing to start anyway. SimRig will not ask again in this session.'
    Main_Gpu_Cancelled_Title = 'The Windows prompt was cancelled'
    Main_Gpu_Cancelled_Text  = 'GPU steering was not changed. Click Start racing to start anyway. SimRig will not ask again in this session.'
    Main_Gpu_Failed_Text     = 'GPU steering is not set as it should be. Click Start racing to start anyway. SimRig will not ask again in this session.'
    Main_Gpu_Ask_Banner_Title = 'GPU steering needs writing'
    Main_Gpu_Ask_Banner_Text = 'The GPU interrupt steering of this rig is missing or different. Answer the box "Confirm the GPU steering fix" to write it again, then approve the Windows prompt.'
    Banner_QuietNotRun       = 'Windows was not set up for racing'
    Banner_NothingToPutBack  = 'Nothing to put back'
    Detail_PracticeRunTitle  = 'Practice run - what Get ready would change'
    Banner_TraceNotStarted   = 'The trace did not start'
    Banner_TraceNotRead      = 'The trace could not be read'
    Banner_TraceNotStartedText = 'The trace did not start.'
    Banner_TraceRefusedText  = 'The trace did not start. The race goes on.'
    Banner_TraceNotReadText  = 'The trace stopped but could not be read.'

    # -- The rows of the quiet result (review P6 fix 7) -----------------------------------------------------
    QuietRow_ProtectedExpected = 'Protected by Windows - this is expected'
    QuietRow_RefusedNotProtected = '{0} was refused by Windows, and this item is not on the protected list: {1}'
    QuietRow_GroupDetail     = '{0} items, {1} skipped (not on this build or nothing to do), {2} protected by Windows - expected'

    # -- Setup /uninstall /removedata (beta.2 item 3, option A: the text says what the code deletes) ---
    Setup_RemoveDataWarning  = 'This deletes the data folder {0}: your settings, profiles and app logs. Your race sessions in {1} are kept. Delete them by hand if you want them gone. {2} itself is never deleted.'
    Setup_RemoveDataPrompt   = 'Type DELETE to confirm, or press Enter to keep them'

    # -- Console log, tuning (beta.2 item 4) --------------------------------------------------------
    Log_TuningNotSupported   = 'this version does not change tuning settings on this PC'
    Log_TestTimeout          = '[TEST] self-test run: the between-sessions timeout is {0} minutes, not 45'

    # -- The main screen, design C (beta.2 P5; DESIGN-C-approved.md, Rick 2026-11-29 19:43) ------------
    # The words a person sees. The code keeps Quiet, Preflight, Restore, Snapshot and Deadman; the screen never
    # says them (Main_BannedWord lists them, and a test reads every Main_ text against that list).
    Main_BannedWord          = 'Quiet|Preflight|Restore|Snapshot|Deadman|Reverts|Pause'
    Main_Checking_Title      = 'Checking your PC...'
    Main_Checking_Line       = 'This takes a few seconds.'
    Main_Ready_Title         = 'Ready to race'
    Main_Ready_Line          = 'Windows is normal. Nothing has been changed.'
    Main_Ready_Start         = 'Start racing'
    Main_Ready_Link          = 'Check again'
    Main_Ready_Hint          = 'SimRig turns off Windows background work until you finish.'
    Main_Option_Tools        = 'Also open CapFrameX and LatencyMon'
    Main_Option_Trace        = 'Record hard faults this session'
    Main_Note_One            = '1 note, safe to ignore: {0}'
    Main_Note_Many           = '{0} notes, safe to ignore: {1}'
    Main_Note_Details        = 'Show details'
    Detail_NeedsLook         = 'Needs a look ({0})'
    Detail_ByHand            = 'Check by hand ({0})'
    Detail_Rest              = 'Details: {0} OK, {1} recorded'
    Detail_Expected          = 'Expected: {0}. Found: {1}.'
    Detail_SafeYes           = 'Safe to ignore: yes.'
    Detail_SafeNo            = 'Safe to ignore: no.'
    Detail_ShowRest          = 'Show the {0} other checks'
    Detail_ShowFewer         = 'Show fewer'
    Main_NotReady_One        = '1 thing to look at'
    Main_NotReady_Many       = '{0} things to look at'
    Main_NotReady_Line       = 'You can still race.'
    Main_NotReady_Main       = 'Check again'
    Main_NotReady_Link       = 'Start anyway'
    Main_Changing_Title      = 'Getting Windows ready...'
    Main_Changing_Line       = '{0} of {1}. Approve the Windows prompt if you see one.'
    Main_Changing_LineNoCount = 'Approve the Windows prompt if you see one.'
    Main_Racing_Title        = 'Racing'
    Main_Racing_Line         = 'Windows background work is off until you finish.'
    Main_Racing_Main         = 'I''m done - put Windows back'
    Main_Putting_Title       = 'Putting Windows back...'
    Main_Putting_Line        = '{0} of {1}.'
    Main_Putting_LineNoCount = 'Approve the Windows prompt if you see one.'
    Main_Done_Title          = 'Windows is back to normal'
    Main_Done_Line           = '{0} of {1} settings put back and checked.'
    Main_Done_LineShare      = ' Logs are on the share.'
    Main_Done_Main           = 'Race again'
    Main_Done_Link           = 'Open report'
    Main_DoneBad_One         = '1 thing was not put back'
    Main_DoneBad_Many        = '{0} things were not put back'
    Main_DoneBad_Line        = 'Click "Try again".'
    Main_DoneBad_Main        = 'Try again'
    Main_DoneBad_Link        = 'Put everything back'
    Main_Unfinished_Title    = 'The last race did not finish'
    Main_Unfinished_Line     = 'Windows may still have background work turned off. Put it back, or race anyway.'
    Main_Unfinished_Main     = 'Put Windows back'
    Main_Unfinished_Link     = 'Race anyway'
    Main_Step_Check          = 'Check'
    Main_Step_GetReady       = 'Get ready'
    Main_Step_Race           = 'Race'
    Main_Step_PutBack        = 'Put back'
    # The iRacing word of the status bar, by the token the console keeps (running, not running, closed).
    Main_IRacing_Running     = 'running'
    Main_IRacing_NotRunning  = 'not running'
    Main_IRacing_Closed      = 'closed'
    Main_Bar_Normal          = 'Windows: normal'
    Main_Bar_Off             = 'Windows: background work off'
    Main_Bar_IRacing         = 'iRacing: {0}'
    Main_Bar_Checked         = 'Checked {0} - {1} OK'
    Main_Bar_CheckedNote     = 'Checked {0} - {1}'
    Main_Bar_CheckedNoTime   = 'Not checked yet'
    Main_Bar_NoteOne         = '1 note'
    Main_Bar_NoteMany        = '{0} notes'
    Main_Bar_TurnedBack      = 'Turned back on: {0}'
    Main_Bar_PutBack         = 'Put back: {0} of {1}'
    Main_Bar_LogsShare       = 'Logs: on the share'
    Main_Bar_LogsLocal       = 'Logs: on this PC'
    Main_Bar_TraceOff        = 'Trace: off'
    Main_Trace_Starting      = 'Starting the trace...'
    Main_Trace_Stopping      = 'Reading the trace...'
    Main_Trace_Line          = 'Approve the Windows prompt if you see one.'
    Main_Bar_TraceOn         = 'Trace: {0} of {1} MB'
    Main_QuietAgain_Title    = 'iRacing started again'
    Main_QuietAgain_Line     = 'Windows was put back while the sim was closed. Turn the background work off again to race.'
    Main_QuietAgain_Main     = 'Get Windows ready again'
    Main_Details_Title       = 'Details'
    Main_Details_Close       = 'Close'
    Main_More_DryRun         = 'Test run (changes nothing)'
    Main_More_Share          = 'Share a report'
    Main_More_OpenLog        = 'Open log'
    Main_More_OpenFolder     = 'Open session folder'
    Main_More_FixGpu         = 'Fix GPU steering'
    Main_More_ApplyTuning    = 'Apply tuning'
    Main_More_UndoTuning     = 'Undo tuning'
    Main_More_MyPc           = 'My PC'
    Main_More_Gaps           = 'What SimRig checks'
    Main_More_Score          = 'Score'
    Main_More_About          = 'About'
    Main_More_Details        = 'Show details'
    Main_More_Undo           = 'Undo every change this app made'
    Main_Ring_Ready          = 'Ready'
    Main_Ring_Racing         = 'Racing, {0}'
    Main_Ring_Working        = 'Working'
    Main_Ring_Warn           = 'Something to look at'
    Main_Ring_Done           = 'Done'
    Main_Ring_Bad            = 'Not everything was put back'
    Main_More                = 'More'

    # -- The panel "What SimRig changes" (beta.2 P6, design C) ---------------------------------------
    Panel_Title              = 'What SimRig changes'
    Panel_Intro_Before       = 'Nothing is changed now. When you start racing, SimRig turns these off:'
    Panel_Intro_Racing       = 'Turned off now. Everything comes back when you finish.'
    Panel_Intro_Done         = 'Everything is back the way it was before the race.'
    Panel_Intro_RacingApps   = 'Turned off now. Everything comes back when you finish, except the apps SimRig closed.'
    Panel_Intro_DoneApps     = 'Everything SimRig turned off is back on. The apps it closed stay closed.'
    Panel_Pill_Will          = 'Will turn off'
    Panel_Pill_Off           = 'Off'
    Panel_Pill_Protected     = 'Protected'
    Panel_Pill_Back          = 'Back on'
    Panel_Pill_Closed        = 'Closed'
    Panel_Pill_NotReopened   = 'Not reopened'
    Panel_Group_other_Name   = 'Other items'
    Panel_Protected_Suffix   = ' - protected'
    Panel_Desc_Protected_One = '{0} is protected by Windows.'
    Panel_Desc_Protected_Many = '{0} are protected by Windows.'
    Panel_Desc_Protected_All = 'All {0} are protected by Windows.'
    Panel_Foot_Before        = 'Last check {0}'
    Panel_Foot_BeforeNone    = 'Not checked yet'
    Panel_Foot_RacingNone    = 'No protected task ran by itself.'
    Panel_Foot_RacingOne     = '1 protected task ran by itself'
    Panel_Foot_RacingMany    = '{0} protected tasks ran by themselves'
    Panel_Foot_Done          = '{0} of {1} checked'
    Panel_ShowAll            = 'Show all {0} items'
    Panel_ShowFewer          = 'Show fewer'
    Panel_Close              = 'Close'
    Panel_Group_updates_Name = 'Windows Update and its helpers'
    Panel_Group_updates_Desc = 'No updates or restarts while you drive.'
    Panel_Group_maintenance_Name = 'Maintenance and disk cleanup'
    Panel_Group_maintenance_Desc = 'Defrag, disk checks, cleanup, system rating.'
    Panel_Group_diagnostics_Name = 'Diagnostics and compatibility checks'
    Panel_Group_diagnostics_Desc = 'Usage data, feedback and app compatibility tasks.'
    Panel_Group_edge_Name    = 'Edge and Store updaters'
    Panel_Group_edge_Desc    = 'Browser and app updates wait until you finish.'
    Panel_Group_defender_Name = 'Defender scans'
    Panel_Group_defender_Desc = 'Real-time scanning and the scheduled scan. Both come back after.'
    Panel_Group_services_Name = 'Services not needed to race'
    Panel_Group_services_Desc = 'Search, printing, Wi-Fi, Bluetooth audio, Xbox, Backblaze.'
    Panel_Group_gamebar_Name = 'Game Bar and USB power'
    Panel_Group_gamebar_Desc = 'Game capture off, USB devices never sleep.'
    Panel_Group_devices_Name = 'Device registration'
    Panel_Group_devices_Desc = 'Cloud check-ins.'
    Panel_Group_apps_Name    = 'Apps that are closed'
    Panel_Group_apps_Desc    = 'Closed when you start racing. SimRig does not open them again.'
    Panel_Group_apps_DescRacing = 'Closed now. SimRig does not open them again, so open them yourself after the race.'
    Panel_Group_apps_DescDone = 'These were closed when you started racing. SimRig does not open them again.'

    # -- Start-up (beta.2 item 15): the window is shown first, then the PC is read -----------------------
    Startup_ReadingFailedTitle = 'This PC could not be read'
    Startup_ReadingFailedLine  = 'SimRig could not read this PC, so it cannot check Windows. Click Check again to try once more.'
    Startup_ReadingFailedMain  = 'Check again'
    Log_MachineReadTooLong   = '[WARN] the PC was not read after {0} seconds; the screen offers Check again'
    Log_MachineReadUnavailable = '[WARN] the background reading had parts that the window thread could read ({0}); the window-thread reading is used. Background: {1}. Window: {2}'
    Main_BusyReading         = 'SimRig is still reading this PC. Try again in a few seconds.'
    Startup_ReadingTitle     = 'Reading this PC...'
    Startup_ReadingLine      = 'This takes a few seconds. Then the app checks Windows.'
    Log_MachineReadFailed    = '[WARN] the PC could not be read on the window thread either ({0}); the screen offers Check again'
    Log_MachineReadKept      = '[WARN] the background reading had parts that were not available ({0}); the second reading did not improve it ({1}), so the background reading stays'
    Log_MachineReadFallback  = '[WARN] the PC could not be read in the background ({0}); reading it in the window instead'

    # -- Ollama in the preflight (beta.2 item 13) ----------------------------------------------------
    Preflight_TaskProtected  = 'protected by Windows - its state needs admin rights to read; recorded, not graded'
    Preflight_DefenderNotReadableWith = 'not readable: {0}'
    Preflight_OllamaName     = 'Ollama model in GPU memory'
    Preflight_OllamaIdle     = 'none (Ollama is running, no model in GPU memory)'
    Preflight_OllamaNotRunning = 'none (Ollama is not running)'
    Preflight_OllamaUnreadable = 'could not be read: Ollama runs, but its API did not answer'
    Ollama_FixLine           = 'Ollama keeps a model in GPU memory after it answers, and a race then shares the GPU with it. Unload the model before you race: run "ollama stop <model name>" in a terminal, or quit Ollama from the tray icon. Then check again.'

    # -- The uninstaller (beta.2 item 3) -------------------------------------------------------------
    Setup_NotRemovedHoldsSession = 'Not removed: {0} holds the session folder {1}.'

    # -- The session copy to the share at session end (beta.2 item 10) -------------------------------
    ShareCopy_ReasonNoShare  = 'no share is set, so the session stays in its folder'
    ShareCopy_ReasonNoSession = 'there is no session folder to copy'
    ShareCopy_MsgNoSession   = 'the session folder is not there'
    ShareCopy_MsgUnreachable = '{0} is not reachable from this session'
    ShareCopy_MsgCopied      = '{0} file(s)'
    ShareCopy_MsgPartial     = '{0} copied, {1} not: {2}'
    ShareCopy_LogBusy        = 'share copy: skipped, the copy of an earlier session end is still running'
    ShareCopy_LogSkip        = 'share copy: not done - {0}'
    ShareCopy_LogStart       = 'share copy: copying the session folder to {0}'
    ShareCopy_LogDone        = 'share copy: {0} -> {1}'
    ShareCopy_LogWarn        = '[WARN] share copy: {0}: {1}'
    ShareCopy_LogTooLong     = '[WARN] share copy: no answer after {0} seconds; it is left to finish by itself, and Push copies the session again'
    ShareCopy_Timeline       = 'The session logs were not copied to the share ({0}). Push copies them when the share is back.'
}

function Get-SimRigString {
    <#
        .SYNOPSIS
        Resolves one string by key from $script:SimRigStrings. Never
        throws: a missing key logs to the verbose stream and returns the
        key itself, so the caller can spot it on screen instead of the
        function crashing the view.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string]$Key
    )

    if (-not $script:SimRigStrings.ContainsKey($Key)) {
        Write-Verbose "Get-SimRigString: no string for key '$Key'."
        return $Key
    }

    return $script:SimRigStrings[$Key]
}

function Get-SimRigPreflightText {
    <#
        .SYNOPSIS
        The texts of the preflight rows that the engine does not own, by short key. The engine does not load
        the strings file, so the caller passes this table to Get-PreflightCheck (-PreflightText).
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    return @{
        TaskProtected         = (Get-SimRigString -Key 'Preflight_TaskProtected')
        DefenderNotReadable   = (Get-SimRigString -Key 'Preflight_DefenderNotReadableWith')
        OllamaName            = (Get-SimRigString -Key 'Preflight_OllamaName')
        OllamaIdle            = (Get-SimRigString -Key 'Preflight_OllamaIdle')
        OllamaNotRunning      = (Get-SimRigString -Key 'Preflight_OllamaNotRunning')
        OllamaUnreadable      = (Get-SimRigString -Key 'Preflight_OllamaUnreadable')
        OllamaFix             = (Get-SimRigString -Key 'Ollama_FixLine')
    }
}

function Get-SimRigQuietRowText {
    <# The texts of ConvertTo-QuietViewRow, by short key. The engine does not load the strings file, so the caller passes this table (-Text). #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()
    return @{
        ProtectedExpected   = (Get-SimRigString -Key 'QuietRow_ProtectedExpected')
        RefusedNotProtected = (Get-SimRigString -Key 'QuietRow_RefusedNotProtected')
        GroupDetail         = (Get-SimRigString -Key 'QuietRow_GroupDetail')
    }
}
