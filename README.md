# Localhost Monitor

`Localhost Monitor` is a native macOS menu bar app for developers running multiple local projects.
It shows your localhost app servers and AI CLI processes in one grouped view, so you can quickly see what is running and kill what you do not need.

## Features

- Detects localhost dev servers (`npm`, `pnpm`, `yarn`, `bun`, common dev server commands).
- Detects running AI processes for `codex`, `claude`, `gemini`, and `opencode`.
- Groups processes by project/app directory.
- Prioritizes groups with localhost servers before AI-only groups.
- Lets you open localhost servers in the browser.
- Lets you kill individual processes with graceful `SIGTERM` then `SIGKILL` fallback.

## Requirements

- macOS (SwiftUI menu bar app; tested through SwiftPM build flow)
- Xcode Command Line Tools / Swift toolchain

## Quick Start

```bash
swift run
```

Build a standalone app bundle:

```bash
./scripts/build-app-bundle.sh
```

Output: `dist/LocalhostMonitor.app`

## Test

```bash
swift test
```

## Notes

- Process discovery is local and uses `lsof`/`ps`.
- Process kill only works for processes your macOS user can signal.

## Privacy

- No logs are written by this app.
- No screenshots are taken by this app.
- No telemetry/analytics are sent by this app.
- No network calls are made by this app.
