# Security Policy

## Scope
This repository covers Fedora 45 setup, including:

- Reproducible Fedora 45 isolation scripts
- `bubblewrap` sysroot wrappers
- Test harnesses (such as `dap_stdio_test.py`)
- Local 3rd-party patch queues (such as `3rd_party/vimspector/`)

**Upstream** vulnerabilities in external projects—including `vimspector`,
Neovim, `bubblewrap`, `dnf`, or Fedora RPM packages—belong with their
respective upstream maintainers or Fedora bug trackers.

## Reporting a Vulnerability
Report security issues in repository scripts, namespace/mount handling, or
patch-application logic via GitHub **Private vulnerability reporting** on the
**Security and quality** tab rather than in a public issue.

Include:
- Commit hash or patch filename (e.g., `3rd_party/vimspector/0004-REPL-fresh-input-fix.patch`)
- Environment details (Fedora version, kernel, `bwrap` invocation)
- Minimal reproduction steps and expected vs. actual isolation behavior

## Attribution & License
Copyright (c) 2026 reeloc10 <reeloc10@users.noreply.github.com>

SPDX-License-Identifier: Apache-2.0

AI assisted: Gemini
