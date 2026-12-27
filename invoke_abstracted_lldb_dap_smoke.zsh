# File: invoke_abstracted_lldb_dap_smoke.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
WORKSPACE="/var/tmp/isolation/playgrounds/C/workspace"
FEDORA_SETUP="/dev/shm/clones/fedora-setup"

bwrap \
  --unshare-all --new-session --die-with-parent \
  --dev /dev --proc /proc --tmpfs /tmp \
  --bind "$WORKSPACE" /workspace \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$FEDORA_SETUP" /fedora-setup \
  --ro-bind /usr/lib64 /usr/lib64 --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin --ro-bind /usr/share /usr/share \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  --setenv LUA_PATH "/fedora-setup/?.lua;;" \
  nvim -u NONE --headless \
    -c 'lua package.path = "/fedora-setup/?.lua;" .. package.path' \
    -c 'luafile /fedora-setup/run_abstracted_lldb_dap_smoke.lua'
