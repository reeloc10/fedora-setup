# File: check_updates_xml.py
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

from __future__ import annotations

import sys
import xml.etree.ElementTree as ET


def updates_disabled(xml_path: str) -> bool:
    try:
        tree = ET.parse(xml_path)
    except (OSError, ET.ParseError):
        return False

    root = tree.getroot()
    options = {
        el.attrib.get("name"): el.attrib.get("value")
        for el in root.findall(".//component[@name='UpdatesConfigurable']/option")
    }

    return (
        options.get("CHECK_NEEDED") == "false"
        and options.get("PLUGINS_CHECK_NEEDED") == "false"
    )


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        return 1
    return 0 if updates_disabled(argv[1]) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
