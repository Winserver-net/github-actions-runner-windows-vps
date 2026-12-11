# GitHub Actions Self-Hosted Runner on a Windows VPS (PowerShell)

PowerShell scripts to **set up a GitHub Actions self-hosted runner on a Windows VPS or Windows Server**: install Git, download and register the runner as a Windows service, check it, clean up old build files and remove it again. Includes an example workflow.

Full step-by-step guide: **[How to Set Up a GitHub Actions Self-Hosted Runner on a Windows VPS (Step by Step)](https://www.winserver.net/blog/github-actions-self-hosted-runner-windows-vps/)**

## What's in this repository

| File | What it does | Changes your server? |
|---|---|---|
| `scripts/1-install-git.ps1` | Installs the latest Git for Windows (64-bit), silently | Yes |
| `scripts/2-install-runner.ps1` | Downloads the latest runner, checks the download, connects it to your repository and installs it as a service that starts after reboots | Yes |
| `scripts/3-check-runner.ps1` | Shows the service status, whether a job is running, recent log lines and disk space used by builds | No |
| `scripts/4-clean-work-folder.ps1` | Deletes build folders unused for 7+ days (skips if a job is running). `-Schedule` runs it every Sunday | Yes |
| `scripts/5-remove-runner.ps1` | Unregisters the runner from GitHub and removes the service | Yes |
| `examples/.github/workflows/windows-build.yml` | Example workflow that runs on this runner | – |

## Requirements

- Windows Server 2019, 2022 or 2025 (x64)
- **Windows PowerShell as Administrator**
- Memory: 4 GB for light builds, 8 GB or more for .NET, C++ or larger projects
- Owner of the repository (personal account), or admin access to it (organization)
- Outbound HTTPS to GitHub. **No inbound ports are needed**: the runner connects out to GitHub
- **Use with private repositories only.** On a public repository, anyone could open a pull request that runs code on your server

## Quick start

Click **Code → Download ZIP** and extract it. Open **PowerShell as Administrator** in the `scripts` folder:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

# 1. Install Git (before the runner, so the runner service can find it)
.\1-install-git.ps1
```

Install any other build tools your project needs now too (for example the .NET SDK, Visual Studio Build Tools or Node.js). On Windows Server 2025 you can also use `winget install --id Git.Git -e --source winget`.

```powershell
# 2. Install the runner
.\2-install-runner.ps1 -RepoUrl https://github.com/your-name/your-repo
```

When asked, paste the **registration token**: on GitHub, open your repository's **Settings → Actions → Runners → New self-hosted runner**, choose **Windows** and **x64**, and copy the value after `--token`. It expires after one hour.

```powershell
# 3. Check it
.\3-check-runner.ps1
```

On GitHub, the runner **windows-vps-01** should now show as **Idle**.

## Run your first workflow

Copy `examples/.github/workflows/windows-build.yml` into your repository at the same path (`.github/workflows/windows-build.yml`) and push to `main`, or run it from the **Actions** tab. The job runs on any runner with all three labels:

```yaml
runs-on: [self-hosted, windows, windows-vps]
```

Use `shell: powershell` in steps. `shell: pwsh` only works if PowerShell 7 is installed on the VPS.

## Options

```powershell
# Different name or labels
.\2-install-runner.ps1 -RepoUrl https://github.com/your-name/your-repo -Name build-01 -Labels "windows-vps,dotnet"

# Run the service as a limited Windows user instead of NETWORK SERVICE (recommended for production)
.\2-install-runner.ps1 -RepoUrl https://github.com/your-name/your-repo -ServiceAccount ".\runner"

# Clean build files every Sunday at 4:00
.\4-clean-work-folder.ps1 -Schedule
```

## Security tips

- Private repositories only, and a VPS used only for builds
- Don't run the runner on a server that also hosts your live website or database
- Store passwords and API keys as **GitHub secrets**, never in workflow files
- Keep Remote Desktop locked down: see [How to Stop RDP Brute-Force Attacks on a Windows VPS](https://www.winserver.net/blog/stop-rdp-brute-force-attacks-windows-vps/)
- Schedule Windows Update restarts for times when no builds run

## Troubleshooting

| Problem | Fix |
|---|---|
| "Running scripts is disabled on this system" | Run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force` in the same window |
| `config.cmd` fails with a token error | The token expired (1 hour) or was already used. Get a new one and run script 2 again |
| Runner shows **Offline** on GitHub | Run `Start-Service "actions.runner.*"` and check `3-check-runner.ps1` |
| Job waits forever ("Waiting for a runner") | The `runs-on` labels must match the runner's labels exactly |
| A tool isn't found in a build, but works when you're signed in | The service started before the tool was installed, or the tool was installed only for your user. Install it for all users, then run `Restart-Service "actions.runner.*"` |
| "Access denied" errors in a build | Give the service account access to that folder, or reinstall with `-ServiceAccount` and a dedicated user |
| "pwsh is not recognized" | Use `shell: powershell`, or install PowerShell 7 |
| Disk filling up | Run `4-clean-work-folder.ps1`, or schedule it with `-Schedule` |
| "A runner is already configured" | Remove it first with `5-remove-runner.ps1` |

GitHub's pricing for self-hosted runners has changed recently: check GitHub's billing documentation for the current status.

## License

[MIT](LICENSE). Provided as-is, without warranty. Test on a non-production server first.

---

Maintained by [Winserver](https://www.winserver.net/), Windows VPS hosting in Osaka, Japan. More scripts: [github.com/Winserver-net](https://github.com/Winserver-net)
