# File: init_clones.sh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

mkdir -p /dev/shm/clones
cd /dev/shm/clones

for F in nvim-tiny-ide urllib-inspector fedora-setup reeloc10bot WaveView
do
    if [ -d "$F" ]; then
        echo "$F exists, skipping"
    else
        echo "$F does not exist, cloning"
        git clone "https://github.com/reeloc10/$F"
    fi
done
