# File: scan_clam.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot-clamav"
OUTPUT="/var/tmp/isolation/output"
CLAMAV_OUTPUT="$OUTPUT/clamav"
SCANNED_FOLDER="/var/tmp/isolation/clones/WaveView"

mkdir -p "$CLAMAV_OUTPUT"

if [[ ! -e "$SYSROOT/lib64" ]]; then
  ln -s usr/lib64 "$SYSROOT/lib64"
fi

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  touch "$SYSROOT/lib64/libgcc_s.so.1"
fi

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --symlink usr/bin /bin \
  --bind "$CLAMAV_OUTPUT" /output \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --ro-bind "$SCANNED_FOLDER" /scanee \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  /sysroot/usr/bin/clamscan \
    --database=/sysroot/var/lib/clamav \
    --recursive \
    --infected \
    --log=/output/clamscan.log \
    /scanee

echo "Scan completed successfully"
