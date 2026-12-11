# Shows whether the runner service is running, recent log lines and how much
# disk space build files use. Changes nothing.
# Run in Windows PowerShell as Administrator.

param([string]$Folder = "C:\actions-runner")

"=== Runner service ==="
$svc = Get-Service "actions.runner.*" -ErrorAction SilentlyContinue
if (-not $svc) { "No runner service found. Run 2-install-runner.ps1 first."; return }
$svc | Format-Table Name, Status, StartType -AutoSize

"=== Is a job running right now? ==="
if (Get-Process Runner.Worker -ErrorAction SilentlyContinue) { "Yes, a job is running." } else { "No: the runner is idle." }

"=== Last runner log lines ==="
$log = Get-ChildItem (Join-Path $Folder "_diag") -Filter "Runner_*.log" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($log) { Get-Content $log.FullName -Tail 15 } else { "No log yet." }

""
"=== Disk space ==="
$work = Join-Path $Folder "_work"
if (Test-Path $work) {
    $size = (Get-ChildItem $work -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    "Build files in _work: {0:N1} GB" -f ($size / 1GB)
}
$drive = Get-PSDrive ($Folder.Substring(0, 1))
"Free space on $($drive.Name):  {0:N1} GB" -f ($drive.Free / 1GB)
