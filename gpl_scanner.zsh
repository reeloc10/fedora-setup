# File: gpl_scanner.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
# set -x

android_dir="/var/tmp/isolation/sysroot_android_studio/android-studio"

for dir in "$android_dir/jbr/legal" "$android_dir/license"; do
  [[ -d "$dir" ]] || continue
  grep -rniE --files-with-matches '\b(a?gpl|gnu general public license)\b' "$dir" | while IFS= read -r file; do
    [[ "${file:t}" == "ASSEMBLY_EXCEPTION" ]] && continue
    # Match "Classpath ... exception" across a newline or quote boundary
    if grep -zqiE 'classpath[^[:alnum:]]+exception' "$file"; then
      continue
    fi
    printf '%s\n' "$file"
  done
done | sort -u

for f in \
  "$android_dir/license/ffmpeg-LICENSE.md" \
  "$android_dir/license/libandroid_runtime.so.txt" \
  "$android_dir/license/r8_license.txt"
do
  [[ -f "$f" ]] || continue
  printf '=== %s ===\n' "$f"
  grep -niE -C 2 '\b(a?gpl|gnu general public license)\b' "$f" | head -n 25
done
