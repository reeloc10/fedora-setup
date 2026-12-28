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
  ln -s /lib64/libgcc_s.so.1 "$SYSROOT/lib64/libgcc_s.so.1"
fi

if [[ ! -e "$ZIG_OUTPUT" ]]; then
  mkdir -p "$ZIG_OUTPUT"
fi

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /cache \
  --ro-bind "$SYSROOT" /sysroot \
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
  -fllvm \
    -target x86_64-linux-gnu \
    --sysroot /sysroot \
    /origin/sysroot_main.zig \
    --cache-dir /cache \
    --global-cache-dir /cache \
    -femit-bin=/zig_output/test_bin_zig

#  --help
#--ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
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

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$ZIG_OUTPUT" /zig_output \
  --ro-bind /dev/shm/clones/nvim-tiny-ide /origin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /var/tmp/isolation/clones/llvm_build /build \
  --clearenv \
  --setenv PATH /sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH /build/lib64:/sysroot/usr/lib64/llvm23:/sysroot/usr/lib64:/usr/lib64:/lib64 \
  --setenv TERM "${TERM:-xterm-256color}" \
  /sysroot/usr/bin/lldb /zig_output/test_bin_zig

# for lldb built from sources:
# /build/bin/lldb /zig_output/test_bin_zig

# lldb python support unittest:
#  /build/bin/lldb --no-lldbinit \
#  -o 'script print("Python scripting works")' \
#  -o 'command script import /zig-0.16.0/tools/lldb_pretty_printers.py' \
#  -o quit

# Unused mount replaced by ln -s
#  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \

# lldb commands used for testing
# image lookup -r -n main
# breakpoint set --name sysroot_main.main
# run
# frame variable
# next
# bt
# continue
# quit

echo "Completed"
