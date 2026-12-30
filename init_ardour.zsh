# File: init_ardour.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"
OUTPUT="/var/tmp/isolation/output"

LV2_OUTPUT="$OUTPUT/lv2/reeloc-denoisers.lv2"

HOST_DISPLAY="${DISPLAY:-:0}"
HOST_XAUTH="${XAUTHORITY:-$HOME/.Xauthority}"
XEPHYR_DISPLAY=":99"
XEPHYR_RES="1280x720"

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

env \
  SYSROOT="$SYSROOT" \
  PACKAGES="$PACKAGES" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
    xorg-x11-server-Xephyr-21.1.26-1.fc45.x86_64 \
    xorg-x11-server-common-21.1.26-1.fc45.x86_64

zsh /dev/shm/clones/fedora-setup/init_openbox.zsh

mkdir -p /var/tmp/ardour-sandbox/sessions
mkdir -p /var/tmp/ardour-sandbox/home
mkdir -p /var/tmp/isolation/sysroot/usr/share/ardour9
mkdir -p /var/tmp/isolation/sysroot/usr/share/fonts
mkdir -p /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir -p /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir -p /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir -p /var/tmp/isolation/sysroot/usr/share/mime
mkdir -p /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir -p /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/sysroot/usr/share/pixmaps
mkdir -p /var/tmp/isolation/sysroot/usr/share/X11
mkdir -p /var/tmp/isolation/sysroot/usr/share/icons

mkdir -p /var/tmp/isolation/output/lv2

# Xephyr runs as a standalone X11 server on :99 without a window manager, so
# Ardour windows can't be moved/resized until a lightweight WM is started.
# Host GNOME/Mutter (`gnome-shell --nested`) is too heavy here: it pulls in
# D-Bus/session services, adds full shell widgets (top bar, shortcuts) that
# interfere with single-window OBS capture, and adds unnecessary CPU overhead
# under software rendering (llvmpipe).
#
# Extract openbox (~1.0 MiB, GPL-2.0-or-later, unmodified external binary) into
# the sysroot without touching the host:
#   zsh /dev/shm/clones/fedora-setup/init_openbox.zsh

local runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
local -a mutter_auth=("${runtime_dir}"/.mutter-Xwaylandauth.*(Nom[1]N))
local host_xauth_bind=()
if (( ${#mutter_auth[@]} )) && [[ -r "${mutter_auth[1]}" ]]; then
  host_xauth_bind=(--ro-bind "${mutter_auth[1]}" /run/host.Xauthority)
elif [[ -n "${HOST_XAUTH:-}" && -r "${HOST_XAUTH}" && "${HOST_XAUTH}" != *"/.mutter-Xwaylandauth."* ]]; then
  host_xauth_bind=(--ro-bind "${HOST_XAUTH}" /run/host.Xauthority)
elif [[ -r "${HOME}/.Xauthority" ]]; then
  host_xauth_bind=(--ro-bind "${HOME}/.Xauthority" /run/host.Xauthority)
fi

zsh "${0:A:h}/sysroot_common_env.zsh"

# Single bwrap: ephemeral /tmp, /run, & /var/lib/xkb evaporate on exit.
# Note: Xephyr connects to the host display via /host-x11 (if host X11 is
# reachable) and serves ardour9 on XEPHYR_DISPLAY via /tmp/.X11-unix.
bwrap \
  --unshare-all \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
  --tmpfs /var/lib/xkb \
  --dir /tmp/.X11-unix \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind /dev/shm/clones/fedora-setup /origin \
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
  --ro-bind /tmp/.X11-unix /host-x11 \
  --ro-bind "$(dirname "$LV2_OUTPUT")" /lv2 \
  --ro-bind "$SYSROOT/usr" /sysroot/usr \
  --bind /var/tmp/ardour-sandbox/home "$HOME" \
  --bind /var/tmp/ardour-sandbox/sessions /sessions \
  "${host_xauth_bind[@]}" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --symlink usr/bin /bin \
  --ro-bind /usr/share/icons /usr/share/icons \
  --ro-bind /usr/share/pixmaps /usr/share/pixmaps \
  --clearenv \
  --setenv XCURSOR_PATH /usr/share/icons:/usr/share/pixmaps \
  --setenv XCURSOR_THEME Adwaita \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv HOST_DISPLAY "$HOST_DISPLAY" \
  --setenv XEPHYR_DISPLAY "$XEPHYR_DISPLAY" \
  --setenv XEPHYR_RES "$XEPHYR_RES" \
  --setenv XAUTHORITY /tmp/xephyr.Xauthority \
  --setenv GDK_BACKEND x11 \
  --setenv GSK_RENDERER gl \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  --setenv LV2_PATH "/usr/lib64/lv2:/lv2:/sysroot/usr/lib64/lv2" \
  /usr/bin/zsh /origin/xephyr_ardour_entry.zsh
