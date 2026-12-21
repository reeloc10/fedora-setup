# File: init_clang_test.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
OUTPUT="/var/tmp/isolation/output"

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  touch "$SYSROOT/lib64/libgcc_s.so.1"
fi

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --bind "$OUTPUT" /output \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --ro-bind /usr/lib/clang/23/include /sysroot/usr/lib/clang/23/include \
  --ro-bind /dev/shm/clones/fedora-setup /fedora-setup \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  /sysroot/usr/bin/clang \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    /fedora-setup/main.c \
    -o /output/test_bin

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$OUTPUT" /output \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /output/test_bin
