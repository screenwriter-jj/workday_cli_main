# Workday CLI

A native command-line interface for the Workday API, built to work as a Claude Code skill.

## Why a CLI?

A CLI takes a different approach. It's a single binary. It runs, does its job, and exits. There's no daemon, no server, no background process holding your tokens in memory. Claude Code can invoke it directly as a skill — same developer experience, fewer moving parts.

The CLI advantages for this use case:

- **No runtime dependencies** — one binary, no Node.js, no Python, no Docker.
- **Stateless execution** — each invocation is isolated. No connection pools to manage, no process to monitor.
- **Native OS credential storage** — tokens live in macOS Keychain or Windows Credential Manager, not in plaintext files.
- **Simple distribution** — one command installs everything.

MCP is the right tool when you need persistent connections, streaming, or complex multi-step orchestration. For hitting a REST API with proper auth, a CLI is simpler and more secure.

## Key Decisions

### Easy to Install

**macOS:**
```sh
curl -fsSL https://raw.githubusercontent.com/favalos/workday_cli/main/install.sh | sh
```

**Windows (PowerShell):**
```powershell
iwr -useb https://raw.githubusercontent.com/favalos/workday_cli/main/install.ps1 | iex
```

No build tools, no manual setup.

### Security First

- **Credentials never leave your computer.** There is no server, no proxy, no third-party service in the middle. The CLI talks directly to the Workday API from your machine.
- **Tokens are stored in the OS credential store.** macOS Keychain on Mac; Windows Credential Manager on Windows. Not in plaintext files, not in environment variables.
- **OAuth runs over local HTTPS.** The callback server uses locally-trusted TLS certificates via `mkcert`, so the auth flow never touches plain HTTP.
- **Automatic token refresh.** When tokens are about to expire, the CLI refreshes them transparently. No manual re-authentication unless the refresh token itself has expired.

### Claude Code Skill

The installer places a `SKILL.md` in `~/.claude/skills/workday-cli/` (macOS/Linux) or `%USERPROFILE%\.claude\skills\workday-cli\` (Windows), so Claude Code knows how to use the CLI out of the box.

## Install

### macOS

```sh
curl -fsSL https://raw.githubusercontent.com/favalos/workday_cli/main/install.sh | sh
```

### Windows

Open PowerShell and run:

```powershell
iwr -useb https://raw.githubusercontent.com/favalos/workday_cli/main/install.ps1 | iex
```

The installer will:
1. Download `workday_cli.exe` to `%USERPROFILE%\.local\bin\`
2. Add that folder to your User PATH
3. Install `mkcert` (via winget, Chocolatey, Scoop, or direct download — whichever is available)
4. Generate locally-trusted TLS certificates in `%USERPROFILE%\.w-cli\`
5. Install the SKILL.md for Claude Code

You may need to restart PowerShell/your terminal after installation for PATH changes to take effect.

### Build from Source

Requires [Rust](https://rustup.rs/) (stable toolchain).

```sh
git clone https://github.com/favalos/workday_cli
cd workday_cli
cargo build --release
# Binary: target/release/workday_cli  (macOS/Linux)
# Binary: target\release\workday_cli.exe  (Windows)
```

## Workday Setup

Before initializing the CLI, register an API Client in your Workday tenant with the following settings:

![Register API Client](docs/register-api-client.png)

Key fields:
- **Client Name** — e.g. `Workday CLI Skill`
- **Client Grant Type** — `Authorization Code Grant`
- **Access Token Type** — `Bearer`
- **Redirection URI** — `https://localhost:8889/callback`
- **Scope (Functional Areas)** — select the areas you need (e.g. `Staffing`)

After saving, Workday will provide the **Authorization Endpoint**, **Token Endpoint**, **Client ID** and **Client Secret** needed for the next step.

## Initialize

After installing, authenticate with your Workday tenant:

```bash
workday_cli init \
  --auth-url https://<host>/<tenant>/authorize \
  --token-url https://<host>/<tenant>/token \
  --client-id <YOUR_CLIENT_ID> \
  --client-secret <YOUR_CLIENT_SECRET> \
  --environment <sandbox|production>
```

**Windows (PowerShell backtick for line continuation):**
```powershell
workday_cli init `
  --auth-url https://<host>/<tenant>/authorize `
  --token-url https://<host>/<tenant>/token `
  --client-id <YOUR_CLIENT_ID> `
  --client-secret <YOUR_CLIENT_SECRET> `
  --environment <sandbox|production>
```

This opens your browser for OAuth authentication. After you log in, the CLI receives the callback, exchanges the code for tokens, and stores everything securely in the OS credential store (Windows Credential Manager on Windows, Keychain on macOS).

## Troubleshooting (Windows)

### "mkcert is not installed"

Install mkcert, then re-run the installer:
```powershell
winget install FiloSottile.mkcert
mkcert -install
mkcert -cert-file $env:USERPROFILE\.w-cli\localhost.pem -key-file $env:USERPROFILE\.w-cli\localhost-key.pem localhost 127.0.0.1
```

### Credential Manager access

Windows may show a UAC prompt when `workday_cli` first writes to Credential Manager. Accept it to allow the CLI to store your tokens.

### "Failed to start HTTPS server on port 8889"

Another process is using port 8889. Find and stop it:
```powershell
netstat -ano | findstr :8889
taskkill /PID <PID> /F
```

### Browser doesn't open during init

The CLI prints the auth URL to the terminal if it can't open the browser automatically. Copy and paste it into your browser.

### Certificate errors in the browser

The local CA is not installed. Run:
```powershell
mkcert -install
```
Then delete the old certs and re-init:
```powershell
Remove-Item $env:USERPROFILE\.w-cli\localhost.pem, $env:USERPROFILE\.w-cli\localhost-key.pem
workday_cli init ...
```

### "Token refresh failed" / "Credentials not found"

Your session has expired. Re-run `workday_cli init` to re-authenticate.

## Help

For issues, questions, or feature requests, reach out at [github.com/favalos/workday_cli/issues](https://github.com/favalos/workday_cli/issues) or [LinkedIn](https://www.linkedin.com/in/favalosg/).
