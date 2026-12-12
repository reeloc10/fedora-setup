# File: games/KoboDeluxe.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    KoboDeluxe-0.5.1-49.fc45.x86_64 \
    SDL_image-1.2.12-43.fc45.x86_64 \
    sdl12-compat-1.2.76-1.fc45.x86_64
