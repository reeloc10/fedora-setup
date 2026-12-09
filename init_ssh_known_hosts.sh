# File: init_ssh_known_hosts.sh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

set -euo pipefail
set -x

known_hosts_file="${HOME}/.ssh/known_hosts"
url="https://api.github.com/meta"

if [ -e "$known_hosts_file" ]; then
    echo "$known_hosts_file exists, current data:"
    cat "$known_hosts_file"
else
    echo "$known_hosts_file has not been created yet"
fi

python3 /dev/shm/clones/urllib-inspector/urllib_inspector.py -s --key ssh_keys "$url" --key-prefix="[ssh.github.com]:443 " >> "$known_hosts_file"

echo "Updated $known_hosts_file"
cat "$known_hosts_file"
