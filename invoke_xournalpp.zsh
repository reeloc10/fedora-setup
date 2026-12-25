# File: invoke_xournalpp.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PREFS_HOME="/var/tmp/isolation/output/xournalpp/home"
DATA_DIR="/dev/shm/data"
script_name=${0:t}

typeset -a GDK_ARGS=()
# Workaround: force core X11 events so GTK3/Xwayland under bwrap doesn't drop
# continuous motion/drag events (prevents dotted strokes and broken selection drags).
GDK_ARGS+=(--setenv GDK_CORE_DEVICE_EVENTS 1)

mkdir -p "$PREFS_HOME"

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /opt \
  --ro-bind /usr/lib /usr/lib \
  --ro-bind /usr/share/icons /usr/share/icons \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glib-2.0 /usr/share/glib-2.0 \
  --ro-bind "$DATA_DIR" /data \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --ro-bind "$XAUTHORITY" /tmp/.Xauthority \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /etc/crypto-policies /etc/crypto-policies \
  --ro-bind /usr/share/crypto-policies /usr/share/crypto-policies \
  --ro-bind /etc/fonts /etc/fonts \
  --ro-bind /usr/share/fonts /usr/share/fonts \
  --ro-bind-try /usr/libexec /usr/libexec \
  --ro-bind-try /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind-try /etc/xdg /etc/xdg \
  --bind "$PREFS_HOME" "$HOME" \
  --clearenv \
  --setenv XDG_DATA_DIRS /sysroot/usr/share:/usr/share \
  --setenv HOME "$HOME" \
  --setenv DISPLAY "${DISPLAY:-:0}" \
  --setenv XAUTHORITY /tmp/.Xauthority \
  --setenv PATH /usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  "${GDK_ARGS[@]}" \
  /sysroot/usr/bin/xournalpp

echo "$script_name completed"
