<!--
File: LLDB_DAP_DESIGN.md
SPDX-License-Identifier: Apache-2.0
Copyright 2026 reeloc10
-->

# LLDB DAP Design (`fedora-setup`)

## Overview

This document captures the decoupled architecture for driving upstream LLVM's
`lldb-dap` inside a rootless `bubblewrap` (`bwrap`) sysroot environment from
Neovim using a minimal Lua client.

All repository changes in this design belong strictly to `fedora-setup`;
`nvim-tiny-ide` remains untouched during validation.

## Licensing & Policy

- **License:** Apache-2.0 (`SPDX-License-Identifier: Apache-2.0`)
- **Copyright:** Copyright 2026 reeloc10
- **Rationale:** Upstream `lldb-dap` (LLVM, Apache-2.0 with LLVM exception)
  and Neovim core (Apache-2.0) remain aligned with the repository's
  permissive license policy.

## Architectural Split

| Layer | File | Responsibility | Knows About | Portability / Reuse |
|---|---|---|---|---|
| **Transport & Framing** | `dap_transport.lua` | `vim.uv.spawn`, `Content-Length:` framing, byte buffering, `seq` correlation, pipe/timer/process teardown | Raw bytes, JSON envelopes, stdio/handle lifecycle | Mirrorable in Go, Zig, or Rust; swappable to TCP |
| **DAP Client / Session** | `dap_client.lua` | `initialize`, `launch`, breakpoints, `threads`, `stackTrace`, `scopes`, `variables`, `disconnect`, snapshot emission | Normalized frames, scopes, variables, stop reasons | Core state machine carries across C/C++, Zig, and Go |
| **UI Adapter (Neovim)** | `dap_ui_buffer.lua` | Splits, scratch buffers, formatting, scheduled redraws | Snapshot tables + callbacks | Neovim-specific (`fedora-setup` spike / future `nvim-tiny-ide`) |

## Data Flow & Boundaries

1. `dap_transport.lua` spawns `/sysroot/usr/bin/lldb-dap --no-lldbinit` inside
   `bwrap`, encodes `Content-Length:` frames, reassembles partial reads, and
   delivers decoded JSON messages to `dap_client.lua`.
2. `dap_client.lua` drives the DAP lifecycle (`initialize` -> `launch` ->
   `setFunctionBreakpoints` -> `configurationDone`), reacts to `stopped`
   events by draining `threads` -> `stackTrace` -> `scopes` -> `variables`, and
   emits immutable-style snapshots via `on_snapshot`.
3. `dap_ui_buffer.lua` (or a headless smoke callback) consumes snapshots
   without touching pipes, `seq` numbers, or `lldb-dap` CLI flags.

## Sandbox & Runtime Notes

- **Module resolution:** Because `dap_client.lua` loads `dap_transport`, ensure
  `/fedora-setup/?.lua` is present on `package.path` when running headless
  `nvim -u NONE --headless` checks inside `bwrap`.
- **Path & DWARF hygiene:** Keep `bwrap` mount translation (`/workspace` vs.
  host paths) in session launch arguments.
- **Explicit non-goals:** No `nvim-dap` `package.preload` shim, no
  `python3-lldb` dependency, and no modifications to `nvim-tiny-ide` during
  the `fedora-setup` smoke phase.
