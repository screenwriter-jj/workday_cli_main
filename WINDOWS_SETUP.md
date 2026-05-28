# Windows Setup Guide — Workday CLI

Follow these steps on your Windows machine to publish a GitHub release and install the CLI.

---

## Prerequisites

Install these once if you don't have them:

- **Git for Windows** → https://git-scm.com/download/win
- **GitHub CLI (optional but handy)** → https://cli.github.com
- A **GitHub account** (to host the repo)

---

## Step 1 — Create a new GitHub repo

1. Go to https://github.com/new
2. Name it `workday_cli`
3. Set it to **Private** or Public (your choice)
4. **Do NOT** initialize with a README — leave it empty
5. Click **Create repository**
6. Copy the HTTPS URL shown on the next page, e.g.:
   ```
   https://github.com/YOUR_GITHUB_USERNAME/workday_cli.git
   ```

---

## Step 2 — Create a Personal Access Token (PAT)

The Actions workflow needs permission to upload release assets.

1. Go to https://github.com/settings/tokens/new
2. Set a note: `workday_cli deploy`
3. Set expiration: 90 days (or as needed)
4. Check these scopes: **repo** (all) and **workflow**
5. Click **Generate token** and copy it — you won't see it again

---

## Step 3 — Unzip and push the source

Open **PowerShell** (or Git Bash) on your Windows machine.

```powershell
# 1. Unzip the package you got from Cowork
#    (adjust the path to wherever you saved workday_cli_windows.zip)
Expand-Archive -Path "$env:USERPROFILE\Downloads\workday_cli_windows.zip" `
               -DestinationPath "$env:USERPROFILE\workday_cli_src" -Force

# 2. Enter the folder
cd "$env:USERPROFILE\workday_cli_src\workday_cli_extracted\workday_cli-main"

# 3. Update the REPO variable in both installer scripts
#    Open install.ps1 and install.sh in Notepad and replace:
#      YOUR_GITHUB_USERNAME  →  your actual GitHub username
(Get-Content install.ps1) -replace 'YOUR_GITHUB_USERNAME', 'YOUR_ACTUAL_USERNAME' | Set-Content install.ps1
(Get-Content install.sh)  -replace 'YOUR_GITHUB_USERNAME', 'YOUR_ACTUAL_USERNAME' | Set-Content install.sh

# 4. Initialize git and make the first commit
git init
git add .
git commit -m "Initial commit: Windows-compatible Workday CLI"

# 5. Point to your new GitHub repo (paste your actual URL)
git remote add origin https://github.com/YOUR_ACTUAL_USERNAME/workday_cli.git

# 6. Push
git push -u origin main
```

When prompted for credentials:
- **Username**: your GitHub username
- **Password**: paste the PAT you created in Step 2

---

## Step 4 — Tag a release to trigger the build

```powershell
git tag v0.0.9
git push origin v0.0.9
```

This triggers the GitHub Actions workflow. It will:
- Build `workday_cli` (macOS binary) on `macos-latest`
- Build `workday_cli.exe` (Windows binary) on `windows-latest`
- Attach both to a GitHub Release named `v0.0.9`

**Watch the build:** https://github.com/YOUR_ACTUAL_USERNAME/workday_cli/actions

The build takes roughly 3–5 minutes.

---

## Step 5 — Install on your Windows machine

Once the Actions run shows a green checkmark:

```powershell
# One-line installer
iwr -useb https://raw.githubusercontent.com/YOUR_ACTUAL_USERNAME/workday_cli/main/install.ps1 | iex
```

This will:
1. Download `workday_cli.exe` from your GitHub release
2. Add `%USERPROFILE%\.local\bin` to your User PATH
3. Install `mkcert` and generate localhost TLS certificates
4. Install the Claude Code skill at `%USERPROFILE%\.claude\skills\workday-cli\`

**Restart PowerShell** after installation for PATH to take effect.

---

## Step 6 — Authenticate with Workday

```powershell
workday_cli init `
  --auth-url   https://<host>/<tenant>/authorize `
  --token-url  https://<host>/<tenant>/token `
  --client-id  <YOUR_CLIENT_ID> `
  --client-secret <YOUR_CLIENT_SECRET> `
  --environment <sandbox|production>
```

This opens your browser for OAuth. After you log in, tokens are stored securely in **Windows Credential Manager**. You're done.

---

## Verify everything works

```powershell
workday_cli --help
workday_cli worker details me
```

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `workday_cli` not found after install | Restart PowerShell; PATH updated for new sessions only |
| UAC prompt during cert install | Accept it — mkcert needs to install a local root CA |
| Browser doesn't open during `init` | Copy the printed URL and open it manually |
| Port 8889 already in use | `netstat -ano \| findstr :8889` then `taskkill /PID <pid> /F` |
| Actions workflow fails | Check the Actions tab in your repo; usually a missing `GITHUB_TOKEN` permission |
