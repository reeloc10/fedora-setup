# File: invoke_zig_test.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
ZIG_OUTPUT="/var/tmp/isolation/output/zig_output"

if [[ ! -e "$SYSROOT/lib64" ]]; then
  ln -s usr/lib64 "$SYSROOT/lib64"
fi

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  touch "$SYSROOT/lib64/libgcc_s.so.1"
fi

if [[ ! -e "$ZIG_OUTPUT" ]]; then
  mkdir -p "$ZIG_OUTPUT"
fi

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /cache \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --bind "$ZIG_OUTPUT" /zig_output \
  --ro-bind /dev/shm/clones/nvim-tiny-ide /origin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/sysroot/usr/lib64/llvm21/lib64 \
  --setenv HOME /cache \
  --setenv XDG_CACHE_HOME /cache \
  /sysroot/usr/bin/zig build-exe \
    -target x86_64-linux-gnu \
    --sysroot /sysroot \
    /origin/sysroot_main.zig \
    --cache-dir /cache \
    --global-cache-dir /cache \
    -femit-bin=/zig_output/test_bin_zig

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$ZIG_OUTPUT" /zig_output \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/sysroot/usr/lib64/llvm21/lib64 \
  /zig_output/test_bin_zig
# Hello from isolated sysroot (Zig)!

echo "Completed"
