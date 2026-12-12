# File: games/alienarena.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    alienarena-7.72.4-1.fc45.x86_64 \
    alienarena-data-7.72.4-1.fc45.noarch \
    ode-double-0.16.6-4.fc45.x86_64 \
    opengl-games-utils-0.2-32.fc45.noarch \
    zenity-4.2.2-5.fc45.x86_64
