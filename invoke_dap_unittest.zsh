# File: invoke_dap_unittest.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"

SYSROOT_PYTHONPATH="/sysroot/usr/lib/python3.15/site-packages:/sysroot/usr/lib64/python3.15/site-packages"
HOST_PYTHONPATH="/usr/lib/python3.15/site-packages:/usr/lib64/python3.15/site-packages"
NVIM_PYTHONPATH="${SYSROOT_PYTHONPATH}:${HOST_PYTHONPATH}"

ORIGIN="/dev/shm/clones"

if [[ ! -e "$SYSROOT/lib64" ]]; then
  ln -s usr/lib64 "$SYSROOT/lib64"
fi

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  ln -s /lib64/libgcc_s.so.1 "$SYSROOT/lib64/libgcc_s.so.1"
fi

if [[ ! -e "$SYSROOT/usr/lib64/libstdc++.so" ]]; then
  ln -s /usr/lib64/libstdc++.so.6 "$SYSROOT/usr/lib64/libstdc++.so"
fi

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs "$HOME" \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind "$ORIGIN" /origin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /usr/share /usr/share \
  --ro-bind /usr/lib/python3.15 /usr/lib/python3.15 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin:/workspace:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  --setenv PYTHONPATH "$NVIM_PYTHONPATH" \
  --setenv HOME "$HOME" \
  --chdir "$HOME" \
  python3 /origin/fedora-setup/dap_stdio_test.py \
  --adapter-id tiny-py \
  --program /origin/nvim-tiny-ide/tests/stream_oop_demo.py \
  --cwd /origin/nvim-tiny-ide \
  --function main \
  --breakpoint /origin/nvim-tiny-ide/tests/stream_oop_demo.py:100 \
  --evaluate "len(hot_items)" \
  --strict-protocol \
  -- python3 /origin/nvim-tiny-ide/tiny_dap_stdio.py

echo "Completed"
