# File: games/nonfree_steam.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

PACKAGES="/var/tmp/isolation/packages"
SYSROOT="/var/tmp/isolation/sysroot"

RPM_FILE="rpmfusion-nonfree-release-45.noarch.rpm"

mkdir -p "$PACKAGES" "$SYSROOT"
cd "$PACKAGES"
env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3 /dev/shm/clones/urllib-inspector/urllib_inspector.py \
    "https://download1.rpmfusion.org/nonfree/fedora/${RPM_FILE}" > "$RPM_FILE"

# Key originated from distribution-gpg-keys
rpm --root="$SYSROOT" --import "/usr/share/distribution-gpg-keys/rpmfusion/RPM-GPG-KEY-rpmfusion-nonfree-fedora-45"
rpm --root="$SYSROOT" --checksig "$PACKAGES/$RPM_FILE"

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --uid 0 --gid 0 \
  --cap-add CAP_SYS_CHROOT \
  --bind "${SYSROOT}" /sysroot \
  --ro-bind "${PACKAGES}" /packages \
  --proc /proc --dev /dev \
  --ro-bind /usr /usr \
  --symlink usr/lib64 /lib64 \
  --symlink usr/bin /bin \
  --clearenv \
  --setenv PATH /usr/bin:/bin \
  rpm --root="/sysroot" --nosysusers -Uvh --replacepkgs --nodeps --noscripts "/packages/rpmfusion-nonfree-release-45.noarch.rpm"

dnf --setopt gpgcheck=1 --setopt gpgcheck_policy=all --setopt localpkg_gpgcheck=1 --setopt pkg_gpgcheck=1 --setopt repo_gpgcheck=1 --installroot=/var/tmp/isolation/sysroot --releasever=45 --dump-repo-config="rpmfusion-nonfree rpmfusion-nonfree-updates" | grep metalink

dnf --setopt gpgcheck=1 --setopt gpgcheck_policy=all --setopt localpkg_gpgcheck=1 --setopt pkg_gpgcheck=1 --setopt repo_gpgcheck=1 --installroot=/var/tmp/isolation/sysroot --releasever=45 --setopt=install_weak_deps=False --setopt=rpmfusion-nonfree.metalink='https://mirrors.rpmfusion.org/metalink?repo=nonfree-fedora-45&arch=x86_64&protocol=https' --setopt=rpmfusion-nonfree-updates.metalink='https://mirrors.rpmfusion.org/metalink?repo=nonfree-fedora-updates-released-45&arch=x86_64&protocol=https' download steam

rpm --root="$SYSROOT" --checksig steam-1.0.0.87-4.fc45.x86_64.rpm

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --uid 0 --gid 0 \
  --cap-add CAP_SYS_CHROOT \
  --bind "${SYSROOT}" /sysroot \
  --ro-bind "${PACKAGES}" /packages \
  --proc /proc --dev /dev \
  --ro-bind /usr /usr \
  --symlink usr/lib64 /lib64 \
  --symlink usr/bin /bin \
  --clearenv \
  --setenv PATH /usr/bin:/bin \
  rpm --root="/sysroot" --nosysusers -Uvh --replacepkgs --nodeps --noscripts "/packages/steam-1.0.0.87-4.fc45.x86_64.rpm"
