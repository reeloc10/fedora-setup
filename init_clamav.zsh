# File: init_clamav.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

SYSROOT="/var/tmp/isolation/sysroot-clamav"

mkdir -p "$SYSROOT"
rpm --root="$SYSROOT" --import "/usr/share/distribution-gpg-keys/fedora/RPM-GPG-KEY-fedora-45-primary"

env \
  SYSROOT="$SYSROOT" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
    clamav-1.4.7-1.fc45.x86_64 \
    clamav-lib-1.4.7-1.fc45.x86_64 \
    clamav-filesystem-1.4.7-1.fc45.noarch \
    openssl3-libs-3.5.9-1.fc45.x86_64 \
    clamav-data-1.4.7-1.fc45.noarch
