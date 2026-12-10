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

typeset -a host_pkgs=()
typeset -a target_rpms=()

cd "$PACKAGES"
for pkg in "${reqs[@]}"; do
  echo "$pkg"
  if rpm -q "$pkg" >/dev/null 2>&1; then
    echo "$pkg already installed on main system"
    host_pkgs+=("$pkg")
  else
    echo "Downloading ${pkg}"
    dnf \
      --setopt="fedora.metalink=https://mirrors.fedoraproject.org/metalink?repo=fedora-\$releasever&arch=\$basearch&protocol=https" \
      --setopt="updates.metalink=https://mirrors.fedoraproject.org/metalink?repo=updates-released-f\$releasever&arch=\$basearch&protocol=https" \
      --setopt="install_weak_deps=0" \
      download "$pkg"
  fi
done

echo "Current RPM configuration"
dnf --dump-main-config | grep gpg

for F in "${reqs[@]}"; do
  if (( ${host_pkgs[(Ie)$F]} )); then
    echo "$F already on host, skipped"
    continue
  fi

  matches=(${PACKAGES}/${F}*.rpm(N))
  if (( ${#matches[@]} == 0 )); then
    echo "No matching RPM for $F" >&2
    exit 1
  fi
  if (( ${#matches[@]} > 1 )); then
    echo "Multiple RPMs matched ${PACKAGES}/${F}*.rpm: ${matches[*]}" >&2
    exit 1
  fi
  target_rpms+=("${matches[1]}")
done

if (( ${#target_rpms[@]} > 0 )); then
  rpm --checksig "${target_rpms[@]}"

  printf "Press Enter to confirm and continue installing into ${SYSROOT}\n"
  read -r _

  for rpm_file in "${target_rpms[@]}"; do
    rpm2cpio "$rpm_file" | cpio -idmuv -D "$SYSROOT"
  done
fi
