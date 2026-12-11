# Installs the latest Git for Windows (64-bit), silently.
# The runner needs Git to check out your code. Install it BEFORE the runner,
# so the runner service sees Git on its PATH.
# Run in Windows PowerShell as Administrator.

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = "SilentlyContinue"   # makes downloads much faster in Windows PowerShell

if (Get-Command git -ErrorAction SilentlyContinue) {
    "Git is already installed: $(git --version)"
    return
}

"Finding the latest Git for Windows release..."
$release = Invoke-RestMethod "https://api.github.com/repos/git-for-windows/git/releases/latest" -Headers @{ "User-Agent" = "winserver-runner-setup" }
$asset = $release.assets | Where-Object { $_.name -match '^Git-[\d\.]+-64-bit\.exe$' } | Select-Object -First 1
if (-not $asset) { throw "Couldn't find the 64-bit installer. Download Git from https://git-scm.com/download/win instead." }

$installer = Join-Path $env:TEMP $asset.name
"Downloading $($asset.name)..."
Invoke-WebRequest $asset.browser_download_url -OutFile $installer -UseBasicParsing

"Installing (this takes a minute)..."
Start-Process $installer -ArgumentList "/VERYSILENT /NORESTART /NOCANCEL /SP-" -Wait
Remove-Item $installer -Force

# Refresh PATH in this window so git works straight away
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
"Installed: $(git --version)"
