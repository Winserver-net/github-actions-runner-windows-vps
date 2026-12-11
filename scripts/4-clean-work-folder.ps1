# Deletes build files in C:\actions-runner\_work that haven't been used for a
# number of days. Skips the clean-up if a job is running.
# Run in Windows PowerShell as Administrator.
#
#   .\4-clean-work-folder.ps1                  # clean now (folders unused for 7+ days)
#   .\4-clean-work-folder.ps1 -Days 3
#   .\4-clean-work-folder.ps1 -Schedule        # clean every Sunday at 4:00 automatically
#   .\4-clean-work-folder.ps1 -Unschedule

param(
    [int]$Days = 7,
    [string]$Folder = "C:\actions-runner",
    [switch]$Schedule,
    [switch]$Unschedule
)

$TaskName = "Clean GitHub runner work folder"

if ($Unschedule) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    "Scheduled clean-up removed."
    return
}

if ($Schedule) {
    $target = "C:\Scripts\clean-runner-work.ps1"
    New-Item -ItemType Directory -Path "C:\Scripts" -Force | Out-Null
    Copy-Item $PSCommandPath $target -Force
    $action    = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$target`" -Days $Days -Folder `"$Folder`""
    $trigger   = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 4am
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
    "Scheduled: every Sunday at 4:00, deleting build folders unused for $Days+ days."
    return
}

if (Get-Process Runner.Worker -ErrorAction SilentlyContinue) {
    "A job is running. Skipping the clean-up; try again later."
    return
}

$work = Join-Path $Folder "_work"
if (-not (Test-Path $work)) { "Nothing to clean: $work doesn't exist."; return }

$cutoff = (Get-Date).AddDays(-$Days)
$freed = 0
# _work contains one folder per repository; runner tool folders (_tool, _actions, _temp) are kept
Get-ChildItem $work -Directory | Where-Object { $_.Name -notin @("_tool", "_actions", "_temp") -and $_.LastWriteTime -lt $cutoff } | ForEach-Object {
    $freed += (Get-ChildItem $_.FullName -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
    "Deleted: $($_.Name)"
}
"Freed about {0:N1} GB. Folders are recreated automatically on the next build." -f ($freed / 1GB)
