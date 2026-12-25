# File: invoke_android_studio.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

# Downloading gradle dependency example (manually)
# python3 urllib_inspector.py https://services.gradle.org/distributions/gradle-9.6.0-bin.zip > gradle-9.6.0-bin.zip
# ... follow redirection urls
# unzip -t gradle-9.6.0-bin.zip
# ...
# No errors detected in compressed data of gradle-9.6.0-bin.zip.
# Copy gradle-9.6.0-bin.zip to /var/tmp/isolation/sysroot_android_studio_cache/.gradle/wrapper/dists/gradle-9.6.0-bin/42k10rwplmzkhuboz9kdazi7s/

# For a bwrap terminal, use `alt-F12` in Android Studio

# Android SDK Platform: Android 17.0 ("CinnamonBun"), API 37.0
# Emulator system image: Intel x86_64 Atom System Image API 37.0 (rev 6)
# Installed via Android Studio SDK Manager (non-Play, no Google APIs)
# 864.3 MB

# Gradle offline mode toggle
# View -> Plugins -> Gradle , 'Cloud' icon

# New device
# Small phone, Additional Settings -> Graphical : Software , 2 GB RAM

# Working:
# Sample compile passed
# Install and run passed

# Debug session:
# ~/Android/Sdk/platform-tools/adb logcat -c
# ~/Android/Sdk/platform-tools/adb shell am start -W -n org.reeloc10.helloworld/.MainActivity
# ~/Android/Sdk/platform-tools/adb logcat -b crash -d

# Tips
# - Sync files (may rebuild) to avoid possible unclear diagnostics after file edits

SYSROOT="/var/tmp/isolation/sysroot"
ANDROID_STUDIO_DIR="/var/tmp/isolation/sysroot_android_studio/android-studio"
ANDROID_STUDIO_CACHE="/var/tmp/isolation/sysroot_android_studio_cache"
ANDROID_SDK_DIR="/var/tmp/isolation/sysroot_android_studio_sdk"
UPDATES_XML="$ANDROID_STUDIO_CACHE/.config/Google/AndroidStudio2026.2.3/options/updates.xml"
script_name=${0:t}
script_dir=${0:A:h}
CHECKER_PY="$script_dir/check_updates_xml.py"

mkdir -p "$ANDROID_STUDIO_CACHE"
mkdir -p "$ANDROID_STUDIO_DIR/jbr"
mkdir -p "$ANDROID_SDK_DIR"

# Fresh HelloWorldOffline sample
if [[ -z "${FRESH_SAMPLE:-}" ]]; then
  echo "Fresh sample skipped"
else
  rm -rf "$ANDROID_STUDIO_CACHE/projects/HelloWorldOffline"
  cp -r "$script_dir/android_sample" "$ANDROID_STUDIO_CACHE/projects/HelloWorldOffline"
  echo "Fresh sample installed"
fi


gate_android_studio_net() {
  local xml_path="$UPDATES_XML"
  local checker_py="$CHECKER_PY"

  NET_ARGS=()

  if [[ ! -r "$xml_path" || ! -r "$checker_py" ]]; then
    echo "WARNING: missing updates.xml or checker; blocking network" >&2
    SDK_SETUP=0
    return 1
  fi

  if python3 "$checker_py" "$xml_path" >/dev/null 2>&1; then
    if [[ "${SDK_SETUP:-0}" == "1" ]]; then
      NET_ARGS+=(--share-net)
      [[ -e /etc/resolv.conf ]] && NET_ARGS+=(--ro-bind /etc/resolv.conf /etc/resolv.conf)
    fi
    return 0
  fi

  echo "WARNING: updates.xml invalid or automatic checks not 'false'; blocking network" >&2
  SDK_SETUP=0
  return 1
}

NET_ARGS=()
# Offline by default (blocks --share-net unless updates.xml checks are false AND SDK_SETUP=1)
if gate_android_studio_net ; then
  echo "Updates disabled; SDK_SETUP=${SDK_SETUP:-0} controls network"
else
  echo "Updates not verified as disabled; forcing offline"
fi

if [[ "${SDK_SETUP:-}" == "1" ]]; then
  NET_ARGS+=(--ro-bind /etc/pki/ca-trust /etc/pki/ca-trust)
  NET_ARGS+=(--ro-bind /etc/ssl /etc/ssl)
  NET_ARGS+=(--ro-bind /etc/pki/java /etc/pki/java)
fi

if [[ ! -e "$SYSROOT/lib64/libgcc_s.so.1" ]]; then
  touch "$SYSROOT/lib64/libgcc_s.so.1"
fi

bwrap \
  --unshare-all \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /opt \
  --dev-bind /dev/kvm /dev/kvm \
  "${NET_ARGS[@]}" \
  --bind "$ANDROID_STUDIO_CACHE" "$HOME" \
  --bind "$ANDROID_SDK_DIR" /opt/android-sdk \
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
  --ro-bind /lib64/libgcc_s.so.1 /sysroot/lib64/libgcc_s.so.1 \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv DISPLAY "${DISPLAY:-:0}" \
  --setenv XAUTHORITY /tmp/.Xauthority \
  --setenv STUDIO_JDK /sysroot/usr/lib/jvm/java-25-openjdk \
  --setenv ANDROID_HOME /opt/android-sdk \
  --setenv ANDROID_SDK_ROOT /opt/android-sdk \
  --setenv JAVA_HOME /sysroot/usr/lib/jvm/java-25-openjdk \
  --setenv PATH /sysroot/usr/lib/jvm/java-25-openjdk/bin:/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64:/lib64 \
   --setenv SSL_CERT_FILE /etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem \
   --setenv SSL_CERT_DIR /etc/pki/ca-trust/extracted/pem \
   --setenv GRADLE_OPTS "-Djavax.net.ssl.trustStore=/etc/pki/ca-trust/extracted/java/cacerts -Djavax.net.ssl.trustStorePassword=changeit" \
  /opt/android-studio/bin/studio.sh

# Plausible log file:
# "$ANDROID_STUDIO_CACHE/.cache/Google/AndroidStudio2026.2.3/log/idea.log"

echo "$script_name completed"
