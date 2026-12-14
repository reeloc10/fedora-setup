# File: repos_unions_sysroot.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

repo_union="/var/tmp/isolation/packages/union_repos"
mkdir -p "$repo_union"

for label in host sysroot; do
  case "$label" in
    host) dir="/usr/share/dnf5/repos.d" ;;
    sysroot) dir="/var/tmp/isolation/sysroot/usr/share/dnf5/repos.d" ;;
  esac
  for file in "$dir"/*.repo(N); do
    ln -s "$file" "$repo_union/${label}-$(basename "$file")"
  done
done

dnf --setopt=install_weak_deps=False \
  --installroot=/var/tmp/isolation/sysroot --releasever=45 \
  --setopt=reposdir="$repo_union" \
  install --downloadonly --assumeno steam
