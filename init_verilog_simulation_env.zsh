# File: init_verilog_simulation_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
    iverilog-13.0-8.fc45.x86_64 \
    yosys-0.67-3.20260713git22c15a7.fc45.x86_64 \
    aalib-libs-1.4.0-0.59.rc5.fc45.x86_64 \
    adobe-mappings-cmap-20231115-6.fc45.noarch \
    adobe-mappings-cmap-deprecated-20231115-6.fc45.noarch \
    adobe-mappings-pdf-20190401-13.fc45.noarch \
    google-droid-sans-fonts-20200215-25.fc45.noarch \
    gpgmepp-2.0.0-2.fc45.x86_64 \
    graphviz-15.1.1-2.fc45.x86_64 \
    graphviz-libs-15.1.1-2.fc45.x86_64 \
    gts-0.7.6-53.20121130.fc45.x86_64 \
    jbig2dec-libs-0.20-9.fc45.x86_64 \
    lasi-1.1.3-19.fc45.x86_64 \
    libgs-10.07.1-5.fc45.x86_64 \
    libijs-0.35-27.fc45.x86_64 \
    libpaper-2.1.1-11.fc45.x86_64 \
    libtommath-1.3.1~rc1-8.fc45.x86_64 \
    netpbm-11.14-3.fc45.x86_64 \
    poppler-26.08.0-2.fc45.x86_64 \
    poppler-data-0.4.11-12.fc45.noarch \
    poppler-glib-26.08.0-2.fc45.x86_64 \
    python-xdot-1.1-26.fc45.noarch \
    python3-cairo-1.28.0-8.fc45.x86_64 \
    python3-gobject-3.58.1-6.fc45.x86_64 \
    tcl-9.0.4-1.fc45.x86_64 \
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
    urw-base35-z003-fonts-20200910-29.fc45.noarch \
    yosys-share-0.67-3.20260713git22c15a7.fc45.noarch \
    yosyshq-abc-0.67-2.20260709gite026ed5.fc45.x86_64 \
    yosyshq-abc-libs-0.67-2.20260709gite026ed5.fc45.x86_64
