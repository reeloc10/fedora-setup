# File: init_firefox_sandboxed.sh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2027 reeloc10

set -euo pipefail
set -x


if [[ "${DO_NOT_RESET_PROFILE:-0}" == "1" ]]; then
  echo "Skipping profile reset"
else
  PROFILE=$(ls ~/.config/mozilla/firefox/ |  grep "\w\.Profile")
  echo "PROFILE = $PROFILE"
  rm -rf /var/tmp/ff-sandbox && mkdir -p /var/tmp/ff-sandbox/profile
  cp -rv ~/.config/mozilla/firefox/"$PROFILE"/* /var/tmp/ff-sandbox/profile/
  ls -la /var/tmp/ff-sandbox/profile/prefs.js
fi

bwrap \
  --ro-bind /usr /usr \
  --ro-bind /lib /lib \
  --ro-bind /lib64 /lib64 \
  --ro-bind /bin /bin \
  --ro-bind /sbin /sbin \
  --ro-bind /etc/resolv.conf /etc/resolv.conf \
  --ro-bind /etc/pulse /etc/pulse \
  --ro-bind /etc/ssl /etc/ssl \
  --ro-bind /etc/pki /etc/pki \
  --ro-bind /etc/fonts /etc/fonts \
  --ro-bind /etc/ld.so.conf.d /etc/ld.so.conf.d \
  --ro-bind /etc/ld.so.cache /etc/ld.so.cache \
  --proc /proc \
  --dev /dev \
  --tmpfs /tmp \
  --tmpfs /run \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --bind /var/tmp/ff-sandbox /var/tmp/ff-sandbox \
  --ro-bind "$XDG_RUNTIME_DIR/pulse/native" "$XDG_RUNTIME_DIR/pulse/native" \
  --setenv MOZ_CRASHREPORTER_DISABLE 1 \
  --setenv MOZ_TELEMETRY_REPORTING 0 \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --unshare-all \
  --share-net \
  --new-session \
  --die-with-parent \
  /usr/bin/firefox --no-remote --profile /var/tmp/ff-sandbox/profile
