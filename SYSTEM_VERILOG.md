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
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh inotify-tools-4.25.9.0-2.fc45.x86_64
```
