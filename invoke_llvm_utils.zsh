# File: invoke_llvm_utils.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail

SYSROOT="/var/tmp/isolation/sysroot"
SHELL_LSP_OUTPUT="/var/tmp/isolation/output/shell-lsp"
SOURCE_CODE="/var/tmp/isolation/clones/stubbedev/shell-lsp"


jar_path="/var/tmp/isolation/sysroot_android_studio/android-studio/plugins/android/lib/ffmpeg-7.1.1-1.5.12-linux-x86_64.jar"
tmp_so="/dev/shm/audit.so"
unzip -p "$jar_path" "org/bytedeco/ffmpeg/linux-x86_64/libavcodec.so.61" > "$tmp_so"
trap 'rm -f "$tmp_so"' EXIT

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /cache \
  --ro-bind "$tmp_so" /tmp/avc.so \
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
  --chdir /fedora-setup \
  /usr/bin/bash -c "/sysroot/usr/bin/llvm-readelf --dyn-syms /tmp/avc.so | grep -i openh264 ; \
  /sysroot/usr/bin/llvm-strings -n 8 /tmp/avc.so \
  | grep -iE 'openh264|libopenh264|--enable-(gpl|version3|nonfree)|lgpl' \
  | sort -u || true"

rm -f "$tmp_so"

jar_path="/var/tmp/isolation/sysroot_android_studio/android-studio/plugins/android/lib/ffmpeg-7.1.1-1.5.12-linux-x86_64.jar"

for so in libavformat.so.61 libavfilter.so.10 libavdevice.so.61; do
  unzip -p "$jar_path" "org/bytedeco/ffmpeg/linux-x86_64/${so}" > "$tmp_so"
  printf '=== %s ===\n' "$so"
  bwrap \
    --unshare-all \
    --new-session \
    --die-with-parent \
    --dev /dev \
    --proc /proc \
    --tmpfs /tmp \
    --ro-bind "$tmp_so" /tmp/target.so \
    --ro-bind "$SYSROOT" /sysroot \
    --ro-bind /usr/lib64 /usr/lib64 \
    --ro-bind /lib64 /lib64 \
    --ro-bind /usr/bin /usr/bin \
    --clearenv \
    --setenv PATH /sysroot/usr/bin:/usr/bin \
    --chdir /tmp \
    /sysroot/usr/bin/llvm-strings -n 8 /tmp/target.so \
    | grep -iE '(libavformat|libavfilter|libavdevice|libavcodec) license:|--enable-(gpl|version3|nonfree|libopenh264)|LGPL|GPL' \
    | sort -u || true
done

echo "invoke_llvm_utils.zsh completed"
