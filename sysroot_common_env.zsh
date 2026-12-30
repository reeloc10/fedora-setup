# File: sysroot_common_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="${SYSROOT:-/var/tmp/isolation/sysroot}"
OUTPUT="${OUTPUT:-/var/tmp/isolation/output}"

mkdir -p "$SYSROOT/usr/lib64"
mkdir -p "$OUTPUT"

if [[ ! -e "$SYSROOT/lib64" ]]; then
  ln -s usr/lib64 "$SYSROOT/lib64"
fi

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  ln -s /lib64/libgcc_s.so.1 "$SYSROOT/lib64/libgcc_s.so.1"
fi

if [[ ! -e "$SYSROOT/usr/lib64/libstdc++.so" ]]; then
  ln -s /usr/lib64/libstdc++.so.6 "$SYSROOT/usr/lib64/libstdc++.so"
fi
