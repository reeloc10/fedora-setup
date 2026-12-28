# File: init_clang_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"

mkdir -p {$SYSROOT,$PACKAGES}

# dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' download --arch=x86_64 <package>
echo "Current metalink urls:"
dnf --dump-repo-config="fedora updates" | grep metalink

clang_reqs=(
  binutils-2.47-1.fc45.x86_64
  clang-23.1.8-2.fc45.x86_64
  clang-libs-23.1.8-2.fc45.x86_64
  clang-resource-filesystem-23.1.8-2.fc45.x86_64
  clang-tools-extra-23.1.8-2.fc45.x86_64
  gcc-16.2.1-3.fc45.x86_64
  glibc-2.44-3.fc45.x86_64
  glibc-devel-2.44-3.fc45.x86_64
  kernel-headers-7.3.3-300.fc45.x86_64
  libgcc-16.2.1-3.fc45.x86_64
  libstdc++-16.2.1-3.fc45.x86_64
  libstdc++-devel-16.2.1-3.fc45.x86_64
  libxcrypt-4.5.2-4.fc45.x86_64
  libxcrypt-devel-4.5.2-4.fc45.x86_64
  llvm-filesystem-23.1.8-2.fc45.x86_64
  llvm-libs-23.1.8-2.fc45.x86_64
  llvm-23.1.8-2.fc45.x86_64
  lldb-23.1.8-2.fc45.x86_64
)

env \
  SYSROOT="$SYSROOT" \
  PACKAGES="$PACKAGES" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh "${clang_reqs[@]}"
