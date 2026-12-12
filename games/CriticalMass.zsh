# File: games/CriticalMass.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
 CriticalMass-1.5-43.fc45.x86_64 \
SDL_image-1.2.12-43.fc45.x86_64 \
libmikmod-3.3.13-4.fc45.x86_64 \
 opengl-games-utils-0.2-32.fc45.noarch \
 tinyxml-2.6.2-34.fc45.x86_64 \
 zenity-4.2.2-5.fc45.x86_64 \
SDL_mixer-1.2.12-38.fc45.x86_64 \
fluidsynth-2.6.3-1.fc45.x86_64 \
sdl12-compat-1.2.76-1.fc45.x86_64
