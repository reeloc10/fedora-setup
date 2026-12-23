# File: init_stubbedev_shell_lsp_clones.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail

CLONES_ROOT="${1:-/var/tmp/isolation/clones/stubbedev}"

echo "Will clone repositories at $CLONES_ROOT"

mkdir -p "$CLONES_ROOT"
cd "$CLONES_ROOT"

if [[ ! -e "$CLONES_ROOT/shell-lsp" ]]; then
  git clone https://github.com/stubbedev/shell-lsp --revision v0.5.37
  cd "$CLONES_ROOT/shell-lsp"
  git apply /dev/shm/clones/fedora-setup/3rd_party/shell-lsp/0001-Local-fsd-golang.org-x-sys-mods.patch
else
  echo "Skipping existing $CLONES_ROOT/shell-lsp"
fi

cd "$CLONES_ROOT"
if [[ ! -e "$CLONES_ROOT/fsd" ]]; then
  git clone https://github.com/stubbedev/fsd --revision a43a5489fc90d18e5c3459a1a9d0d2c005f9fa07
else
  echo "Skipping existing $CLONES_ROOT/fsd"
fi


echo "Clones ready at $CLONES_ROOT"
