# File: init_ardour.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
OUTPUT="/var/tmp/isolation/output"

LV2_OUTPUT="$OUTPUT/lv2/reeloc-denoisers.lv2"


# Get global PipeWire quantum to restore later
OLD_QUANTUM=$(pw-metadata -n settings 0 clock.force-quantum | grep -oP "value:'\K[^']+")
echo "OLD_QUANTUM=${OLD_QUANTUM}"

# Set PipeWire buffer quantum to 2048 frames
pw-metadata -n settings 0 clock.force-quantum 2048

printf "Press Enter to confirm and continue"
read -r 1 _
printf "\n"

mkdir -p /var/tmp/ardour-sandbox/{config,sessions}

bwrap \
  --unshare-all \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind /usr /usr \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$(dirname $LV2_OUTPUT)" /lv2 \
  --ro-bind "$SYSROOT/usr" /sysroot/usr \
  --bind /var/tmp/ardour-sandbox/config /home/twitch1/.config/ardour9 \
  --bind /var/tmp/ardour-sandbox/sessions /sessions \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv GSK_RENDERER gl \
  --setenv LV2_PATH "/usr/lib64/lv2:/lv2:/sysroot/usr/lib64/lv2" \
  /usr/bin/ardour9 -d --sync
