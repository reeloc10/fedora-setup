# File: invoke_vimspector_nvim_python.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
OUTPUT="/var/tmp/isolation/output"
ORIGIN="/dev/shm/clones"

CLONED_FOLDER="/var/tmp/clones/vimspector"
CLONES_FOLDER="${CLONED_FOLDER:A:h}"
OUTPUT_HOME="/var/tmp/isolation/output/vimspector/home"
OUTPUT_DOCS="/var/tmp/isolation/output/vimspector/docs"

SYSROOT_PYTHONPATH="/sysroot/usr/lib/python3.15/site-packages:/sysroot/usr/lib64/python3.15/site-packages"
HOST_PYTHONPATH="/usr/lib/python3.15/site-packages:/usr/lib64/python3.15/site-packages"
NVIM_PYTHONPATH="${SYSROOT_PYTHONPATH}:${HOST_PYTHONPATH}"

mkdir -p "$OUTPUT_HOME"
mkdir -p "$OUTPUT_DOCS"

zsh "${0:A:h}/init_vimspector_env.zsh"

if [[ -e "$OUTPUT_DOCS/doc/tags" ]] ; then
  echo "$OUTPUT_DOCS/doc/tags exists, skipping tags stage"
else
  bwrap \
    --unshare-all \
    --new-session \
    --die-with-parent \
    --dev /dev \
    --proc /proc \
    --tmpfs /tmp \
    --ro-bind /var/tmp/isolation/sysroot /sysroot \
    --bind "$OUTPUT_HOME" "$HOME" \
    --bind "$OUTPUT_DOCS" /vimspector_docs \
    --ro-bind /usr/lib64 /usr/lib64 \
    --ro-bind /lib64 /lib64 \
    --ro-bind /usr/bin /usr/bin \
    --ro-bind /usr/share /usr/share \
    --ro-bind /usr/lib/python3.15 /usr/lib/python3.15 \
    --clearenv \
    --setenv PATH /sysroot/usr/bin:/bin:/workspace:/usr/bin \
    --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
    --setenv PYTHONPATH "$NVIM_PYTHONPATH" \
    --setenv HOME "$HOME" \
    --chdir "$HOME" \
    nvim --headless -u NONE -c 'helptags /vimspector_docs/doc' -c 'qa'
fi

repeat 20 print

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /gocache \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$ORIGIN" /origin \
  --ro-bind "$ORIGIN/fedora-setup/.vimspector.python.json" /origin/nvim-tiny-ide/.vimspector.json \
  --bind "$OUTPUT_HOME" "$HOME" \
  --ro-bind "$OUTPUT_DOCS" /vimspector_docs \
  --ro-bind "$CLONED_FOLDER" /vimspector \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /usr/share /usr/share \
  --ro-bind /usr/lib/clang/23/include /usr/lib/clang/23/include \
  --ro-bind /usr/lib/python3.15 /usr/lib/python3.15 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  --setenv PYTHONPATH "$NVIM_PYTHONPATH" \
  --setenv NVIM_PYTHON_LOG_FILE "$HOME/nvim-python.log" \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv GODEBUG gocachetest=1 \
  --chdir /origin/nvim-tiny-ide \
  nvim -u /origin/nvim-tiny-ide/init.lua /origin/nvim-tiny-ide/tests/stream_oop_demo.py

# unittests:
# /sysroot/usr/bin/python3 -c 'import sys, pynvim; print(sys.executable); print(sys.version); print(pynvim.__file__)'
# python3 -c 'import neovim; print(neovim.__file__)'

# :call vimspector#Continue()
# :call vimspector#ToggleBreakpoint()
# :help vimspector-human-mode

echo "Completed"
