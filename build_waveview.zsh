# File: build_waveview.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -e
set -x

SYSROOT="/var/tmp/isolation/sysroot"
PACKAGES="/var/tmp/isolation/packages"

OUTPUT="/var/tmp/isolation/output"
WAVEVIEW_BASE="$OUTPUT/waveview/"
WAVEVIEW_OUTPUT="$WAVEVIEW_BASE/build"
WAVEVIEW_HOME="$WAVEVIEW_BASE/home"
WAVEVIEW_SOURCE="/var/tmp/isolation/clones/WaveView"
SV_OUTPUT="$OUTPUT/sv"

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$WAVEVIEW_SOURCE" /src \
  --bind "$WAVEVIEW_OUTPUT" /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --clearenv \
  --setenv JAVA_HOME /sysroot/usr/lib/jvm/java-25-openjdk \
  --setenv PATH /sysroot/usr/lib/jvm/java-25-openjdk/bin:/sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /sysroot/usr/bin/cmake -G Ninja \
  -B /build -S /src \
  -DCMAKE_SYSROOT=/sysroot \
  -DCMAKE_BUILD_TYPE=Release

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$WAVEVIEW_SOURCE" /src \
  --bind "$WAVEVIEW_OUTPUT" /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --clearenv \
  --setenv JAVA_HOME /sysroot/usr/lib/jvm/java-25-openjdk \
  --setenv PATH /sysroot/usr/lib/jvm/java-25-openjdk/bin:/sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /sysroot/usr/bin/ninja-build -C /build -j2

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --ro-bind "$XAUTHORITY" /tmp/.Xauthority \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$WAVEVIEW_OUTPUT" /build \
  --ro-bind "$SV_OUTPUT" /sv_build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind "$SYSROOT/etc/java" /etc/java \
  --ro-bind "$SYSROOT/usr/share/javazi-1.8" /usr/share/javazi-1.8 \
  --ro-bind /etc/crypto-policies /etc/crypto-policies \
  --ro-bind /usr/share/crypto-policies /usr/share/crypto-policies \
  --ro-bind /etc/fonts /etc/fonts \
  --ro-bind /usr/share/fonts /usr/share/fonts \
  --bind "$WAVEVIEW_HOME" /home/waveview \
  --clearenv \
  --setenv XAUTHORITY /tmp/.Xauthority \
  --setenv HOME /home/waveview \
  --setenv DISPLAY "${DISPLAY:-:0}" \
  --setenv JAVA_HOME /sysroot/usr/lib/jvm/java-25-openjdk \
  --setenv PATH /sysroot/usr/lib/jvm/java-25-openjdk/bin:/sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  --chdir /build/classes \
  java -Djava.util.prefs.userRoot=/home/waveview/.java/.userPrefs waveview.MainWindow
