# File: init_slang_env.zsh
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
  tomlplusplus-3.4.0-8.fc45.x86_64
  tomlplusplus-devel-3.4.0-8.fc45.x86_64
  fmt-devel-12.1.0-3.fc45.x86_64
  boost-devel-1.90.0-13.fc45.x86_64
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

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/clones/slang /slang \
  --bind /var/tmp/isolation/clones/slang_build /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /var/tmp/isolation/sysroot/usr/include /usr/include \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /sysroot/usr/bin/cmake -G Ninja \
  -B /build -S /slang \
  -DCMAKE_SYSROOT=/sysroot \
  -DCMAKE_BUILD_TYPE=Release \
  -DSLANG_INCLUDE_TOOLS=ON \
  -DSLANG_INCLUDE_TESTS=OFF \
  -DSLANG_INCLUDE_DOCS=OFF \
  -DSLANG_INCLUDE_PYLIB=OFF \
  -DSLANG_INCLUDE_EXAMPLES=OFF \
  -DSLANG_USE_MIMALLOC=OFF \
  -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
  -DSLANG_USE_SYSTEM_FMT=ON \
  -DSLANG_USE_SYSTEM_BOOST=ON \
  -DSLANG_USE_SYSTEM_TOMLPLUSPLUS=ON \
  -DCMAKE_PREFIX_PATH=/sysroot/usr \
  -DCMAKE_FIND_ROOT_PATH=/sysroot

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/clones/slang /slang \
  --bind /var/tmp/isolation/clones/slang_build /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib /usr/lib \
  --ro-bind /usr/lib/clang /sysroot/usr/lib/clang \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /var/tmp/isolation/sysroot/usr/include /usr/include \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /sysroot/usr/bin/ninja-build -C /build -j2

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/clones/slang_build /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib /usr/lib \
  --ro-bind /usr/lib/clang /sysroot/usr/lib/clang \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64 /sysroot/lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /build/bin/slang --version

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/clones/slang_build /build \
  --ro-bind /dev/shm/clones/fedora-setup/sv /src \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib /usr/lib \
  --ro-bind /usr/lib/clang /sysroot/usr/lib/clang \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64 /sysroot/lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /build/bin/slang-tidy /src/counter_tb.sv

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/clones/slang_build /build \
  --ro-bind /dev/shm/clones/fedora-setup/sv /src \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib /usr/lib \
  --ro-bind /usr/lib/clang /sysroot/usr/lib/clang \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64 /sysroot/lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /build/bin/slang --lint-only -I /src /src/counter_tb.sv
