# File: invoke_android_studio.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot"
ANDROID_STUDIO_DIR="/var/tmp/isolation/sysroot_android_studio/android-studio"
ANDROID_STUDIO_CACHE="/var/tmp/isolation/sysroot_android_studio_cache"
script_name=${0:t}
script_dir=${0:A:h}

mkdir -p "$ANDROID_STUDIO_CACHE"
mkdir -p "$ANDROID_STUDIO_DIR/jbr"

# Fresh HelloWorldOffline sample
if [[ -z "${FRESH_SAMPLE:-}" ]]; then
  echo "Fresh sample skipped"
else
  rm -rf "$ANDROID_STUDIO_CACHE/projects/HelloWorldOffline"
  cp -r "$script_dir/android_sample" "$ANDROID_STUDIO_CACHE/projects/HelloWorldOffline"
  echo "Fresh sample installed"
fi

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /opt \
  --bind "$ANDROID_STUDIO_CACHE" "$HOME" \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --ro-bind "$XAUTHORITY" /tmp/.Xauthority \
  --ro-bind "$ANDROID_STUDIO_DIR" /opt/android-studio \
  --ro-bind "$SYSROOT" /sysroot \
  --ro-bind "$SYSROOT/usr/lib/jvm/java-25-openjdk" /opt/android-studio/jbr \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind "$SYSROOT/etc/java" /etc/java \
  --ro-bind "$SYSROOT/usr/share/javazi-1.8" /usr/share/javazi-1.8 \
  --ro-bind /etc/crypto-policies /etc/crypto-policies \
  --ro-bind /usr/share/crypto-policies /usr/share/crypto-policies \
  --ro-bind /etc/fonts /etc/fonts \
  --ro-bind /usr/share/fonts /usr/share/fonts \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv DISPLAY "${DISPLAY:-:0}" \
  --setenv XAUTHORITY /tmp/.Xauthority \
  --setenv STUDIO_JDK /sysroot/usr/lib/jvm/java-25-openjdk \
  --setenv JAVA_HOME /sysroot/usr/lib/jvm/java-25-openjdk \
  --setenv PATH /sysroot/usr/lib/jvm/java-25-openjdk/bin:/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
  /opt/android-studio/bin/studio.sh

# Plausible log file:
# "$ANDROID_STUDIO_CACHE/.cache/Google/AndroidStudio2026.2.3/log/idea.log"

echo "$script_name completed"
