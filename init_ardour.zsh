# File: init_ardour.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"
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

# amsynth
env \
  SYSROOT="$SYSROOT" \
  PACKAGES="$PACKAGES" \
zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh lv2-amsynth-plugin amsynth-data gtk2-2.24.33-29.fc45.x86_64

# soundfonts
env \
  SYSROOT="$SYSROOT" \
  PACKAGES="$PACKAGES" \
zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh fluid-soundfont-common fluid-soundfont-gm fluid-soundfont-gs musescore-soundfont

mkdir -p /var/tmp/ardour-sandbox/sessions
mkdir -p /var/tmp/ardour-sandbox/home
mkdir -p /var/tmp/isolation/sysroot/usr/share/ardour9
mkdir -p /var/tmp/isolation/sysroot/usr/share/fonts

bwrap \
  --unshare-all \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind /usr /usr \
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/ardour9 /usr/share/ardour9 \
  --ro-bind /usr/share/fonts /usr/share/fonts \
  --ro-bind /usr/share/fontconfig /usr/share/fontconfig \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --ro-bind "$(dirname $LV2_OUTPUT)" /lv2 \
  --ro-bind "$SYSROOT/usr" /sysroot/usr \
  --ro-bind /usr/lib64/libgcc_s.so.1 /sysroot/usr/lib64/libgcc_s.so.1 \
  --bind /var/tmp/ardour-sandbox/home "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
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
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  --setenv LV2_PATH "/usr/lib64/lv2:/lv2:/sysroot/usr/lib64/lv2" \
  /usr/bin/ardour9 -d --sync
