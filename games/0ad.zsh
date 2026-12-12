# File: games/0ad.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extrator.zsh \
    0ad-0.28.0-7.fc45.x86_64 \
    0ad-data-0.28.0-4.fc45.noarch \
    dejavu-sans-fonts-2.37-30.fc45.noarch \
    dejavu-sans-mono-fonts-2.37-30.fc45.noarch \
    enet-1.3.18-6.fc45.x86_64 \
    gloox-1.0.28-8.fc45.x86_64 \
    libidn-1.44-2.fc45.x86_64 \
    libmspack-0.10.1-0.17.alpha.fc45.x86_64 \
    miniupnpc-2.3.3-8.fc45.x86_64 \
    mozjs128-128.14.0-4.fc45.x86_64 \
    nvidia-texture-tools-2.1.2-17.fc45.x86_64 \
    pcre2-utf32-10.49-1.fc45.x86_64 \
    wxBase-3.2.11-1.fc45.x86_64 \
    wxGTK-3.2.11-1.fc45.x86_64 \
    wxGTK-gl-3.2.11-1.fc45.x86_64 \
    wxGTK-i18n-3.2.11-1.fc45.noarch
