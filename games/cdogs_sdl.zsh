# File: games/cdogs_sdl.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
  cdogs-sdl-0.7.3-20.fc45.x86_64 \
  SDL2_image-2.8.12-2.fc45.x86_64 \
  SDL2_mixer-2.8.2-1.fc45.x86_64 \
  enet-1.3.18-6.fc45.x86_64
