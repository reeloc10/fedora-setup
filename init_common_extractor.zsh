# File: init_common_extractor.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

# 1. Check SYSROOT and PACKAGES are not empty
if [[ -z "${SYSROOT:-}" || -z "${SYSROOT// }" ]]; then
  echo "Error: SYSROOT must be set and non-empty" >&2
  exit 1
fi

if [[ -z "${PACKAGES:-}" || -z "${PACKAGES// }" ]]; then
  echo "Error: PACKAGES must be set and non-empty" >&2
  exit 1
fi

echo "SYSROOT=$SYSROOT"
echo "PACKAGES=$PACKAGES"

# 2. Get reqs list from argv
if (( $# == 0 )); then
  echo "Error: pass at least one package name/NEVRA as an argument" >&2
  exit 1
fi

typeset -a reqs=("$@")

mkdir -p "$SYSROOT" "$PACKAGES"

echo "Current metalink urls:"
dnf --dump-repo-config="fedora updates" | grep metalink

typeset -a host_pkgs=()
typeset -a target_rpms=()
typeset -a failed_cpios=()

cd "$PACKAGES"
for pkg in "${reqs[@]}"; do
  echo "$pkg"
  if rpm -q "$pkg" >/dev/null 2>&1; then
    echo "$pkg already installed on main system"
    host_pkgs+=("$pkg")
  else
    echo "Downloading ${pkg}"
    dnf \
      --setopt="fedora.metalink=https://mirrors.fedoraproject.org/metalink?repo=fedora-\$releasever&arch=\$basearch&protocol=https" \
      --setopt="updates.metalink=https://mirrors.fedoraproject.org/metalink?repo=updates-released-f\$releasever&arch=\$basearch&protocol=https" \
      --setopt="install_weak_deps=0" \
      download "$pkg"
  fi
done

echo "Current RPM configuration"
dnf --dump-main-config | grep gpg

for F in "${reqs[@]}"; do
  if (( ${host_pkgs[(Ie)$F]} )); then
    echo "$F already on host, skipped"
    continue
  fi

  matches=(${PACKAGES}/${F}*.rpm(N))
  if (( ${#matches[@]} == 0 )); then
    echo "No matching RPM for $F" >&2
    exit 1
  fi
  if (( ${#matches[@]} > 1 )); then
    echo "Multiple RPMs matched ${PACKAGES}/${F}*.rpm: ${matches[*]}" >&2
    if [[ "${IGNORE_DUPS:-}" != "true" && "${IGNORE_DUPS:-}" != "True" ]]; then
      exit 1
    fi
  fi
  target_rpms+=("${matches[@]}")
done

# 3. Extract the RPMs into SYSROOT
if (( ${#target_rpms[@]} > 0 )); then
  rpm --checksig "${target_rpms[@]}"

  printf "Press Enter to confirm and continue extracting into ${SYSROOT}\n"
  read -r _

  for rpm_file in "${target_rpms[@]}"; do
    if ! rpm2cpio "$rpm_file" | cpio -idmuv -D "$SYSROOT"; then
      echo "Warning: failed to extract $rpm_file" >&2
      failed_cpios+=("$rpm_file")
    fi
  done

  if (( ${#failed_cpios[@]} > 0 )); then
    echo "Completed with ${#failed_cpios[@]} extraction failure(s):" >&2
    printf '%s\n' "${failed_cpios[@]}" >&2
    exit 1
  fi
fi

echo "Extraction passed"
