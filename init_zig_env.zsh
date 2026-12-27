# File: init_zig_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"

mkdir -p "$SYSROOT" "$PACKAGES"

echo "Current metalink urls:"
dnf --dump-repo-config="fedora updates" | grep metalink

reqs=(
  clang21-libs-21.1.8-10.fc45.x86_64
  clang21-resource-filesystem-21.1.8-10.fc45.x86_64
  lld21-libs-21.1.8-10.fc45.x86_64
  llvm21-filesystem-21.1.8-10.fc45.x86_64
  llvm21-libs-21.1.8-10.fc45.x86_64
  zig-0.16.0-2.fc45.x86_64
  zig-libs-0.16.0-2.fc45.noarch
)


env \
  SYSROOT="$SYSROOT" \
  PACKAGES="$PACKAGES" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh "${reqs[@]}"
