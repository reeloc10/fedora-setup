# File: init_xournalpp.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail

env \
  SYSROOT="/var/tmp/isolation/sysroot" \
  PACKAGES="/var/tmp/isolation/packages" \
  zsh "${0:A:h}/init_common_extractor.zsh" \
    xournalpp-1.3.8-1.fc45.x86_64 \
    gperftools-libs-2.18.1-2.fc45.x86_64 \
    gpgmepp-2.0.0-2.fc45.x86_64 \
    gtksourceview4-4.8.4-13.fc45.x86_64 \
    libzip-1.12.1-1.fc45.x86_64 \
    poppler-26.08.0-2.fc45.x86_64 \
    poppler-data-0.4.11-12.fc45.noarch \
    poppler-glib-26.08.0-2.fc45.x86_64 \
    portaudio-19.7.0-4.fc45.x86_64 \
    qpdf-libs-12.4.2-1.fc45.x86_64 \
    xournalpp-plugins-1.3.8-1.fc45.noarch \
    xournalpp-ui-1.3.8-1.fc45.noarch
