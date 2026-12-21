# Invoking nvim

```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /dev/shm/clones /origin \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/clones/slang_server_build /build_ls \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /usr/share /usr/share \
  --ro-bind /var/tmp/isolation/sysroot/usr/include /usr/include \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  nvim -u /origin/nvim-tiny-ide/init.lua /origin/fedora-setup/sv/counter_tb.sv
```

## .slang configuration example
[.slang/server.json](https://github.com/reeloc10/fedora-setup/blob/main/sv/.slang/server.json)

## nvim health status
> [!TIP]
> While an sv file is opened, `:checkhealth vim.lsp` provides summary of LSP status.

Possible warnings:

1. File Watcher
```txt
vim.lsp: File Watcher
- File watch backend: libuv-watchdirs
- WARNING libuv-watchdirs has known performance issues. Consider installing inotify-tools.
```
- May matter for larger repositories where external build scripts or tools modify watched files on disk.
- `inotifywait` is provided by `inotify-tools-4.25.9.0-2.fc45.x86_64`, GPL licensed.
- May be reviewed using sysroot capability:
```bash
env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh inotify-tools-4.25.9.0-2.fc45.x86_64
```

## slang-server.nvim integration

The [slang-server.nvim](https://github.com/hudson-trading/slang-server.nvim) plugin is **omitted** in this minimal setup because standard Neovim LSP functionality already covers core editing workflows, and adding the plugin introduces extra plugin dependencies (`nui.nvim` plus optional pickers such as `FzfLua`, `Telescope`, or `Snacks Picker`).

### Why It Is Omitted (Dependency Scope)
- **Extra plugin dependencies:** `slang-server.nvim` depends on `nui.nvim` and integrates optional pickers (`FzfLua`, `Telescope`, or `Snacks Picker`) for hierarchy search, which conflicts with keeping the Neovim configuration lightweight and free of extra plugin trees.
- **Non-LSP extras vs. core LSP:** The plugin targets non-LSP extensions (hierarchy/cell views, code-lens instance/iteration selection, waveform helpers, and picker-backed hierarchy search) rather than basic LSP diagnostics, hover, or navigation.

### Notes if Enabled Later
- Verify `slang-server` is reachable in `PATH` inside your `bwrap` environment before opening `.sv` or `.svh` files.
- Keep `.slang/server.json` in the project root so `slang-server` resolves include directories and top-level modules consistently.
- Check `:checkhealth vim.lsp` to confirm `slang_server` attaches to SystemVerilog buffers.

## Simulation run
- Sysroot installation of `iverilog` and `yosys`: [init_verilog_simulation_env.zsh](https://github.com/reeloc10/fedora-setup/blob/main/init_verilog_simulation_env.zsh)
- Simulation demo and VCD generation (`tb_up_counter_w<WIDTH>.vcd` under `/var/tmp/isolation/output/sv/`): [init_verilog_test.zsh](https://github.com/reeloc10/fedora-setup/blob/main/init_verilog_test.zsh)
