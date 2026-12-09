# File: init_clang_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"
OUTPUT="/var/tmp/isolation/output"

mkdir -p {$SYSROOT,$PACKAGES}

# dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' download --arch=x86_64 <package>
echo "Current metalink urls:"
dnf --dump-repo-config="fedora updates" | grep metalink

clang_reqs=(
  binutils-2.47-1.fc45.x86_64
  clang-23.1.6-1.fc45.x86_64
  clang-libs-23.1.6-1.fc45.x86_64
  gcc-16.2.1-3.fc45.x86_64
  glibc-2.44-2.fc45.x86_64
  glibc-devel-2.44-2.fc45.x86_64
  kernel-headers-7.3.3-300.fc45.x86_64
  libgcc-16.2.1-3.fc45.x86_64
  libstdc++-16.2.1-3.fc45.x86_64
  libstdc++-devel-16.2.1-3.fc45.x86_64
  libxcrypt-4.5.2-4.fc45.x86_64
  libxcrypt-devel-4.5.2-4.fc45.x86_64
)

typeset -a host_pkgs=()

cd "$PACKAGES"
for pkg in "${clang_reqs[@]}"; do
    echo "$pkg"
    if rpm -q "$pkg" >/dev/null 2>&1; then
        echo "$pkg already installed on main system"
        host_pkgs+=($pkg)
    else
        echo "TODO: download ${pkg}"
        dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' --setopt install_weak_deps=0 download ${pkg}
    fi
done

echo "Current RPM configuration"
dnf --dump-main-config | grep gpg

# Verifying signature
rpm --checksig *.rpm

printf "Press Enter to confirm and continue"
read -r 1 _
printf "\n"

# Extracting rpms
for F in "${clang_reqs[@]}"; do
    echo $F
    if (( ${host_pkgs[(Ie)$F]} )); then
        echo "$F already on host, skipped extracting"
    else
        rpm2cpio "${F}.rpm" | cpio -idmv -D "$SYSROOT"
    fi
done

#bwrap ro mounts preparations
mkdir -p "$SYSROOT/lib64"
mkdir -p "$SYSROOT/usr/lib/clang/23/include"
mkdir -p "$OUTPUT"
