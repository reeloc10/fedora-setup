# File: xephyr_ardour_entry.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

# Ephemeral supervisor run inside bwrap (verbose errors, with set -x traces).
# Expects:
#   HOST_DISPLAY, XEPHYR_DISPLAY, XEPHYR_RES, XAUTHORITY
#   /host-x11 (read-only bind of host /tmp/.X11-unix)
#   /run/host.Xauthority (read-only bind of host Xauthority, if present)
#   /sysroot/usr/bin/Xephyr and /usr/bin/ardour9

set -euo pipefail
set -x

HOST_DISPLAY="${HOST_DISPLAY:-:0}"
XEPHYR_DISPLAY="${XEPHYR_DISPLAY:-:99}"
XEPHYR_RES="${XEPHYR_RES:-1280x720}"
XAUTH_INNER="${XAUTHORITY:-/tmp/xephyr.Xauthority}"
DISPLAY_NUM="${XEPHYR_DISPLAY#:}"
XKB_DIR="/usr/share/X11/xkb"
WM_BIN="${WM_BIN:-/sysroot/usr/bin/openbox}"

XPID=""
WMPID=""
cleanup() {
  local rc=$?
  if [[ -n "$WMPID" ]]; then
    kill "$WMPID" 2>/dev/null || true
    wait "$WMPID" 2>/dev/null || true
  fi
  if [[ -n "$XPID" ]]; then
    echo "[xephyr-entry] stopping Xephyr (pid=$XPID)" >&2
    kill "$XPID" 2>/dev/null || true
    wait "$XPID" 2>/dev/null || true
  fi
  rm -f "$XAUTH_INNER" "/tmp/.X11-unix/X${DISPLAY_NUM}" "/tmp/.X${DISPLAY_NUM}-lock" 2>/dev/null || true
  echo "[xephyr-entry] exiting with status $rc" >&2
  exit "$rc"
}
trap cleanup EXIT INT TERM

echo "[xephyr-entry] HOST_DISPLAY=$HOST_DISPLAY XEPHYR_DISPLAY=$XEPHYR_DISPLAY XEPHYR_RES=$XEPHYR_RES XAUTH_INNER=$XAUTH_INNER" >&2

if [[ ! -x /sysroot/usr/bin/Xephyr ]]; then
  echo "[xephyr-entry] ERROR: /sysroot/usr/bin/Xephyr is missing or not executable" >&2
  exit 1
fi

if [[ ! -x /usr/bin/ardour9 ]]; then
  echo "[xephyr-entry] ERROR: /usr/bin/ardour9 is missing or not executable" >&2
  exit 1
fi

# Ensure XKB scratch/compiled directory exists on the ephemeral tmpfs.
mkdir -p /var/lib/xkb/compiled
command -v xkbcomp >&2 || echo "[xephyr-entry] WARNING: xkbcomp not found in PATH" >&2

# Expose host X11 sockets at /tmp/.X11-unix for Xephyr to attach to its parent display.
if [[ -d /host-x11 ]]; then
  for s in /host-x11/X*; do
    [[ -e "$s" ]] || continue
    ln -sfn "$s" "/tmp/.X11-unix/$(basename "$s")"
    echo "[xephyr-entry] linked host socket $s -> /tmp/.X11-unix/$(basename "$s")" >&2
  done
else
  echo "[xephyr-entry] WARNING: /host-x11 not mounted" >&2
fi

# Ephemeral MIT-MAGIC-COOKIE for the nested display inside /tmp.
AUTH_ARGS=()
if command -v xauth >/dev/null 2>&1; then
  COOKIE="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
  xauth -f "$XAUTH_INNER" add "$XEPHYR_DISPLAY" . "$COOKIE" >&2
  AUTH_ARGS=(-auth "$XAUTH_INNER")
  echo "[xephyr-entry] generated ephemeral Xauthority at $XAUTH_INNER" >&2
else
  echo "[xephyr-entry] WARNING: xauth not found; starting Xephyr without -auth" >&2
fi

HOST_XAUTH_ARGS=()
if [[ -r /run/host.Xauthority ]]; then
  HOST_XAUTH_ARGS=(env "XAUTHORITY=/run/host.Xauthority")
  echo "[xephyr-entry] using host Xauthority /run/host.Xauthority" >&2
else
  echo "[xephyr-entry] WARNING: /run/host.Xauthority unreadable or absent" >&2
fi

XKB_ARGS=(-xkbdir "$XKB_DIR")

echo "[xephyr-entry] launching Xephyr on $XEPHYR_DISPLAY" >&2
env "DISPLAY=$HOST_DISPLAY" "${HOST_XAUTH_ARGS[@]}" \
  /sysroot/usr/bin/Xephyr "$XEPHYR_DISPLAY" \
    -screen "$XEPHYR_RES" \
    "${XKB_ARGS[@]}" \
    -nolisten tcp \
    -noreset \
    -verbosity 7 \
    -xkb-rules evdev \
    -xkb-model pc105 \
    -xkb-layout us \
    "${AUTH_ARGS[@]}" &
XPID=$!

READY=0
for _ in {1..50}; do
  if [[ -S "/tmp/.X11-unix/X${DISPLAY_NUM}" ]]; then
    READY=1
    break
  fi
  if ! kill -0 "$XPID" 2>/dev/null; then
    echo "[xephyr-entry] ERROR: Xephyr exited before socket X${DISPLAY_NUM} appeared" >&2
    wait "$XPID" || true
    exit 1
  fi
  sleep 0.1
done

if [[ "$READY" -ne 1 ]]; then
  echo "[xephyr-entry] ERROR: timed out waiting for /tmp/.X11-unix/X${DISPLAY_NUM}" >&2
  exit 1
fi

# Replace bare X11 root cross with standard pointer cursor if xsetroot is available.
if command -v xsetroot >/dev/null 2>&1; then
  DISPLAY="$XEPHYR_DISPLAY" XAUTHORITY="$XAUTH_INNER" \
    xsetroot -cursor_name left_ptr || true
fi

# Start a minimal window manager inside :99 so Ardour windows can be moved and resized.
if command -v "$WM_BIN" >/dev/null 2>&1; then
  DISPLAY="$XEPHYR_DISPLAY" XAUTHORITY="$XAUTH_INNER" \
    "$WM_BIN" >&2 &
  WMPID=$!
  sleep 0.3
  if ! kill -0 "$WMPID" 2>/dev/null; then
    echo "[xephyr-entry] ERROR: $WM_BIN exited early" >&2
    exit 1
  fi
fi

echo "[xephyr-entry] socket /tmp/.X11-unix/X${DISPLAY_NUM} ready; launching ardour9" >&2
DISPLAY="$XEPHYR_DISPLAY" XAUTHORITY="$XAUTH_INNER" \
  /usr/bin/ardour9 -d --sync
