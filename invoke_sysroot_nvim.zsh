# File: invoke_sysroot_nvim.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail

SYSROOT="/var/tmp/isolation/sysroot"
SHELL_LSP_OUTPUT="/var/tmp/isolation/output/shell-lsp"
SOURCE_CODE="/var/tmp/isolation/clones/stubbedev/shell-lsp"

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /cache \
  --tmpfs /gocache \
  --tmpfs /gopath \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$SHELL_LSP_OUTPUT" /build_shell_lsp \
  --ro-bind "$SOURCE_CODE" /origin \
  --ro-bind /dev/shm/clones/nvim-tiny-ide /nvim-tiny-ide \
  --ro-bind /dev/shm/clones/fedora-setup /fedora-setup \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /usr/share /usr/share \
  --clearenv \
  --setenv PATH /sysroot/usr/lib/golang/bin:/usr/bin \
  --setenv HOME /cache \
  --setenv GOCACHE /gocache \
  --setenv GOPATH /gopath \
  --chdir /fedora-setup \
  nvim -i /tmp/nvim.shada -u /nvim-tiny-ide/init.lua
