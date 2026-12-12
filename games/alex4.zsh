# File: games/alex4.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    alex4-1.0-49.fc45.x86_64 \
    allegro-4.4.3.1-21.fc45.x86_64 \
    dumb-0.9.3-47.fc45.x86_64 \
    fluid-soundfont-common-3.1-37.fc45.noarch \
    fluid-soundfont-lite-patches-3.1-37.fc45.noarch \
    libXpm-3.5.19-4.fc45.x86_64 \
    libXxf86dga-1.1.6-8.fc45.x86_64
