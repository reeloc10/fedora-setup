# File: Gemini/extract.py
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

import json
import sys

if (len(sys.argv)) < 2:
    sys.stderr.write(f"Usage: {sys.argv[0]} <filename>\n")
    sys.exit(1)

with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
    for item in data:
        if item.get("header") == "Gemini Apps":
            print(item.get("time"), "|", item.get("title"))
