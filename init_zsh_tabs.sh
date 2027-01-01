# File: init_zsh_tabs.sh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bash "$SCRIPT_DIR/init_zsh_tabs_common.sh" \
    "System" "Fedora Setup" "Neovim IDE" "Urllib Inspector" "Package Queries" \
    "Ephemeral Sysroot" "Ardour" "Firefox Sandbox" "Pad" "OBS" \
    "External clones" "Testing"
