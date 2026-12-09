# File: init_zsh_tabs.sh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


RC_SOURCE="/dev/shm/clones/nvim-tiny-ide/zshrc.example"

ZSH_UUID=$(dconf dump /org/gnome/Ptyxis/ | grep /usr/bin/zsh -B 1 | grep Profiles | cut -d "/" -f 2 | cut -d "]" -f 1)

if [[ -z "$ZSH_UUID" ]]; then
    echo "Have you configured zsh profile ?"
    exit 1
fi

echo "Extracted ZSH_UUID = $ZSH_UUID"
dconf dump /org/gnome/Ptyxis/
# Expected: custom-command='/usr/bin/zsh --no-rcs'

printf "Press Enter to confirm ZSH_UUID profile and continue"
read -r _
printf "\n"

echo -n "source $RC_SOURCE" | wl-copy
for F in "System" "Fedora Setup" "Neovim IDE" "Urllib Inspector" "Package Queries" "Ephemeral Sysroot" "Ardour" "Firefox Sandbox" "Pad" "OBS"; do
    echo "$F"
    ptyxis -d /dev/shm/ --tab-with-profile="$ZSH_UUID" --title "$F"
done
