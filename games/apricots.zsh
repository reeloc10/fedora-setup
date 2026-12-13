# File: games/apricots.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    apricots-0.2.9-5.fc45.x86_64 \
    alure-1.2-38.fc45.x86_64
