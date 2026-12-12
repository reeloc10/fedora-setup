# File: games/quake.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    quake3-demo-1.36-50.svn2102.fc43.x86_64 \
    autodownloader-0.5.0-17.fc45.noarch \
    opengl-games-utils-0.2-32.fc45.noarch \
    python3-cairo-1.28.0-8.fc45.x86_64 \
    python3-gobject-3.58.1-6.fc45.x86_64 \
    python3-six-1.17.0-10.fc45.noarch \
    quake3-1.36-50.svn2102.fc43.x86_64 \
    sdl12-compat-1.2.76-1.fc45.x86_64 \
    zenity-4.2.2-5.fc45.x86_64
