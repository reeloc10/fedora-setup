# File: games/asc.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    asc-2.8.0.2-32.fc45.x86_64 \
    SDL_image-1.2.12-43.fc45.x86_64 \
    SDL_mixer-1.2.12-38.fc45.x86_64 \
    SDL_sound-1.0.3-45.fc45.x86_64 \
    fluidsynth-2.6.3-1.fc45.x86_64 \
    libmikmod-3.3.13-4.fc45.x86_64 \
    pcre2-utf32-10.49-1.fc45.x86_64 \
    physfs-3.2.0-5.fc45.x86_64 \
    sdl12-compat-1.2.76-1.fc45.x86_64 \
    wxBase-3.2.11-1.fc45.x86_64
