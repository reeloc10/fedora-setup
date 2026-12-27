# File: init_OXY2DEV_markview.nvim.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"
OUTPUT_HOME="/var/tmp/isolation/output/OXY2DEV_markview/home"

CLONED_FOLDER="/var/tmp/clones/markview.nvim"
CLONES_FOLDER="${CLONED_FOLDER:A:h}"

mkdir -p "$OUTPUT_HOME"

if [[ -e "$CLONED_FOLDER" ]] ; then
  echo "$CLONED_FOLDER exists, skipping clone stage"
else
  mkdir -p "$CLONES_FOLDER"
  cd "$CLONES_FOLDER"
  git clone https://github.com/OXY2DEV/markview.nvim --revision v29.0.0 --depth 20
  # ~ under 1 MB download, under 2 MB code, 103 MB in git history from media (GIF/MP4/PNG)
  # Use `git fetch --unshallow` if required later
fi

# rpm --root="$SYSROOT" --import "/usr/share/distribution-gpg-keys/fedora/RPM-GPG-KEY-fedora-45-primary"
if ! rpm --root="$SYSROOT" -q cascadia-mono-nf-fonts ; then
  env \
    SYSROOT="$SYSROOT" \
    PACKAGES="$PACKAGES" \
    zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
      cascadia-mono-nf-fonts-2407.24-5.fc45.noarch \
      alacritty-0.17.0-2.fc45.x86_64
fi

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind /dev/shm/clones /origin \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$CLONED_FOLDER" /external_markview.nvim \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr /usr \
  --ro-bind /etc/fonts /etc/fonts \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --bind "$OUTPUT_HOME" "$HOME" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv GDK_BACKEND wayland \
  --setenv FONTCONFIG_FILE /origin/fedora-setup/OXY2DEV_markview_fonts.conf \
  --setenv SHELL /usr/bin/sh \
  /sysroot/usr/bin/alacritty -e \
    /usr/bin/nvim \
    -u /origin/fedora-setup/test_OXY2DEV_markview.lua \
    /origin/fedora-setup/TODO.md

echo "passed"
