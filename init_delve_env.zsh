# File: init_delve_env.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x


SYSROOT="/var/tmp/isolation/sysroot"
OUTPUT="/var/tmp/isolation/output"

DELVE_PATCHES_SOURCE="/dev/shm/clones/fedora-setup/3rd_party/delve"
DELVE_OUTPUT="$OUTPUT/delve_output"
DELVE_CACHE_OUTPUT="$OUTPUT/delve_cache"

DELVE_CLONE="/var/tmp/clones/delve"

CLONES=${DELVE_CLONE:A:h}

if [[ "${DELVE_CLONE_SKIP:-0}" == "1" ]]; then
  echo "Skiping delve clone"
else
  if [[ -e "$DELVE_CLONE" ]] ; then
    echo "$DELVE_CLONE exist, exiting"
    exit 1
  fi
  patches=( "$DELVE_PATCHES_SOURCE"/*.patch(N:t) )
  echo "Cloning at $CLONES"

  mkdir -p "$CLONES"
  git clone --revision v1.28.0 --depth 20 "https://github.com/go-delve/delve.git"

  cd $DELVE_PATCHES_SOURCE
  cp "${patches[@]}" "$DELVE_CLONE"

  cd "$CLONES"

  bwrap \
    --unshare-all \
    --new-session \
    --die-with-parent \
    --dev /dev \
    --proc /proc \
    --tmpfs /tmp \
    --bind "$DELVE_CLONE" /src \
    --ro-bind /usr/lib64 /usr/lib64 \
    --ro-bind /lib64 /lib64 \
    --ro-bind /usr/bin /usr/bin \
    --ro-bind /usr/share /usr/share \
    --clearenv \
    --setenv PATH /usr/bin \
    --chdir /src \
    git -c user.name="reeloc10" -c user.email="reeloc10@users.noreply.github.com" am "${patches[@]}"
fi

mkdir -p "$DELVE_OUTPUT"
mkdir -p "$DELVE_CACHE_OUTPUT/gocache"


bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs "$HOME" \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$DELVE_CLONE" /src \
  --bind "$DELVE_CACHE_OUTPUT/gocache" /gocache \
  --bind "$DELVE_OUTPUT" /build \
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
  --setenv GOTELEMETRY off \
  --setenv GOPROXY off \
  --setenv GOSUMDB off \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  /sysroot/usr/bin/cmake -G Ninja \
  -B /build -S /src \
  -DCMAKE_SYSROOT=/sysroot \
  -DCMAKE_BUILD_TYPE=Release \
  -DGO_EXECUTABLE=/sysroot/usr/lib/golang/bin/go

taskset -c 0-1 bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs "$HOME" \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$DELVE_CLONE" /src \
  --bind "$DELVE_OUTPUT" /build \
  --bind "$DELVE_CACHE_OUTPUT/gocache" /gocache \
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
  /sysroot/usr/bin/ninja-build -C /build -j2

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs "$HOME" \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$DELVE_CLONE" /src \
  --ro-bind "$DELVE_OUTPUT" /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  /build/dlv version

if [[ "${DELVE_TESTS:-0}" == "1" ]]; then
  taskset -c 0-1 bwrap \
    --unshare-all \
    --new-session \
    --die-with-parent \
    --dev /dev \
    --proc /proc \
    --tmpfs /tmp \
    --tmpfs "$HOME" \
    --ro-bind "$SYSROOT" /sysroot \
    --ro-bind "$DELVE_CLONE" /src \
    --bind "$DELVE_OUTPUT" /build \
    --bind "$DELVE_CACHE_OUTPUT/gocache" /gocache \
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
    --setenv DLV_TEST_CACHE 1 \
    /sysroot/usr/bin/ninja-build -C /build -j2 delve_test
fi

echo "Completed"
