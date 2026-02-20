# Localhost Monitor

Native macOS menu bar utility to inspect and control local development servers.

## What It Does

- Lists active localhost TCP listeners (`127.0.0.1`, `::1`, `localhost`, wildcard bindings).
- Shows process name, pid, command, and working directory (when available).
- Provides one-click `Open in Browser`.
- Provides one-click `Kill` (graceful `SIGTERM`, fallback to `SIGKILL`).
- Provides `Kill All` for all listed processes.
- Shows running AI tool instances for `codex`, `claude`, `gemini`, and `opencode` with pid, command, executable path, and launch location.

## Requirements

- macOS (SwiftUI menu bar app; tested through SwiftPM build flow)
- Xcode Command Line Tools / Swift toolchain

## Run

```bash
swift run
```

## Build Standalone App Bundle

```bash
./scripts/build-app-bundle.sh
```

This creates:

`dist/LocalhostMonitor.app`

## Test

```bash
swift test
```

## Notes

- Process discovery uses `lsof` and `ps`.
- Killing processes only works when the current user has permission to signal those pids.

## Privacy

- No logs are written by this app.
- No screenshots are taken by this app.
- No telemetry/analytics are sent by this app.
- No network calls are made by this app.
