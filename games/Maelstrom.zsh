# File: games/Maelstrom.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    Maelstrom-4.0.2-1.fc45.x86_64 \
    Maelstrom-data-4.0.2-1.fc45.noarch \
    SDL3_net-3.2.0-3.fc45.x86_64 \
    physfs-3.2.0-5.fc45.x86_64
