# File: init_go_minimal.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
    golang-bin-1.27.5-2.fc45.x86_64 \
    go-filesystem-3.8.0-3.fc45.x86_64 \
    golang-1.27.5-2.fc45.x86_64 \
    golang-src-1.27.5-2.fc45.noarch \
    golang-x-sys-devel-0.49.0-2.fc45.noarch
