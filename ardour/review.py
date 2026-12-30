# File: ardour/review.py
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 reeloc10

from pathlib import Path
import sys
import xml.etree.ElementTree as ET


def collect_session_sources(root: ET.Element) -> dict[str, tuple[str, str]]:
    """Map <Source id="..."> to (name, type)."""
    sources: dict[str, tuple[str, str]] = {}
    for src in root.iter("Source"):
        sid = src.attrib.get("id")
        if sid:
            sources[sid] = (
                src.attrib.get("name", ""),
                src.attrib.get("type", ""),
            )
    return sources


def collect_referenced_sources(
    root: ET.Element, sources: dict[str, tuple[str, str]] | None = None
) -> set[str]:
    """Return source IDs referenced by active <Playlist>/<Region> elements."""
    known = sources if sources is not None else collect_session_sources(root)
    referenced: set[str] = set()
    for playlist in root.iter("Playlist"):
        for region in playlist.iter("Region"):
            for key, value in region.attrib.items():
                if (key == "source" or key.startswith("source-")) and value in known:
                    referenced.add(value)
    return referenced


def referenced_midi_names_for_session(session_dir: Path) -> set[str]:
    """Return referenced MIDI source names across all .ardour files in session_dir."""
    used_names: set[str] = set()
    for path in sorted(session_dir.glob("*.ardour")):
        root = ET.parse(path).getroot()
        sources = collect_session_sources(root)
        referenced = collect_referenced_sources(root, sources)
        for sid in referenced:
            name, stype = sources[sid]
            if stype == "midi" and name:
                used_names.add(name)
    return used_names


def prune_session_xml_bytes(xml_bytes: bytes) -> tuple[bytes, int, int]:
    """Remove unreferenced <Source> and orphaned <Region> elements from XML."""
    root = ET.fromstring(xml_bytes)
    sources = collect_session_sources(root)
    referenced = collect_referenced_sources(root, sources)

    removed_sources = 0
    sources_el = root.find("Sources")
    if sources_el is not None:
        for src in list(sources_el.findall("Source")):
            if src.attrib.get("id") not in referenced:
                sources_el.remove(src)
                removed_sources += 1

    removed_regions = 0
    regions_el = root.find("Regions")
    if regions_el is not None:
        for reg in list(regions_el.findall("Region")):
            reg_sources = {
                value
                for key, value in reg.attrib.items()
                if key == "source" or key.startswith("source-")
            }
            if reg_sources and not (reg_sources & referenced):
                regions_el.remove(reg)
                removed_regions += 1

    cleaned = ET.tostring(root, encoding="utf-8", xml_declaration=True)
    return cleaned, removed_sources, removed_regions


def main(argv: list[str] | None = None) -> int:
    args = sys.argv[1:] if argv is None else argv
    if not args:
        print("usage: review.py <session_dir>", file=sys.stderr)
        return 2
    session_dir = Path(args[0])
    for path in sorted(session_dir.glob("*.ardour")):
        root = ET.parse(path).getroot()
        sources = collect_session_sources(root)
        referenced = collect_referenced_sources(root, sources)
        print(f"=== {path} ===")
        for sid in sorted(referenced):
            name, stype = sources[sid]
            print(f"  {sid}  type={stype}  name={name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
