# File: invoke_clangd_nvim.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
WORKSPACE="/var/tmp/isolation/playgrounds/C/workspace"

if [[ ! -e "$SYSROOT/lib64" ]]; then
  ln -s usr/lib64 "$SYSROOT/lib64"
fi

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  touch "$SYSROOT/lib64/libgcc_s.so.1"
fi

if [[ ! -e "$SYSROOT/usr/lib64/libstdc++.so" ]]; then
  ln -s /usr/lib64/libstdc++.so.6 "$SYSROOT/usr/lib64/libstdc++.so"
fi

mkdir -p "$WORKSPACE"
cp -v /dev/shm/clones/fedora-setup/.clangd /dev/shm/clones/fedora-setup/oop_demo.cpp "$WORKSPACE"

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --bind "$WORKSPACE" /workspace \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --ro-bind /usr/lib/clang/23/include /sysroot/usr/lib/clang/23/include \
  --ro-bind /dev/shm/clones/fedora-setup /fedora-setup \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  /sysroot/usr/bin/clang++ \
    -g -O0 \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    /workspace/oop_demo.cpp \
    -o /workspace/oop_demo.bin

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /dev/shm/clones /origin \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --bind "$WORKSPACE" /workspace \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /usr/share /usr/share \
  --ro-bind /usr/lib/clang/23/include /usr/lib/clang/23/include \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin:/workspace:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  --chdir /workspace \
  nvim -u /origin/nvim-tiny-ide/init.lua /workspace/oop_demo.cpp

echo "Completed"
