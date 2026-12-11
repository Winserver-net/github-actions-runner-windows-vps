# Downloads the latest GitHub Actions runner, connects it to your repository
# and installs it as a Windows service that starts after reboots.
# Run in Windows PowerShell as Administrator.
#
#   .\2-install-runner.ps1 -RepoUrl https://github.com/your-name/your-repo
#
# You'll be asked for the registration token: on GitHub, open the repository's
# Settings -> Actions -> Runners -> New self-hosted runner (Windows, x64) and copy
# the token after --token. It expires after one hour.

param(
    [Parameter(Mandatory = $true)][string]$RepoUrl,
    [string]$Name = "windows-vps-01",
    [string]$Labels = "windows-vps",
    [string]$Folder = "C:\actions-runner",
    [string]$ServiceAccount = ""     # optional, e.g. ".\runner": a limited Windows user. Empty = NETWORK SERVICE
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = "SilentlyContinue"

if (Test-Path (Join-Path $Folder ".runner")) {
    throw "A runner is already configured in $Folder. Remove it first with 5-remove-runner.ps1."
}

$token = Read-Host "Paste the registration token from GitHub"
if (-not $token) { throw "No token entered." }

# 1. Download the latest runner release
New-Item -ItemType Directory -Path $Folder -Force | Out-Null
"Finding the latest runner release..."
$release = Invoke-RestMethod "https://api.github.com/repos/actions/runner/releases/latest" -Headers @{ "User-Agent" = "winserver-runner-setup" }
$asset = $release.assets | Where-Object { $_.name -match '^actions-runner-win-x64-[\d\.]+\.zip$' } | Select-Object -First 1
if (-not $asset) { throw "Couldn't find the Windows x64 runner. Use the commands on GitHub's 'New self-hosted runner' page instead." }

$zip = Join-Path $Folder $asset.name
"Downloading $($asset.name)..."
Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing

# Check the download against the SHA-256 that GitHub publishes for the file
if ($asset.digest -match '^sha256:(.+)$') {
    $actual = (Get-FileHash $zip -Algorithm SHA256).Hash
    if ($actual -ne $Matches[1]) { Remove-Item $zip -Force; throw "Checksum mismatch: the download is damaged. Run the script again." }
    "Checksum OK."
}

Expand-Archive $zip -DestinationPath $Folder -Force
Remove-Item $zip -Force

# 2. Connect to GitHub and install as a service
$configArgs = @(
    "--unattended", "--url", $RepoUrl, "--token", $token,
    "--name", $Name, "--labels", $Labels, "--work", "_work", "--runasservice"
)
if ($ServiceAccount) {
    $cred = Get-Credential -UserName $ServiceAccount -Message "Password for the runner's Windows account"
    $configArgs += @("--windowslogonaccount", $ServiceAccount, "--windowslogonpassword", $cred.GetNetworkCredential().Password)
}

Push-Location $Folder
try {
    & .\config.cmd @configArgs
    if ($LASTEXITCODE -ne 0) { throw "config.cmd failed (exit code $LASTEXITCODE). If the token expired, get a new one and run again." }
} finally { Pop-Location }

""
"Done. Check it with .\3-check-runner.ps1"
"On GitHub (Settings -> Actions -> Runners) the runner '$Name' should show as Idle."
