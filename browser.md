# Browser Tools Deployment & Usage

## Overview

Two tools work together to provide browser automation for AI agents:

- **agent-browser** — CLI for browser automation (open, click, fill, screenshot, snapshot)
- **lightpanda** — Lightweight headless DOM engine (no graphical rendering)

## File Layout

```
/work/bin/
├── agent-browser          # Browser automation CLI
├── lightpanda             # Headless DOM engine
├── update-browser-tools.sh # Auto-update script
└── .lightpanda-version    # Version marker (auto-managed)

~/.agent-browser/
└── config.json            # agent-browser configuration
```

## Installation

### Prerequisites

- `gh` (GitHub CLI) — authenticated with repo access

### Install / Update

```bash
/work/bin/update-browser-tools.sh
```

Dry-run (show what would be downloaded without changing anything):

```bash
/work/bin/update-browser-tools.sh --dry-run
```

The script auto-detects platform (linux/macos) and architecture (x86_64/arm64), downloads the latest releases from:

- `vercel-labs/agent-browser` (GitHub Releases)
- `lightpanda-io/browser` (GitHub Releases)

## Configuration

Config file: `~/.agent-browser/config.json`

All configurations require `"native": true` to use locally installed binaries.

### Using Lightpanda (current)

```json
{
  "native": true,
  "engine": "lightpanda",
  "executablePath": "/work/bin/lightpanda"
}
```

### Using Chromium via CDP

```json
{
  "native": true,
  "cdp": "ws://<host>:<port>/devtools/browser/<id>"
}
```

## Usage

### Basic Commands

```bash
# Open a URL
agent-browser open https://example.com

# Get page text/DOM snapshot (primary way to read pages with lightpanda)
agent-browser snapshot

# Take screenshot (lightpanda returns placeholder — no graphical engine)
agent-browser screenshot --path /tmp/shot.png

# Click an element by ref
agent-browser click --ref e1

# Fill a text field
agent-browser fill --ref e2 --value "search query"

# Get text content
agent-browser get-text --ref e3

# Close browser
agent-browser close
```

### Annotated Screenshot

```bash
agent-browser screenshot --annotate --path /tmp/annotated.png
```

Overlays numbered labels on interactive elements. Each label corresponds to a `ref` (e.g., `@e1`) for subsequent click/fill commands.

## Lightpanda Limitations

Lightpanda is a pure DOM engine without graphical rendering:

- Screenshots return a placeholder image
- No visual layout or CSS rendering
- JavaScript execution is limited

**Strengths**: fast startup, low resource usage, ideal for text-based agent workflows (form filling, link clicking, content extraction).

For tasks requiring visual rendering (screenshot verification, CSS inspection), switch to Chromium via CDP config.
