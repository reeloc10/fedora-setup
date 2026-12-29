# Fedora (45) - Tasks & TODO

## Neovim IDE

### Bugfixes

### Active / In Progress

### Backlog / Planned
- [ ] Add `--new-session --unshare-all --die-with-parent` to all bwrap commands
- [ ] Functional bwrap Steam client, Realm of the Mad God Exalt, Proton, permadeath, online MMO
- [ ] Functional bwrap Steam client, KORRIDOR, Proton, offline
- [ ] Functional bwrap Steam client, POC: Ember and Blade Demo, native Linux version
- [ ] Docs cleanup, init scripts, and refactoring Sound (Ardour/LV2)
- [ ] Godot Game engine LSP: `godot --headless --editor`: {GDScript, Zig (`gdextension_interface.h`)}

## Generic Core Features (Sysroot Included)
- [ ] **Delve (`dlv dap`)** integration test, Go language debugger
- [ ] **`dnf group info games` review using isolated bubblewrap**
- [ ] Evaluate **Godot, O3DE, Gazebo 3D, MuJoCo physics engine** POC on 720p and build environments (rendering/visualization may require GPU)
- [ ] **-L/production/usr/lib or -Wl,-rpath,/usr/lib** to avoid dependencies duplication during compilation
- [ ] **espeak-ng, flite TTS demo**
- [ ] **Ardour 9 tutorials**
- [ ] **Neovim tutorial**
- [ ] **Infinite Neovim features**
- [ ] **Blender tutorials**
- [ ] **Generate own background music**
- [ ] **Generate own badges**
- [ ] **Generate own emojis**
- [ ] **Generate own static PNG model**
- [ ] **Add daily redeem count to reeloc10bot (requires affiliate status)**
- [ ] **Join Fedora Quality (QA) via Fedora Join** ([Fedora Quality Docs](https://docs.fedoraproject.org/en-US/qa-docs/) / [Fedora Join](https://docs.fedoraproject.org/en-US/fedora-join/))

## Copilot Marathons (Last week Of Month)
- [ ] pylint fixes: [`nvim-tiny-ide/tiny_debugger.py`]

## Stretch Goals

## LLMs

## Completed - Generic
- [x] **Native Fedora 45 host fallback partition** (Fedora 45 host + Fedora 45 guest VM)
- [x] Tree-sitter section folding (`za` / `zM`) for Markdown files
- [x] **zsh/bash LSP in `fedora-setup` / `nvim-tiny-ide` (`bwrap` + RPM sysroots)**
  - Using `stubbedev/shell-lsp`
  - `shell_lsp` integration in `nvim-tiny-ide` (`sh`, `bash`, `zsh` filetypes)
- [x] **Audit & consolidate Go module overrides and build (`bwrap` + RPM sysroots)**
  - `stubbedev/shell-lsp` built **offline** successfully
- [x] System Verilog 2023 (Neovim IDE) - integrate WaveView VCD viewer - forked to https://github.com/reeloc10/WaveView
- [x] System Verilog 2023 (Neovim IDE) - integrate SystemVerilog files simulator (`yosys-0.67-3.20260713git22c15a7.fc45.x86_64`, paired with `iverilog`/`vvp` in `bwrap`)
- [x] Functional bwrap Steam client, POC: Halls of Torment(Prelude), native Linux version
- [x] System Verilog 2023 (Neovim IDE) - [MikePopoloski/slang](https://github.com/MikePopoloski/slang), [AndrewNolte/slang](https://github.com/AndrewNolte/slang), [slang-server](https://github.com/hudson-trading/slang-server), MIT licensed
- [x] Clangd C files (Neovim IDE additional language use case)
- [x] ZLS (Zig Language Server) (Neovim IDE additional language use case) - semantic + syntactic (over files), using ZLS
- [x] ZLS (Zig Language Server) sysroot isolated compilation
- [x] **Zig compiler integration for c and zig files** (sysroot isolated)
- [x] **Ardour 9 LV2 filters integration** Added rnnoise, speexdsp
- [x] **Native OpenAI-compatible API demo, utilizing llama.cpp framework and Granite models** - granite 4.2, 3B model only, 3GB memory
- [x] **More source control features**
- [x] **Markdown support refactoring with libtree-sitter-markdown**
- [x] **Wayland clipboard integration (`wl-clipboard`)** — pipe terminal output via `cat lua_dev.lua | wl-copy` and sync Neovim's `+` register (`"+y`, `"+p`)
- [x] GitHub Copilot Neovim integration - waived
- [x] Explore free API key in Google AI Studio (`GEMINI_API_KEY`) in a separate CLI project utilizing `urllib-inspector`, in Python - waived

## Completed - Neovim IDE
- [x] **Clangd C/C++ files (Neovim IDE) - debugger support (LLDB)**
  - Decoupled Apache-2.0 `lldb-dap` glue (`dap_transport.lua`, `dap_client.lua`, `dap_ui_buffer.lua`, `lldb_dap_config.lua`, `lldb_dap_integration.lua`) with hardened teardown and `resolve_clangd_cwd()` in `init.lua`
  - Pinned `puremourning/vimspector` (Apache-2.0) running confined in `bwrap` (`invoke_vimspector_nvim.zsh`, `.vimspector.json`)
- [x] **ZLS / Zig files (Neovim IDE) - debugger support (LLDB)**
  - Enabled LLVM backend (`-fllvm`) in `invoke_zig_test.zsh`
  - Pinned `puremourning/vimspector` (Apache-2.0) running confined in `bwrap` (`invoke_vimspector_nvim_zig.zsh`, `.vimspector.zig.json` with `sourceMap` `/origin` -> `/workspace`)
- [x] Evaluating lighter Granite 4.2 official download and local use on CPU-powered Fedora 45
  - **Dependencies:** `llama.cpp` compilation
  - `clang` requires `gcc`'s `libstdc++-devel` and `gcc-c++` on Fedora 45.
- [x] Timer python demo in tests
- [x] git worktree documentation, excluded from the IDE
- [x] Shift may cause GitCommitVerbose editor quirk
- [x] Status bar Normal mode quirk in first insert
- [x] Fix `vim.api` completion and omnifunc desync in Lua modules
- [x] Refactor common diff browser session helpers to reduce redundancy
- [x] Tree-sitter markdown support for md files
- [x] Native pure-lua minimal debugger hook integration
- [x] Global history mode toggle (`t`) with star (`★`) target highlighting
- [x] Dedicated left-side files navigator buffer
- [x] Add basic markdown viewer
- [x] Optimize tree-sitter node queries for faster python parsing

## On Hold
- [ ] Evaluating [verible](https://github.com/chipsalliance/verible.git) - Apache 2.0 license, yet built using Bazel which I could not adjust to Fedora
- [ ] Evaluating llama.cpp compilation with Vulkan API
  ```bash
  dnf install clang cmake ninja-build glslc spirv-headers-devel vulkan-loader-devel vulkan-tools --setopt install_weak_deps=0 --downloadonly
  ```
  * **Footprint:** Download ~120 MiB, additional footprint ~460 MiB.
  * Capability of using an isolated sysroot acquired, and using isolated clang ; However, Vulkan has no meaning with no external dGPU
  * Pending additional discrete GPU card.
