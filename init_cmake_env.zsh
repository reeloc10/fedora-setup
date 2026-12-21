# File: init_cmake_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"

mkdir -p "$SYSROOT" "$PACKAGES"

reqs=(
  cmake-4.3.0-7.fc45.x86_64
  cmake-data-4.3.0-7.fc45.noarch
  ninja-build-1.13.2-6.fc45.x86_64
  rhash-1.4.5-5.fc45.x86_64
)


env \
  SYSROOT="$SYSROOT" \
  PACKAGES="$PACKAGES" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh "${reqs[@]}"
