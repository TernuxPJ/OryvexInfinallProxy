<div align="center">
  <img src="assets/icon.png" alt="OryvexInfinallProxy Icon" width="136" height="136" />
  <h1>OryvexInfinallProxy</h1>
  <p><strong>Zero-dependency, multi-account OpenAI-compatible proxy with an offline-first Obsidian Glass control panel.</strong></p>
  <p>
    <img src="https://img.shields.io/badge/Node.js-%E2%89%A520-1A7BFF?style=flat-square&labelColor=080C14" alt="Node.js >= 20" />
    <img src="https://img.shields.io/badge/Platforms-Windows%20%7C%20Linux-2EE58B?style=flat-square&labelColor=080C14" alt="Platforms" />
    <img src="https://img.shields.io/badge/Dependencies-0%20Runtime-479BFF?style=flat-square&labelColor=080C14" alt="Zero Dependencies" />
    <img src="https://img.shields.io/badge/License-MIT-1F2A3F?style=flat-square&labelColor=080C14" alt="MIT License" />
  </p>
</div>

---

## Overview

**OryvexInfinallProxy** turns one or more `infinall.ai` accounts into a reliable, local **OpenAI-compatible API server** (`/v1/chat/completions`, `/v1/models`) paired with a fast, offline-first **Obsidian Glass Web Control Panel**.

Built with **zero external runtime npm dependencies**, it ships with bundled local fonts (`Inter`, `InterDisplay`, `Roboto Mono`), custom Oryvex branding, automatic account rotation and failover, tool-call translation for coding agents, per-key rate limits, and automated Windows & Linux `.deb` release builds.

## Key Features

- **OpenAI-Compatible API (`/v1/chat/completions`, `/v1/models`)** — Works seamlessly with Cursor, Continue, Cline, Open WebUI, Claude Code routers, Python/Node OpenAI SDKs, and `curl`.
- **Multi-Account Pool & Automatic Failover** — Connect multiple accounts via **One-Time Email Code (OTP)** or **Email & Password**; automatically rotates on `429` rate limits, refreshes tokens, and retries transient network faults.
- **Full Tool-Calling Support** — Translates OpenAI `tools` / `tool_calls` schemas cleanly, strips internal call blocks from streamed responses, retries tool refusals, and preserves parallel tool results.
- **Offline-First Obsidian Glass Control Panel** — Served locally at `http://127.0.0.1:8787/panel` with bundled offline fonts and icons, live 7-day request chart, account health monitor, API key manager, model catalog browser, real-time request logs, and redacted/full state backups.
- **Privacy & Context Isolation** — Automatically clears upstream memory before each request (configurable), keeps one reusable upstream thread per API key, and disables message body logging by default.
- **Turnkey Windows & Linux Packages** — Portable Windows x64 ZIP (auto-bootstraps portable Node.js if missing, zero admin required) and Debian/Ubuntu `.deb` packages (with optional bundled Node.js runtime + `systemd` service).

---

## Quick Start

### Windows (Portable — No Install Required)

1. Download `OryvexInfinallProxy-v<Version>-Windows-x64.zip` from [GitHub Releases](https://github.com/TernuxPJ/OryvexInfinallProxy/releases/latest).
2. Extract the archive and double-click **`start.bat`** (or **`start-background.bat`** to run silently in the background).
3. On first launch, if a compatible Node.js runtime is not present, it automatically fetches a local portable Node.js copy into the `node/` folder without modifying your system.
4. The control panel opens automatically at **`http://127.0.0.1:8787/panel`**.

### Linux (Debian / Ubuntu `.deb`)

1. Download `OryvexInfinallProxy-v<Version>-Linux-amd64.deb` (bundled Node.js runtime) or `Linux-all.deb` (uses system Node.js >= 20) from [GitHub Releases](https://github.com/TernuxPJ/OryvexInfinallProxy/releases/latest).
2. Install and check status:
   ```bash
   sudo apt install ./OryvexInfinallProxy-v*-Linux-amd64.deb
   systemctl status infinall-proxy
   ```
3. Open **`http://127.0.0.1:8787/panel`** in your browser.

### From Source

```bash
git clone https://github.com/TernuxPJ/OryvexInfinallProxy.git
cd OryvexInfinallProxy
npm start
```

---

## Using the OpenAI-Compatible API

After adding at least one account and creating an API key in the control panel:

```bash
curl http://127.0.0.1:8787/v1/chat/completions \
  -H "Authorization: Bearer YOUR_PROXY_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "auto",
    "messages": [
      { "role": "user", "content": "Hello from OryvexInfinallProxy!" }
    ]
  }'
```

**Client configuration:**
- **Base URL:** `http://127.0.0.1:8787/v1`
- **API Key:** Key generated under **API keys** in `/panel`

---

## Development & Testing

```bash
# Run the full automated test suite (tools, e2e, load, network, panel)
npm test

# Build standalone Windows distribution
./packaging/build-windows.sh

# Build Linux .deb package (bundled Node.js)
./packaging/build-deb.sh
```

## License

Released under the [MIT License](LICENSE).
