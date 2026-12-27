# File: parse_dnf_install_reqs.py
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

import re
import sys


def parse_dnf_packages(text: str) -> list[str]:
    packages: list[str] = []
    in_section = False
    section_re = re.compile(r"^(Installing|Installing dependencies|Upgrading):\s*$")
    stop_re = re.compile(
        r"^(Transaction Summary|Replacing|Reinstalling|Downgrading|Removing|Skipping|Nothing to do):"
    )
    pkg_re = re.compile(r"^(\S+)\s+(\S+)\s+(\S+)\s+\S+\s+\S+")
    epoch_re = re.compile(r"^[^:]+:")

    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line:
            continue
        if line.startswith("replacing "):
            continue
        if section_re.match(line):
            in_section = True
            continue
        if stop_re.match(line):
            in_section = False
            continue
        if in_section:
            match = pkg_re.match(line)
            if match:
                name, arch, ver = match.groups()
                # Strip any leading epoch prefix (e.g. "0:", "1:")
                ver = epoch_re.sub("", ver)
                packages.append(f"{name}-{ver}.{arch}")

    return packages


def main() -> int:
    data = sys.stdin.read()
    packages = parse_dnf_packages(data)
    if not packages:
        sys.stderr.write("No packages found in DNF output.\n")
        return 1

    # Derive script name from the first package (e.g. alex4-1.0-49.fc45.x86_64 -> alex4)
    first_name = sys.argv[1] if len(sys.argv) > 1 else packages[0].rsplit("-", 2)[0]
    pkg_lines = ["    " + p for p in packages]
    pkg_block = " \\\n".join(pkg_lines)

    output = (
        f"# File: init_{first_name}.zsh\n"
        f"# SPDX-License-Identifier: Apache-2.0\n"
        f"# Copyright 2026 reeloc10\n"
        f"\n"
        f"env \\\n"
        f'  SYSROOT="/var/tmp/isolation/sysroot" \\\n'
        f'  PACKAGES="/var/tmp/isolation/packages" \\\n'
        f"  zsh /dev/shm/clones/fedora-setup/init_common_extractor.zsh \\\n"
        f"{pkg_block}\n"
    )

    sys.stdout.write(output)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
