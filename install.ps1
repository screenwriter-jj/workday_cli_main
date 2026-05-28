#Requires -Version 5.1
<#
.SYNOPSIS
    Installs the Workday CLI for Windows.

.DESCRIPTION
    Downloads the workday_cli.exe binary, adds it to your User PATH,
    installs mkcert for local TLS, generates certificates, and installs
    the Claude Code skill (SKILL.md).

.EXAMPLE
    iwr -useb https://raw.githubusercontent.com/favalos/workday_cli/main/install.ps1 | iex
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$REPO    = "YOUR_GITHUB_USERNAME/workday_cli"   # <-- update this to your repo
$VERSION = "v0.0.9"                              # <-- update this to match your release tag
$BINARY_URL = "https://github.com/$REPO/releases/download/$VERSION/workday_cli.exe"
$SKILL_URL  = "https://raw.githubusercontent.com/$REPO/main/SKILL.md"

$BIN_DIR   = "$env:USERPROFILE\.local\bin"
$CERT_DIR  = "$env:USERPROFILE\.w-cli"
$SKILL_DIR = "$env:USERPROFILE\.claude\skills\workday-cli"

Write-Host "==> Installing workday_cli $VERSION" -ForegroundColor Cyan

# -----------------------------------------------------------------------
# 1. Download the binary
# -----------------------------------------------------------------------
Write-Host "==> Downloading workday_cli.exe ..."
New-Item -ItemType Directory -Force -Path $BIN_DIR | Out-Null
$binaryPath = Join-Path $BIN_DIR "workday_cli.exe"
Invoke-WebRequest -Uri $BINARY_URL -OutFile $binaryPath -UseBasicParsing
Write-Host "    Installed to $binaryPath"

# -----------------------------------------------------------------------
# 2. Add BIN_DIR to User PATH (if not already present)
# -----------------------------------------------------------------------
$userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
if ($userPath -notlike "*$BIN_DIR*") {
    Write-Host "==> Adding $BIN_DIR to User PATH ..."
    [Environment]::SetEnvironmentVariable(
        "PATH",
        "$BIN_DIR;$userPath",
        "User"
    )
    # Also update the current session
    $env:PATH = "$BIN_DIR;$env:PATH"
    Write-Host "    Done. Restart your terminal (or open a new PowerShell window) for PATH to take effect."
} else {
    Write-Host "==> $BIN_DIR is already on User PATH"
}

# -----------------------------------------------------------------------
# 3. Install mkcert (try winget → choco → scoop → direct download)
# -----------------------------------------------------------------------
Write-Host "==> Checking for mkcert ..."

function Install-Mkcert {
    # winget (built into Windows 10 1809+ / Windows 11)
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Host "    Installing mkcert via winget ..."
        winget install --id FiloSottile.mkcert --silent --accept-package-agreements --accept-source-agreements
        return
    }
    # Chocolatey
    if (Get-Command choco -ErrorAction SilentlyContinue) {
        Write-Host "    Installing mkcert via Chocolatey ..."
        choco install mkcert -y
        return
    }
    # Scoop
    if (Get-Command scoop -ErrorAction SilentlyContinue) {
        Write-Host "    Installing mkcert via Scoop ..."
        scoop install mkcert
        return
    }
    # Direct download fallback (latest GitHub release)
    Write-Host "    No package manager found. Downloading mkcert directly ..."
    $mkcertUrl = "https://dl.filippo.io/mkcert/latest?for=windows/amd64"
    $mkcertDest = Join-Path $BIN_DIR "mkcert.exe"
    Invoke-WebRequest -Uri $mkcertUrl -OutFile $mkcertDest -UseBasicParsing
    Write-Host "    mkcert downloaded to $mkcertDest"
}

if (-not (Get-Command mkcert -ErrorAction SilentlyContinue)) {
    Install-Mkcert
    # Refresh PATH in this session
    $env:PATH = [Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" +
                [Environment]::GetEnvironmentVariable("PATH", "User")
} else {
    Write-Host "    mkcert is already installed"
}

# -----------------------------------------------------------------------
# 4. Install local CA and generate certificates
# -----------------------------------------------------------------------
Write-Host "==> Installing local CA (may show a UAC prompt) ..."
mkcert -install

New-Item -ItemType Directory -Force -Path $CERT_DIR | Out-Null

$certFile = Join-Path $CERT_DIR "localhost.pem"
$keyFile  = Join-Path $CERT_DIR "localhost-key.pem"

if ((Test-Path $certFile) -and (Test-Path $keyFile)) {
    Write-Host "==> Certificates already exist in $CERT_DIR"
} else {
    Write-Host "==> Generating localhost certificates ..."
    mkcert -cert-file $certFile -key-file $keyFile localhost 127.0.0.1
    Write-Host "    Certificates created in $CERT_DIR"
}

# -----------------------------------------------------------------------
# 5. Install SKILL.md for Claude Code
# -----------------------------------------------------------------------
Write-Host "==> Installing Claude Code skill ..."
New-Item -ItemType Directory -Force -Path $SKILL_DIR | Out-Null
$skillPath = Join-Path $SKILL_DIR "SKILL.md"
Invoke-WebRequest -Uri $SKILL_URL -OutFile $skillPath -UseBasicParsing
Write-Host "    Installed to $skillPath"

# -----------------------------------------------------------------------
# Done
# -----------------------------------------------------------------------
Write-Host ""
Write-Host "==> workday_cli installed successfully!" -ForegroundColor Green
Write-Host "    Run 'workday_cli --help' to get started."
Write-Host "    You may need to restart your terminal for PATH changes to take effect."
Write-Host ""
Write-Host "Next step — authenticate with your Workday tenant:"
Write-Host "    workday_cli init ``"
Write-Host "      --auth-url   https://<host>/<tenant>/authorize ``"
Write-Host "      --token-url  https://<host>/<tenant>/token ``"
Write-Host "      --client-id  <YOUR_CLIENT_ID> ``"
Write-Host "      --client-secret <YOUR_CLIENT_SECRET> ``"
Write-Host "      --environment <sandbox|production>"
