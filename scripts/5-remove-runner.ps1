# Stops the runner service, unregisters the runner from GitHub and removes the service.
# Run in Windows PowerShell as Administrator.
#
# You'll be asked for a REMOVAL token: on GitHub, open Settings -> Actions -> Runners,
# click the runner, then Remove, and copy the token shown there.

param([string]$Folder = "C:\actions-runner")

if (-not (Test-Path (Join-Path $Folder "config.cmd"))) { throw "No runner found in $Folder." }

$token = Read-Host "Paste the removal token from GitHub"
if (-not $token) { throw "No token entered." }

Get-Service "actions.runner.*" -ErrorAction SilentlyContinue | Stop-Service -Force

Push-Location $Folder
try {
    & .\config.cmd remove --token $token
    if ($LASTEXITCODE -ne 0) { throw "Removal failed (exit code $LASTEXITCODE). If the token expired, get a new one and run again." }
} finally { Pop-Location }

"Runner removed. You can now delete $Folder if you no longer need it."
