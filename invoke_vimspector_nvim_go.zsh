# File: invoke_vimspector_nvim_go.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
OUTPUT="/var/tmp/isolation/output"
WORKSPACE="/var/tmp/isolation/playgrounds/Go/workspace"
DELVE_OUTPUT="$OUTPUT/delve_output"

CLONED_FOLDER="/var/tmp/clones/vimspector"
CLONES_FOLDER="${CLONED_FOLDER:A:h}"
OUTPUT_HOME="/var/tmp/isolation/output/vimspector/home"
OUTPUT_DOCS="/var/tmp/isolation/output/vimspector/docs"

SYSROOT_PYTHONPATH="/sysroot/usr/lib/python3.15/site-packages:/sysroot/usr/lib64/python3.15/site-packages"
HOST_PYTHONPATH="/usr/lib/python3.15/site-packages:/usr/lib64/python3.15/site-packages"
NVIM_PYTHONPATH="${SYSROOT_PYTHONPATH}:${HOST_PYTHONPATH}"

mkdir -p "$OUTPUT_HOME"
mkdir -p "$OUTPUT_DOCS"

VIMSPECTOR_REV="66bb71d563256949fa2f758b53d2da440bf60156"
development_mode="${VIMSPECTOR_DEVELOPMENT:-0}"

if [[ ! -d "$CLONED_FOLDER/.git" ]]; then
  [[ -e "$CLONED_FOLDER" ]] && {
    print -u2 "Error: $CLONED_FOLDER exists but is not a Git checkout"
    exit 1
  }
  mkdir -p "$CLONES_FOLDER"
  git clone --revision "$VIMSPECTOR_REV" \
    https://github.com/puremourning/vimspector \
    "$CLONED_FOLDER"
fi
# git fetch origin +refs/heads/master:refs/remotes/origin/master
# to download origin/master and other tags

actual_rev=$(git -C "$CLONED_FOLDER" rev-parse HEAD) || {
  print -u2 "Error: cannot read Vimspector checkout at $CLONED_FOLDER"
  exit 1
}

print "Vimspector HEAD: $actual_rev"
worktree_status=$(git -C "$CLONED_FOLDER" status --porcelain --untracked-files=all) || {
  print -u2 "Error: cannot check Vimspector worktree at $CLONED_FOLDER"
  exit 1
}

if [[ "$development_mode" == "1" ]]; then
  print "Vimspector development override enabled"
  print "Vimspector HEAD: $actual_rev"
  if [[ -n "$worktree_status" ]]; then
    print "Vimspector worktree changes:"
    print -r -- "$worktree_status"
  fi
else
  if [[ "$actual_rev" != "$VIMSPECTOR_REV" ]]; then
    print -u2 "Error: expected Vimspector $VIMSPECTOR_REV, found $actual_rev"
    print -u2 "Set VIMSPECTOR_DEVELOPMENT=1 to review another revision"
    exit 1
  fi

  if [[ -n "$worktree_status" ]]; then
    print -u2 "Error: Vimspector worktree has local modifications or untracked files:"
    print -u2 -r -- "$worktree_status"
    print -u2 "Set VIMSPECTOR_DEVELOPMENT=1 to review a modified checkout"
    exit 1
  fi

  print "Vimspector pinned checkout is clean: $actual_rev"
fi

if [[ -e "$OUTPUT_DOCS/doc" ]] ; then
  echo "Skipping doc copy"
else
  cp -a "$CLONED_FOLDER/doc" "$OUTPUT_DOCS"
fi

# python3-neovim.noarch
if ! rpm --root="$SYSROOT" -q python3-neovim ; then
  env \
    SYSROOT="/var/tmp/isolation/sysroot" \
    PACKAGES="/var/tmp/isolation/packages" \
    zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \
      python3-neovim-0.6.0-6.fc45.noarch \
      python3-greenlet-3.5.6-1.fc45.x86_64 \
      python3-msgpack-1.1.2-5.fc45.x86_64
fi

if [[ ! -e "$SYSROOT/lib64" ]]; then
  ln -s usr/lib64 "$SYSROOT/lib64"
fi

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  ln -s /lib64/libgcc_s.so.1 "$SYSROOT/lib64/libgcc_s.so.1"
fi

if [[ ! -e "$SYSROOT/usr/lib64/libstdc++.so" ]]; then
  ln -s /usr/lib64/libstdc++.so.6 "$SYSROOT/usr/lib64/libstdc++.so"
fi

mkdir -p "$WORKSPACE"
cp -av /dev/shm/clones/fedora-setup/hello_world_demo.go "$WORKSPACE"
cp -av /dev/shm/clones/fedora-setup/.vimspector.go.json "$WORKSPACE/.vimspector.json"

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

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs "$HOME" \
  --ro-bind "$SYSROOT" /sysroot \
  --bind "$WORKSPACE" /workspace \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv GOPATH /go \
  --setenv GOCACHE /gocache \
  --setenv CGO_ENABLED 0 \
  --setenv GOOS linux \
  --setenv GOARCH amd64 \
  --setenv GOROOT /sysroot/usr/lib/golang \
  --setenv GOMAXPROCS 2 \
  --setenv GOFLAGS "-p=2" \
  --setenv GOTELEMETRY off \
  --setenv GOPROXY off \
  --setenv GOSUMDB off \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  --setenv GODEBUG gocachetest=1 \
  /sysroot/usr/lib/golang/bin/go build -gcflags="all=-N -l" -o /workspace/hello_world_demo /workspace/hello_world_demo.go

repeat 20 print

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /gocache \
  --tmpfs "$HOME" \
  --ro-bind /dev/shm/clones /origin \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --bind "$OUTPUT_HOME" "$HOME" \
  --ro-bind "$OUTPUT_DOCS" /vimspector_docs \
  --ro-bind "$WORKSPACE" /workspace \
  --ro-bind "$CLONED_FOLDER" /vimspector \
  --ro-bind "$DELVE_OUTPUT" /build \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /usr/share /usr/share \
  --ro-bind /usr/lib/clang/23/include /usr/lib/clang/23/include \
  --ro-bind /usr/lib/python3.15 /usr/lib/python3.15 \
  --clearenv \
  --setenv PATH /sysroot/usr/lib/golang/bin:/sysroot/usr/bin:/bin:/workspace:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  --setenv PYTHONPATH "$NVIM_PYTHONPATH" \
  --setenv NVIM_PYTHON_LOG_FILE "$HOME/nvim-python.log" \
  --setenv GOCACHE /gocache \
  --setenv CGO_ENABLED 0 \
  --setenv GOOS linux \
  --setenv GOARCH amd64 \
  --setenv GOROOT /sysroot/usr/lib/golang \
  --setenv GOMAXPROCS 2 \
  --setenv GOFLAGS "-p=2" \
  --setenv GOTELEMETRY off \
  --setenv GOPROXY off \
  --setenv GOSUMDB off \
  --setenv GO111MODULE off \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv GODEBUG gocachetest=1 \
  --chdir "$HOME" \
  nvim -u /origin/nvim-tiny-ide/init.lua /workspace/hello_world_demo.go

# unittests:
# /sysroot/usr/bin/python3 -c 'import sys, pynvim; print(sys.executable); print(sys.version); print(pynvim.__file__)'
# python3 -c 'import neovim; print(neovim.__file__)'

# :call vimspector#Continue()
# :call vimspector#ToggleBreakpoint()
# :help vimspector-human-mode

echo "Completed"
