# File: init_zls_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
OUTPUT="/var/tmp/isolation/output"

ZLS_PATCHES_SOURCE="/dev/shm/clones/nvim-tiny-ide"
ZLS_OUTPUT="$OUTPUT/zls_output"
ZLS_CACHE_OUTPUT="/var/tmp/isolation/zls_cache_output"

ZLS_SRC="/var/tmp/isolation/zls_src"
THIRD_PARTY_PATCH="${ZLS_PATCHES_SOURCE}/3rd_party/zls/zls-remove-tracy.patch"


mkdir -p "$ZLS_SRC"
cd "$ZLS_SRC"

# Shallow copies, no git history
git clone --branch 0.16.0 --depth 1 "https://github.com/zigtools/zls.git"
# Dependencies
git clone --revision b886a2b0d5cee85ecbcc3089b863f7517cc9ff7f --depth 1 "https://github.com/zigtools/lsp-kit.git"
git clone --revision b39fe07e7fdbcf56e43ba2890b9f484f16969f90 --depth 1 "https://github.com/ziglibs/diffz"
git clone --revision d6d03830968cca6b7b9f24fd97ee348346a6905d --depth 1 "https://github.com/ziglibs/known-folders"

cp "$THIRD_PARTY_PATCH" "$ZLS_SRC/zls"

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --bind "$ZLS_SRC/zls" /zls \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /usr/share /usr/share \
  --clearenv \
  --setenv PATH /usr/bin \
  --chdir /zls \
  git apply zls-remove-tracy.patch

mkdir -p "$ZLS_OUTPUT"

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /cache \
  --ro-bind "$SYSROOT" /sysroot \
  --bind "$ZLS_OUTPUT" /zls_output \
  --ro-bind "$ZLS_SRC" /zls_src \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/sysroot/usr/lib64/llvm21/lib64 \
  --setenv HOME /cache \
  --setenv XDG_CACHE_HOME /cache \
  --chdir /zls_src/zls \
  /sysroot/usr/bin/zig build \
    -Doptimize=ReleaseSafe \
    --prefix /zls_output \
    --cache-dir /cache \
    --global-cache-dir /cache

mkdir -p "$ZLS_CACHE_OUTPUT"

python3 "$ZLS_PATCHES_SOURCE/zls_json_test.py" | bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /cache \
  --bind "$ZLS_CACHE_OUTPUT" /zls_cache_output \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$ZLS_OUTPUT" /zls_output \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/sysroot/usr/lib64/llvm21/lib64 \
  --setenv HOME /cache \
  --setenv XDG_CACHE_HOME /cache \
  /zls_output/bin/zls --log-file /zls_cache_output/zls.log
