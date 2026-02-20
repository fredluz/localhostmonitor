# Spec: Menu Bar Localhost Monitor

Created: Friday, February 20, 2026
Status: Approved

## Problem Statement
Developers running multiple local projects lose track of which servers are active, what ports they occupy, and how to stop them quickly. This wastes time and causes port conflicts, especially when servers are launched from mixed tools (terminal sessions, AI coding tools, and other CLIs).

## Proposed Solution
Build a native macOS menu bar app in SwiftUI (`MenuBarExtra`) that lists active localhost listener processes, shows port/process context, supports opening each server in the browser, and allows one-click process shutdown with graceful termination first and forced kill fallback.

## Requirements

### Functional
- [x] Show all currently listening localhost development processes in a menu bar window.
- [x] Display process name, pid, host binding, port, and command/cwd context when available.
- [x] Provide a manual `Refresh` button.
- [x] Provide `Open in Browser` action for each listed server.
- [x] Provide per-process `Kill` action that sends `SIGTERM`, then `SIGKILL` if needed.
- [x] Provide a `Kill All` action for all listed processes.
- [x] Include lightweight heuristics that label common dev stack types (Node, Python, Rails, etc.) when detectable.

### Non-Functional
- [x] Performance: refresh should complete in a few seconds for typical local dev workloads (<30 listeners).
- [x] Security: do not require root; only kill processes permitted by current user permissions.
- [x] Reliability: tolerate transient process exits during refresh/kill without crashing.

## Test Requirements

What should tests verify for this feature?
- [x] Unit tests for endpoint parsing (`127.0.0.1`, `::1`, wildcard bindings).
- [x] Unit tests for localhost candidate detection.
- [x] Unit tests for browser URL mapping from wildcard bindings to loopback host.
- [ ] Integration tests for end-to-end listener discovery and kill flow against spawned fixture processes (deferred).
- [ ] Edge cases to cover in integration: process exits between listing and kill, permission-denied kill, duplicate host bindings on same pid/port (deferred).

## Out of Scope
What we're explicitly NOT doing.
- Auto-refresh polling.
- Search and filtering UI.
- Persistent history of past processes.
- Deep process-tree management (parent/child orchestration).
- Non-localhost remote server management.

## Technical Notes
- Relevant existing code: repository starts empty, so app scaffolding is created from scratch as a Swift Package executable target.
- Database changes needed: none.
- API changes: none.

## Open Questions
- [ ] Whether to add launch-at-login behavior in a follow-up.
- [ ] Whether to support custom open URLs/schemes per process type in a follow-up.

## Acceptance Criteria
How do we know when it's done?
- App launches as a menu bar utility and shows a window UI when clicked.
- Clicking `Refresh` updates the list of localhost listeners bound to loopback/wildcard addresses.
- Each row supports `Open in Browser` and `Kill`, and kill uses TERM-first/KILL-fallback behavior.
- `Kill All` attempts to stop all listed unique pids and returns success/failure status counts.
- Unit tests for endpoint parsing and localhost URL mapping pass.
