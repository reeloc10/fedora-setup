# File: init_LTS_25_openjdk.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
    java-25-openjdk-devel-25.0.5.1.2-1.1.fc45.x86_64 \
    java-25-openjdk-25.0.5.1.2-1.1.fc45.x86_64 \
    java-25-openjdk-crypto-adapter-25.0.5.1.2-1.1.fc45.x86_64 \
    java-25-openjdk-headless-25.0.5.1.2-1.1.fc45.x86_64 \
    javapackages-filesystem-6.5.1-6.fc45.noarch \
    lksctp-tools-1.0.21-4.fc45.x86_64 \
    mkfontscale-1.2.4-5.fc45.x86_64 \
    ttmkfdir-3.0.9-75.fc45.x86_64 \
    tzdata-java-2026f-1.fc45.noarch \
    xorg-x11-fonts-Type1-7.5-43.fc45.noarch
