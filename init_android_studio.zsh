# File: init_android_studio.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

SYSROOT="/var/tmp/isolation/sysroot_android_studio"
PACKAGES="/var/tmp/isolation/packages"
ANDROID_STUDIO_LANDPAGE="https://developer.android.com/studio"
ANDROID_STUDIO_FILENAME="android-studio-rabbit3-patch1-linux.tar.gz"
ANDROID_STUDIO_CHECKSUM="f2f7667e61226e0550d41f3382cd3da68774464b99146d5daa2e744bfda9cad9"
ARCHIVE="${PACKAGES}/${ANDROID_STUDIO_FILENAME}"

# python3 /dev/shm/clones/urllib-inspector/urllib_inspector.py <download url> > android-studio-rabbit3-patch1-linux.tar.gz
# [↓] Downloading: 1502.85 MB / 1502.85 MB (100.0%)
echo "Press Enter to confirm that you have reviewed ${ANDROID_STUDIO_LANDPAGE}, Android Studio has been downloaded to $PACKAGES, you have approved the EULA, and wish to continue extracting into $SYSROOT"
read -r _

printf '%s  %s\n' "$ANDROID_STUDIO_CHECKSUM" "$ARCHIVE" | sha256sum -c --strict --status - || {
  print -u2 "SHA-256 mismatch for $ANDROID_STUDIO_FILENAME"
  exit 1
}

mkdir -p "$SYSROOT"
tar -xzf "$ARCHIVE" -C "$SYSROOT"

# Trimming bundled JDK for audit cleanup - using LTS openjdk 25 included in Fedora 45
target="$SYSROOT/android-studio/jbr"

case "$target" in
  ""|"/"|"/var"|"/var/tmp"|"/var/tmp/isolation"|"/var/tmp/isolation/sysroot_android_studio"|"/var/tmp/isolation/sysroot_android_studio/android-studio")
    print -u2 "refusing unsafe jbr path: '$target'"
    exit 1
    ;;
esac

if [[ -L "$target" ]]; then
  rm -f -- "$target"
elif [[ -d "$target" ]]; then
  rm -rf -- "$target"
fi

echo "Removed $SYSROOT/android-studio/jbr"

# Status: reviewing "$SYSROOT/android-studio/license"
#   "$SYSROOT/android-studio/jbr/legal" has been trimmed

echo "Completed successfully"
