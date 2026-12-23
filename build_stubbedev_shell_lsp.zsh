# File: build_stubbedev_shell_lsp.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail

SYSROOT="/var/tmp/isolation/sysroot"
OUTPUT="/var/tmp/isolation/output/shell-lsp"

mkdir -p "$OUTPUT"

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --proc /proc \
  --dev /dev \
  --ro-bind "$SYSROOT" /sysroot \
  --symlink usr/bin /bin \
  --symlink usr/lib64 /lib64 \
  --ro-bind /var/tmp/isolation/clones/stubbedev /src \
  --tmpfs /go/pkg/sumdb \
  --tmpfs /tmp \
  --bind "$OUTPUT" /out \
  --chdir /src/shell-lsp \
  --setenv GOPATH /go \
  --setenv GOCACHE /tmp/gocache \
  --setenv CGO_ENABLED 0 \
  --setenv GOOS linux \
  --setenv GOARCH amd64 \
  --setenv GOROOT /sysroot/usr/lib/golang \
  /sysroot/usr/lib/golang/bin/go build -trimpath -mod=readonly -ldflags="-s -w" -o /out/shell-lsp .

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$OUTPUT" /output \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/readelf -dlW /output/shell-lsp

BIN="/var/tmp/isolation/output/shell-lsp/shell-lsp"
DOC='{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":"file:///tmp/test.sh","languageId":"sh","version":1,"text":"#!/bin/sh\nif [ \"$x\" = 1 ]; then\n  echo ok\n"}}}'
INIT='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp","capabilities":{}}}'
SHUTDOWN='{"jsonrpc":"2.0","id":2,"method":"shutdown","params":null}'
EXIT='{"jsonrpc":"2.0","method":"exit","params":null}'

{
  printf 'Content-Length: %d\r\n\r\n%s' "${#INIT}" "$INIT"
  printf 'Content-Length: %d\r\n\r\n%s' "${#DOC}" "$DOC"
  printf 'Content-Length: %d\r\n\r\n%s' "${#SHUTDOWN}" "$SHUTDOWN"
  printf 'Content-Length: %d\r\n\r\n%s' "${#EXIT}" "$EXIT"
} | bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$OUTPUT" /output \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /output/shell-lsp
