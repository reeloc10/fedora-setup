# File: ardour/review.py
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 reeloc10

import glob
import sys
import xml.etree.ElementTree as ET

session_dir = sys.argv[1]
for path in sorted(glob.glob(f"{session_dir}/*.ardour")):
    root = ET.parse(path).getroot()
    sources = {}
    for src in root.iter("Source"):
        sid = src.attrib.get("id")
        if sid:
            sources[sid] = (
                src.attrib.get("name", ""),
                src.attrib.get("type", ""),
            )
    referenced = set()
    for playlist in root.iter("Playlist"):
        for region in playlist.iter("Region"):
            for k, v in region.attrib.items():
                if (k == "source" or k.startswith("source-")) and (v in sources):
                    referenced.add(v)
    print(f"=== {path} ===")
    for sid in sorted(referenced):
        name, stype = sources[sid]
        print(f"  {sid}  type={stype}  name={name}")
