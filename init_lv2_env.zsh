# File: init_lv2_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"
OUTPUT="/var/tmp/isolation/output"

LV2_WRAPPER_SOURCE="/dev/shm/clones/fedora-setup"
LV2_OUTPUT="$OUTPUT/lv2/reeloc-denoisers.lv2"

mkdir -p {$SYSROOT,$PACKAGES}

# dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' download --arch=x86_64 <package>
echo "Current metalink urls:"
dnf --dump-repo-config="fedora updates" | grep metalink

reqs=(
      lv2-1.18.10-5.fc45.x86_64
      lv2-devel-1.18.10-5.fc45.x86_64
      rnnoise-0.2-5.fc45.x86_64
      rnnoise-devel-0.2-5.fc45.x86_64
      speex-1.2.0-22.fc45.x86_64
      speex-devel-1.2.0-22.fc45.x86_64
      speexdsp-1.2.1-11.fc45.x86_64
      speexdsp-devel-1.2.1-11.fc45.x86_64
      lv2-eq10q
      lv2-x42-plugins
      lv2-ir-plugins
      lv2-mdala-plugins
      lv2-abGate
)

typeset -a host_pkgs=()

cd "$PACKAGES"
for pkg in "${reqs[@]}"; do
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
for F in "${reqs[@]}"; do
    echo "$F"
    if (( ${host_pkgs[(Ie)$F]} )); then
        echo "$F already on host, skipped extracting"
    else
        matches=(${F}*.rpm(N))
        if (( ${#matches[@]} == 0 )); then
            echo "No matching RPM for $F" >&2
            exit 1
        fi
        if (( ${#matches[@]} > 1 )); then
            echo "Multiple RPMs matched ${F}*.rpm: ${matches[*]}" >&2
            exit 1
        fi
        rpm2cpio "${matches[1]}" | cpio -idmv -D "$SYSROOT"
    fi
done

mkdir -p "$LV2_OUTPUT"

# ln -s /usr/lib64/librnnoise.so.0.4.1 /var/tmp/isolation/sysroot/usr/lib64/librnnoise.so.0.4.1

# --ro-bind /usr/lib64/libspeexdsp.so.1.5.2 /sysroot/usr/lib64/libspeexdsp.so.1.5.2 \
# --ro-bind /usr/lib64/librnnoise.so.0.4.1 /sysroot/usr/lib64/librnnoise.so.0.4.1

manual_links=(
    librnnoise.so.0.4.1
    libspeexdsp.so.1.5.2
)

for F in "${manual_links[@]}"; do
    DST_LINK="$SYSROOT/usr/lib64/$F"
    if [[ -e "$DST_LINK" ]]; then
        echo Link exists: "$DST_LINK"
        ls -alh --color=auto "$DST_LINK"
    else
        echo Linking "$F -> $DST_LINK"
        ln -s /usr/lib64/$F "$DST_LINK"
    fi
done

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /usr/lib/clang/23/include /sysroot/usr/lib/clang/23/include \
  --ro-bind "$LV2_WRAPPER_SOURCE" /origin \
  --bind "$LV2_OUTPUT" /lv2 \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/clang \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    -O2 -shared -fPIC -fvisibility=hidden \
    -Wall -Wextra \
    /origin/rnnoise_lv2.c \
    -L/sysroot/usr/lib64 -lrnnoise \
    -o /lv2/rnnoise_lv2.so

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /usr/lib/clang/23/include /sysroot/usr/lib/clang/23/include \
  --ro-bind "$LV2_WRAPPER_SOURCE" /origin \
  --bind "$LV2_OUTPUT" /lv2 \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/clang \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    -O2 -shared -fPIC -fvisibility=hidden \
    -Wall -Wextra \
    /origin/speex_lv2.c \
    -L/sysroot/usr/lib64 -lspeexdsp \
    -o /lv2/speex_lv2.so

ttl_files=(
    manifest.ttl
    rnnoise_lv2.ttl
    speex_lv2.ttl
)

mkdir -p "$LV2_OUTPUT"
for F in "${ttl_files[@]}"; do
    cp "$LV2_WRAPPER_SOURCE/${F}" "$LV2_OUTPUT"
done
ls -ah --color=auto "$LV2_OUTPUT"
