# File: init_openbox.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
    openbox-3.6.1-32.fc45.x86_64 \
    adobe-mappings-cmap-20231115-6.fc45.noarch \
    adobe-mappings-cmap-deprecated-20231115-6.fc45.noarch \
    adobe-mappings-pdf-20190401-13.fc45.noarch \
    google-droid-sans-fonts-20200215-25.fc45.noarch \
    imlib2-1.12.5-4.fc45.x86_64 \
    jbig2dec-libs-0.20-9.fc45.x86_64 \
    libgs-10.07.1-5.fc45.x86_64 \
    libijs-0.35-27.fc45.x86_64 \
    libpaper-2.1.1-11.fc45.x86_64 \
    libspectre-0.2.12-12.fc45.x86_64 \
    openbox-libs-3.6.1-32.fc45.x86_64 \
    python3-pyxdg-0.28-4.fc45.noarch \
    redhat-menus-12.0.2-42.fc45.noarch \
    urw-base35-bookman-fonts-20200910-29.fc45.noarch \
    urw-base35-c059-fonts-20200910-29.fc45.noarch \
    urw-base35-d050000l-fonts-20200910-29.fc45.noarch \
    urw-base35-fonts-20200910-29.fc45.noarch \
    urw-base35-fonts-common-20200910-29.fc45.noarch \
    urw-base35-gothic-fonts-20200910-29.fc45.noarch \
    urw-base35-nimbus-mono-ps-fonts-20200910-29.fc45.noarch \
    urw-base35-nimbus-roman-fonts-20200910-29.fc45.noarch \
    urw-base35-nimbus-sans-fonts-20200910-29.fc45.noarch \
    urw-base35-p052-fonts-20200910-29.fc45.noarch \
    urw-base35-standard-symbols-ps-fonts-20200910-29.fc45.noarch \
    urw-base35-z003-fonts-20200910-29.fc45.noarch
