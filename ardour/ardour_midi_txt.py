# File: ardour/ardour_midi_txt.py
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 reeloc10

"""Store an Ardour session's XML, MIDI sources, and LV2 TTL state in one text archive.

Check in:
    python3 ardour/ardour_midi_txt.py pack /path/to/session /path/to/session.txt
    python3 ardour/ardour_midi_txt.py pack --clean-xml --used-midi-only /path/to/session /path/to/session.txt

Check out (restore before opening the session in Ardour):
    python3 ardour/ardour_midi_txt.py unpack /path/to/session /path/to/session.txt

The archive stores .ardour XML and LV2 .ttl state files as UTF-8 text, relative
plugin state symlinks as metadata, and MIDI as readable per-track event data.
Audio files and large SoundFont (.sf2) blobs are not included.
"""

import argparse
import hashlib
import json
import os
import re
import struct
import tempfile
from pathlib import Path, PurePosixPath
from typing import Any

try:
    from .review import prune_session_xml_bytes, referenced_midi_names_for_session
except ImportError:
    from review import prune_session_xml_bytes, referenced_midi_names_for_session

FORMAT = "ardour-midi-text-archive"
VERSION = 6

CHANNEL_EVENT_NAMES = {
    0x80: "note_off",
    0x90: "note_on",
    0xA0: "polyphonic_pressure",
    0xB0: "control_change",
    0xC0: "program_change",
    0xD0: "channel_pressure",
    0xE0: "pitch_bend",
}
META_EVENT_NAMES = {
    0x00: "sequence_number",
    0x01: "text",
    0x02: "copyright",
    0x03: "track_name",
    0x04: "instrument_name",
    0x05: "lyrics",
    0x06: "marker",
    0x07: "cue_point",
    0x20: "channel_prefix",
    0x2F: "end_of_track",
    0x51: "tempo",
    0x54: "smpte_offset",
    0x58: "time_signature",
    0x59: "key_signature",
    0x7F: "sequencer_specific",
}
SYSTEM_EVENT_DATA_LENGTHS = {
    0xF1: 1,
    0xF2: 2,
    0xF3: 1,
    0xF6: 0,
    0xF8: 0,
    0xF9: 0,
    0xFA: 0,
    0xFB: 0,
    0xFC: 0,
    0xFD: 0,
    0xFE: 0,
}
CHANNEL_EVENT_TYPES = {name: kind for kind, name in CHANNEL_EVENT_NAMES.items()}
META_EVENT_TYPES = {name: kind for kind, name in META_EVENT_NAMES.items()}


def _event_value(event: dict[str, Any], key: str, maximum: int) -> int:
    value = event.get(key)
    if not isinstance(value, int) or not 0 <= value <= maximum:
        raise ValueError(f"Invalid MIDI event field: {key}")
    return value


def _meta_type(event_name: Any) -> int:
    if not isinstance(event_name, str):
        raise ValueError("Invalid MIDI meta-event name")
    if event_name in META_EVENT_TYPES:
        return META_EVENT_TYPES[event_name]
    match = re.fullmatch(r"meta_0x([0-7a-fA-F]{2})", event_name)
    if match:
        return int(match.group(1), 16)
    raise ValueError(f"Unknown MIDI meta-event name: {event_name}")


def _read_vlq(data: bytes, pos: int) -> tuple[int, int]:
    value = 0
    for _ in range(4):
        if pos >= len(data):
            raise ValueError("Truncated MIDI variable-length quantity")
        byte = data[pos]
        pos += 1
        value = (value << 7) | (byte & 0x7F)
        if byte < 0x80:
            return value, pos
    raise ValueError("MIDI variable-length quantity exceeds four bytes")


def _write_vlq(value: int) -> bytes:
    if not 0 <= value <= 0x0FFFFFFF:
        raise ValueError(f"MIDI delta time is out of range: {value}")
    encoded = [value & 0x7F]
    value >>= 7
    while value:
        encoded.append((value & 0x7F) | 0x80)
        value >>= 7
    return bytes(reversed(encoded))


def midi_to_text(data: bytes) -> dict[str, Any]:
    """Decode an SMF into a readable structure without discarding event data."""
    if len(data) < 14 or data[:4] != b"MThd":
        raise ValueError("Not a Standard MIDI File")
    header_length = struct.unpack_from(">I", data, 4)[0]
    if header_length < 6 or 8 + header_length > len(data):
        raise ValueError("Invalid or truncated MIDI header")
    midi_format, track_count, division = struct.unpack_from(">HHH", data, 8)
    if midi_format not in (0, 1, 2):
        raise ValueError(f"Unsupported MIDI format: {midi_format}")
    header_extra = data[14 : 8 + header_length].hex()
    pos = 8 + header_length
    chunks: list[dict[str, Any]] = []

    while pos < len(data):
        if pos + 8 > len(data):
            raise ValueError("Truncated MIDI chunk header")
        chunk_type = data[pos : pos + 4]
        chunk_length = struct.unpack_from(">I", data, pos + 4)[0]
        start = pos + 8
        end = start + chunk_length
        if end > len(data):
            raise ValueError("Truncated MIDI chunk")
        chunk = data[start:end]
        pos = end
        if chunk_type != b"MTrk":
            chunks.append(
                {
                    "type": chunk_type.decode("ascii", errors="replace"),
                    "raw_hex": chunk.hex(),
                }
            )
            continue

        events: list[dict[str, Any]] = []
        tick = 0
        index = 0
        running_status: int | None = None
        while index < len(chunk):
            delta, index = _read_vlq(chunk, index)
            tick += delta
            if index >= len(chunk):
                raise ValueError("Truncated MIDI event")
            first = chunk[index]
            if first & 0x80:
                status = first
                index += 1
                if 0x80 <= status <= 0xEF:
                    running_status = status
                elif status != 0xFF and not 0xF8 <= status <= 0xFE:
                    running_status = None
            elif running_status is not None:
                status = running_status
            else:
                raise ValueError("MIDI data byte without running status")

            event: dict[str, Any] = {"tick": tick}
            if status < 0xF0:
                kind = status & 0xF0
                data_length = 1 if kind in (0xC0, 0xD0) else 2
                if index + data_length > len(chunk):
                    raise ValueError("Truncated MIDI channel event")
                values = list(chunk[index : index + data_length])
                if any(value & 0x80 for value in values):
                    raise ValueError("Invalid status byte in MIDI channel data")
                index += data_length
                event.update(
                    type="channel",
                    event=CHANNEL_EVENT_NAMES[kind],
                    channel=status & 0x0F,
                )
                if kind in (0x80, 0x90):
                    event.update(note=values[0], velocity=values[1])
                elif kind == 0xA0:
                    event.update(note=values[0], pressure=values[1])
                elif kind == 0xB0:
                    event.update(controller=values[0], value=values[1])
                elif kind == 0xC0:
                    event["program"] = values[0]
                elif kind == 0xD0:
                    event["pressure"] = values[0]
                elif kind == 0xE0:
                    event["pitch_bend"] = (values[1] << 7) | values[0]
            elif status == 0xFF:
                if index >= len(chunk):
                    raise ValueError("Truncated MIDI meta event")
                meta_type = chunk[index]
                index += 1
                length, index = _read_vlq(chunk, index)
                if index + length > len(chunk):
                    raise ValueError("Truncated MIDI meta-event payload")
                payload = chunk[index : index + length]
                index += length
                event.update(
                    type="meta",
                    event=META_EVENT_NAMES.get(meta_type, f"meta_0x{meta_type:02x}"),
                    data_hex=payload.hex(),
                )
            elif status in (0xF0, 0xF7):
                length, index = _read_vlq(chunk, index)
                if index + length > len(chunk):
                    raise ValueError("Truncated MIDI sysex payload")
                payload = chunk[index : index + length]
                index += length
                event.update(
                    type="sysex",
                    event="sysex" if status == 0xF0 else "sysex_continuation",
                    data_hex=payload.hex(),
                )
            elif status in SYSTEM_EVENT_DATA_LENGTHS:
                data_length = SYSTEM_EVENT_DATA_LENGTHS[status]
                if index + data_length > len(chunk):
                    raise ValueError("Truncated MIDI system event")
                payload = chunk[index : index + data_length]
                if any(value & 0x80 for value in payload):
                    raise ValueError("Invalid status byte in MIDI system data")
                index += data_length
                event.update(
                    type="system",
                    event=f"system_0x{status:02x}",
                    data_hex=payload.hex(),
                )
            else:
                raise ValueError(f"Unsupported MIDI status byte: 0x{status:02x}")
            events.append(event)

        chunks.append({"type": "MTrk", "end_tick": tick, "events": events})

    actual_tracks = sum(chunk["type"] == "MTrk" for chunk in chunks)
    if actual_tracks != track_count:
        raise ValueError(
            f"MIDI header declares {track_count} tracks but contains {actual_tracks}"
        )
    return {
        "format": midi_format,
        "division": division,
        "header_extra_hex": header_extra,
        "chunks": chunks,
    }


def midi_from_text(document: dict[str, Any]) -> bytes:
    """Rebuild an SMF from the readable MIDI structure."""
    if not isinstance(document, dict):
        raise ValueError("MIDI text data must be an object")
    midi_format = document.get("format")
    division = document.get("division")
    if not isinstance(midi_format, int) or midi_format not in (0, 1, 2):
        raise ValueError("Invalid MIDI format in text archive")
    if not isinstance(division, int) or not 0 <= division <= 0xFFFF:
        raise ValueError("Invalid MIDI time division in text archive")
    if not isinstance(document.get("chunks"), list):
        raise ValueError("MIDI chunks must be a list")
    header_extra = bytes.fromhex(document.get("header_extra_hex", ""))
    chunks: list[bytes] = []
    track_count = 0

    for chunk in document["chunks"]:
        if not isinstance(chunk, dict):
            raise ValueError("Invalid MIDI chunk in text archive")
        chunk_type = chunk.get("type")
        if chunk_type != "MTrk":
            if not isinstance(chunk_type, str) or len(chunk_type) != 4:
                raise ValueError("Invalid unknown MIDI chunk type")
            try:
                chunk_id = chunk_type.encode("ascii")
                payload = bytes.fromhex(chunk["raw_hex"])
            except (KeyError, UnicodeEncodeError, ValueError) as exc:
                raise ValueError("Invalid unknown MIDI chunk payload") from exc
        else:
            track_count += 1
            events = chunk.get("events")
            if not isinstance(events, list):
                raise ValueError("MIDI track events must be a list")
            track = bytearray()
            previous_tick = 0
            for event in events:
                if not isinstance(event, dict):
                    raise ValueError("Invalid MIDI event")
                tick = event.get("tick")
                if (
                    not isinstance(tick, int)
                    or tick < previous_tick
                    or tick > 0x7FFFFFFFFFFFFFFF
                ):
                    raise ValueError("MIDI event ticks must be nonnegative and ordered")
                track += _write_vlq(tick - previous_tick)
                previous_tick = tick

                event_type = event.get("type")
                event_name = event.get("event")
                if event_type == "channel":
                    kind = CHANNEL_EVENT_TYPES.get(event_name)
                    channel = _event_value(event, "channel", 15)
                    if kind is None:
                        raise ValueError(f"Unknown MIDI channel event: {event_name}")
                    status = kind | channel
                    if kind in (0x80, 0x90):
                        values = [
                            _event_value(event, "note", 127),
                            _event_value(event, "velocity", 127),
                        ]
                    elif kind == 0xA0:
                        values = [
                            _event_value(event, "note", 127),
                            _event_value(event, "pressure", 127),
                        ]
                    elif kind == 0xB0:
                        values = [
                            _event_value(event, "controller", 127),
                            _event_value(event, "value", 127),
                        ]
                    elif kind == 0xC0:
                        values = [_event_value(event, "program", 127)]
                    elif kind == 0xD0:
                        values = [_event_value(event, "pressure", 127)]
                    else:
                        pitch_bend = _event_value(event, "pitch_bend", 16383)
                        values = [pitch_bend & 0x7F, pitch_bend >> 7]
                    track.append(status)
                    track.extend(values)
                elif event_type == "meta":
                    meta_type = _meta_type(event_name)
                    if (
                        "data_hex" not in event
                        or not isinstance(event["data_hex"], str)
                    ):
                        raise ValueError("Invalid MIDI meta-event payload")
                    try:
                        payload = bytes.fromhex(event["data_hex"])
                    except ValueError as exc:
                        raise ValueError("Invalid MIDI meta-event payload") from exc
                    track.extend((0xFF, meta_type))
                    track += _write_vlq(len(payload)) + payload
                elif event_type == "sysex":
                    if event_name == "sysex":
                        status = 0xF0
                    elif event_name == "sysex_continuation":
                        status = 0xF7
                    else:
                        raise ValueError(f"Unknown MIDI sysex event: {event_name}")
                    try:
                        payload = bytes.fromhex(event["data_hex"])
                    except (KeyError, TypeError, ValueError) as exc:
                        raise ValueError("Invalid MIDI sysex payload") from exc
                    track.append(status)
                    track += _write_vlq(len(payload)) + payload
                elif event_type == "system":
                    if not isinstance(event_name, str):
                        raise ValueError("Invalid MIDI system-event name")
                    match = re.fullmatch(r"system_0x([0-9a-fA-F]{2})", event_name)
                    if not match:
                        raise ValueError(f"Invalid MIDI system-event name: {event_name}")
                    status = int(match.group(1), 16)
                    if status not in SYSTEM_EVENT_DATA_LENGTHS:
                        raise ValueError(f"Unsupported MIDI status byte: 0x{status:02x}")
                    try:
                        payload = bytes.fromhex(event["data_hex"])
                    except (KeyError, TypeError, ValueError) as exc:
                        raise ValueError("Invalid MIDI system-event payload") from exc
                    if len(payload) != SYSTEM_EVENT_DATA_LENGTHS[status] or any(
                        value & 0x80 for value in payload
                    ):
                        raise ValueError("Invalid MIDI system-event data")
                    track.append(status)
                    track.extend(payload)
                else:
                    raise ValueError(f"Unsupported MIDI event type: {event_type!r}")

            end_tick = chunk.get("end_tick")
            if (
                not isinstance(end_tick, int)
                or end_tick < previous_tick
                or end_tick > 0x7FFFFFFFFFFFFFFF
            ):
                raise ValueError("Invalid MIDI track end tick")
            if end_tick > previous_tick:
                track += _write_vlq(end_tick - previous_tick)
                track += b"\xFF\x2F\x00"
            payload = bytes(track)
            chunk_id = b"MTrk"

        if len(payload) > 0xFFFFFFFF:
            raise ValueError("MIDI chunk exceeds the maximum SMF chunk size")
        chunks.append(chunk_id + struct.pack(">I", len(payload)) + payload)

    if midi_format == 0 and track_count != 1:
        raise ValueError("MIDI format 0 must contain exactly one track")
    if track_count > 0xFFFF:
        raise ValueError("Too many MIDI tracks")
    header = (
        b"MThd"
        + struct.pack(">IHHH", 6 + len(header_extra), midi_format, track_count, division)
        + header_extra
    )
    return header + b"".join(chunks)


def _session_root(
    path: Path, require_session_file: bool = True, create_dir: bool = False
) -> Path:
    if create_dir:
        path.mkdir(parents=True, exist_ok=True)
    root = path.resolve(strict=True)
    if not root.is_dir():
        raise ValueError(f"Session root is not a directory: {path}")
    if require_session_file and not any(root.glob("*.ardour")):
        raise ValueError(f"No .ardour session file found in: {root}")
    return root


def _session_files(root: Path) -> list[Path]:
    files = []
    for path in root.glob("*.ardour"):
        if path.is_symlink():
            raise ValueError(f"Refusing to archive symlinked session XML: {path}")
        if path.is_file():
            files.append(path)
    if not files:
        raise ValueError(f"No .ardour session file found in: {root}")
    return files


def _midi_files(root: Path, used_midi_only: bool = False) -> list[Path]:
    interchange = root / "interchange"
    if not interchange.is_dir():
        return []

    used_names = referenced_midi_names_for_session(root) if used_midi_only else None
    files = []
    for path in interchange.rglob("*"):
        if path.suffix.lower() not in {".mid", ".midi"}:
            continue
        if path.is_symlink():
            raise ValueError(f"Refusing to archive symlinked MIDI source: {path}")
        if path.is_file() and "midifiles" in path.relative_to(interchange).parts:
            if used_names is not None and path.name not in used_names:
                continue
            files.append(path)
    return sorted(files, key=lambda p: p.relative_to(root).as_posix())


def _state_dir_rank(path: Path, plugins_dir: Path) -> tuple[int, str]:
    state_name = path.relative_to(plugins_dir).parts[1]
    digits = "".join(ch for ch in state_name if ch.isdigit())
    return (int(digits) if digits else 0, state_name)


def _is_safe_relative_link_target(root: Path, dest: Path, target: str) -> bool:
    if not target or "\x00" in target or "\\" in target:
        return False
    target_path = PurePosixPath(target)
    if target_path.is_absolute() or re.match(r"^[A-Za-z]:", target):
        return False

    root_norm = Path(os.path.normpath(root))
    dest_parent_norm = Path(os.path.normpath(dest.parent))
    candidate = Path(os.path.normpath(dest_parent_norm / Path(*target_path.parts)))
    return candidate.is_relative_to(root_norm)


def _plugin_state_entries(
    root: Path, dedup_states: bool = True
) -> tuple[list[Path], list[tuple[Path, str]]]:
    plugins_dir = root / "plugins"
    if not plugins_dir.is_dir():
        return [], []

    ttl_files: list[Path] = []
    symlinks: list[tuple[Path, str]] = []
    for dirpath, dirnames, filenames in os.walk(plugins_dir, followlinks=False):
        current_dir = Path(dirpath)

        # Prune symlinked subdirectories so we never traverse outside the session.
        dirnames[:] = [
            name for name in dirnames if not (current_dir / name).is_symlink()
        ]

        for name in filenames:
            path = current_dir / name
            rel_parts = path.relative_to(plugins_dir).parts
            if len(rel_parts) < 3 or not rel_parts[1].startswith("state"):
                continue
            if path.is_symlink():
                link_target = os.readlink(path)
                if _is_safe_relative_link_target(root, path, link_target):
                    symlinks.append((path, link_target))
                continue
            if path.is_file() and path.suffix.lower() == ".ttl":
                ttl_files.append(path)

    if dedup_states:
        # Deduplicate only within the same plugin (<processor_id>); cross-plugin copies stay.
        chosen: dict[tuple[str, str, str], Path] = {}
        for path in ttl_files:
            proc_id = path.relative_to(plugins_dir).parts[0]
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            key = (proc_id, path.name, digest)
            existing = chosen.get(key)
            if existing is None or _state_dir_rank(path, plugins_dir) > _state_dir_rank(
                existing, plugins_dir
            ):
                chosen[key] = path
        ttl_files = list(chosen.values())

    ttl_files.sort(key=lambda p: p.relative_to(root).as_posix())
    symlinks.sort(key=lambda item: item[0].relative_to(root).as_posix())
    return ttl_files, symlinks


def _atomic_write(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temp_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    try:
        with os.fdopen(fd, "wb") as file:
            file.write(data)
            file.flush()
            os.fsync(file.fileno())
        os.replace(temp_name, path)
    except BaseException:
        try:
            os.unlink(temp_name)
        except FileNotFoundError:
            pass
        raise


def pack(
    root_arg: Path,
    archive: Path,
    clean_xml: bool = False,
    used_midi_only: bool = False,
    dedup_ttl_states: bool = True,
) -> int:
    root = _session_root(root_arg)
    files: list[dict[str, Any]] = []
    ttl_files, symlinks = _plugin_state_entries(root, dedup_states=dedup_ttl_states)
    source_files = (
        _session_files(root)
        + _midi_files(root, used_midi_only=used_midi_only)
        + ttl_files
    )
    pruned_sources = 0
    pruned_regions = 0

    for path in sorted(source_files, key=lambda p: p.relative_to(root).as_posix()):
        data = path.read_bytes()
        relative = path.relative_to(root).as_posix()
        entry: dict[str, Any] = {"path": relative}
        suffix = Path(relative).suffix.lower()
        if suffix == ".ardour":
            if clean_xml:
                data, removed_src, removed_reg = prune_session_xml_bytes(data)
                pruned_sources += removed_src
                pruned_regions += removed_reg
            try:
                entry["text"] = data.decode("utf-8")
            except UnicodeDecodeError as exc:
                raise ValueError(
                    f"Session XML is not UTF-8 text and cannot be archived as text: {path}"
                ) from exc
            entry["size"] = len(data)
            entry["sha256"] = hashlib.sha256(data).hexdigest()
        elif suffix == ".ttl":
            try:
                entry["text"] = data.decode("utf-8")
            except UnicodeDecodeError as exc:
                raise ValueError(
                    f"LV2 TTL state is not UTF-8 text and cannot be archived as text: {path}"
                ) from exc
            entry["size"] = len(data)
            entry["sha256"] = hashlib.sha256(data).hexdigest()
        elif suffix in {".mid", ".midi"}:
            entry["encoding"] = "midi-events-v1"
            entry["midi"] = midi_to_text(data)
        else:
            raise ValueError(f"Unsupported archived file type: {path}")
        files.append(entry)

    for link_path, link_target in symlinks:
        relative = link_path.relative_to(root).as_posix()
        files.append(
            {
                "path": relative,
                "encoding": "symlink",
                "target": link_target,
            }
        )

    files.sort(key=lambda item: item["path"])

    document = {
        "format": FORMAT,
        "version": VERSION,
        "files": files,
    }
    encoded = (
        json.dumps(document, indent=2, sort_keys=True, ensure_ascii=False) + "\n"
    ).encode("utf-8")
    _atomic_write(archive, encoded)

    session_count = sum(Path(entry["path"]).suffix.lower() == ".ardour" for entry in files)
    link_count = sum(entry.get("encoding") == "symlink" for entry in files)
    ttl_count = sum(
        Path(entry["path"]).suffix.lower() == ".ttl" and entry.get("encoding") != "symlink"
        for entry in files
    )
    midi_count = len(files) - session_count - ttl_count - link_count
    msg = (
        f"Archived {session_count} session XML file(s), "
        f"{midi_count} MIDI file(s), {ttl_count} TTL state file(s), "
        f"and {link_count} symlink(s) to {archive}"
    )
    notes: list[str] = []
    if dedup_ttl_states:
        notes.append("deduped TTL per plugin")
    if used_midi_only:
        notes.append("used MIDI only")
    if clean_xml:
        notes.append(f"pruned {pruned_sources} source(s), {pruned_regions} region(s)")
    if notes:
        msg += f" ({'; '.join(notes)})"
    print(msg)
    return len(files)


def _is_safe_archive_path(relative: str) -> tuple[bool, PurePosixPath | None]:
    if not isinstance(relative, str) or "\\" in relative or "\x00" in relative:
        return False, None
    rel_path = PurePosixPath(relative)
    if (
        rel_path.is_absolute()
        or not rel_path.parts
        or ".." in rel_path.parts
        or "." in rel_path.parts
        or re.match(r"^[A-Za-z]:", relative)
    ):
        return False, None
    return True, rel_path


def _classify_path(rel_path: PurePosixPath, is_symlink: bool = False) -> str | None:
    suffix = Path(rel_path.name).suffix.lower()
    if is_symlink:
        if (
            len(rel_path.parts) >= 4
            and rel_path.parts[0] == "plugins"
            and rel_path.parts[2].startswith("state")
        ):
            return "symlink"
        return None
    if len(rel_path.parts) == 1 and suffix == ".ardour":
        return "ardour"
    if (
        len(rel_path.parts) >= 4
        and rel_path.parts[0] == "interchange"
        and "midifiles" in rel_path.parts[1:-1]
        and suffix in {".mid", ".midi"}
    ):
        return "midi"
    if (
        len(rel_path.parts) >= 4
        and rel_path.parts[0] == "plugins"
        and rel_path.parts[2].startswith("state")
        and suffix == ".ttl"
    ):
        return "ttl"
    return None


def _safe_target(root: Path, relative: str, is_symlink: bool = False) -> Path:
    valid, rel_path = _is_safe_archive_path(relative)
    if not valid or rel_path is None:
        raise ValueError(f"Invalid or unsafe archive path: {relative!r}")
    if _classify_path(rel_path, is_symlink=is_symlink) is None:
        raise ValueError(f"Not an allowed Ardour archive path: {relative!r}")

    target = root.joinpath(*rel_path.parts)
    resolved_parent = target.parent.resolve()
    if not resolved_parent.is_relative_to(root):
        raise ValueError(f"Archive path escapes session root: {relative!r}")
    return target


def _load_archive(archive: Path) -> list[tuple[str, str, bytes | str]]:
    try:
        document = json.loads(archive.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        raise ValueError(f"Cannot read text archive {archive}: {exc}") from exc

    if not isinstance(document, dict):
        raise ValueError("Archive root must be a JSON object")
    if document.get("format") != FORMAT or document.get("version") != VERSION:
        raise ValueError("Unsupported MIDI text archive format or version")
    entries = document.get("files")
    if not isinstance(entries, list):
        raise ValueError("Archive 'files' must be a list")

    decoded: list[tuple[str, str, bytes | str]] = []
    seen: set[str] = set()
    for index, entry in enumerate(entries):
        if not isinstance(entry, dict):
            raise ValueError(f"Archive file entry {index} must be an object")
        relative = entry.get("path")
        valid, rel_path = _is_safe_archive_path(relative)
        if not valid or rel_path is None:
            raise ValueError(f"Archive file entry {index} has an invalid path")
        if relative in seen:
            raise ValueError(f"Duplicate archive path: {relative!r}")
        seen.add(relative)

        is_symlink = entry.get("encoding") == "symlink"
        kind = _classify_path(rel_path, is_symlink=is_symlink)
        if kind == "symlink":
            target = entry.get("target")
            if not isinstance(target, str):
                raise ValueError(f"Symlink entry {relative!r} is missing target")
            decoded.append((relative, "symlink", target))
            continue

        if kind == "midi":
            if entry.get("encoding") != "midi-events-v1":
                raise ValueError(f"Unsupported MIDI encoding for {relative!r}")
            midi_data = entry.get("midi")
            try:
                data = midi_from_text(midi_data)
            except (TypeError, ValueError) as exc:
                raise ValueError(f"Invalid MIDI event data for {relative!r}: {exc}") from exc
            decoded.append((relative, "file", data))
            continue

        if kind in {"ardour", "ttl"}:
            text = entry.get("text")
            if not isinstance(text, str):
                raise ValueError(f"Archive entry {relative!r} is missing text data")
            data = text.encode("utf-8")
        else:
            raise ValueError(f"Unsupported file type in archive: {relative!r}")

        if entry.get("size") != len(data):
            raise ValueError(f"Size mismatch for {relative!r}")
        digest = hashlib.sha256(data).hexdigest()
        if entry.get("sha256") != digest:
            raise ValueError(f"SHA-256 mismatch for {relative!r}")
        decoded.append((relative, "file", data))
    return decoded


def _write_symlink(target: Path, link_target: str) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.is_symlink() or target.exists():
        target.unlink()
    os.symlink(link_target, target)


def unpack(
    root_arg: Path,
    archive: Path,
    force: bool,
    rename_session: bool = True,
) -> int:
    root = _session_root(root_arg, require_session_file=False, create_dir=True)
    entries = _load_archive(archive)
    ardour_entries = [
        (relative, kind, payload)
        for relative, kind, payload in entries
        if kind == "file" and relative.endswith(".ardour")
    ]
    renamed_name = root.name if (rename_session and len(ardour_entries) == 1) else None

    prepared: list[tuple[Path, str, bytes | str, str]] = []
    targets: set[Path] = set()

    for relative, kind, payload in entries:
        dest_relative = relative
        if renamed_name and kind == "file" and relative.endswith(".ardour"):
            dest_relative = f"{renamed_name}.ardour"

        target = _safe_target(root, dest_relative, is_symlink=(kind == "symlink"))
        if target in targets:
            raise ValueError(f"Duplicate destination path: {dest_relative!r}")
        targets.add(target)

        if kind == "symlink":
            assert isinstance(payload, str)
            if not _is_safe_relative_link_target(root, target, payload):
                raise ValueError(
                    f"Unsafe symlink target for {relative!r}: {payload!r}"
                )
            if target.is_symlink():
                existing_link = os.readlink(target)
                if existing_link != payload and not force:
                    raise ValueError(
                        f"{target} already exists with different symlink target; "
                        "use --force to replace it"
                    )
            elif target.exists() and not force:
                raise ValueError(
                    f"{target} already exists as a non-symlink; "
                    "use --force to replace it"
                )
        else:
            assert isinstance(payload, bytes)
            if target.is_symlink() and not force:
                raise ValueError(
                    f"{target} already exists as a symlink; use --force to replace it"
                )
            if target.exists() and not target.is_symlink() and not force:
                current_hash = hashlib.sha256(target.read_bytes()).hexdigest()
                archive_hash = hashlib.sha256(payload).hexdigest()
                if current_hash != archive_hash:
                    raise ValueError(
                        f"{target} already exists with different contents; "
                        "use --force to replace it"
                    )
        prepared.append((target, kind, payload, dest_relative))

    restored = 0
    # Restore media, symlinks, and TTL state first, session XML last, so a
    # partially restored archive does not leave a session file ready to open.
    prepared.sort(key=lambda item: item[3].endswith(".ardour"))
    for target, kind, payload, relative in prepared:
        if kind == "symlink":
            assert isinstance(payload, str)
            if target.is_symlink() and os.readlink(target) == payload and not force:
                continue
            _write_symlink(target, payload)
            restored += 1
        else:
            assert isinstance(payload, bytes)
            if target.exists() and not target.is_symlink() and not force:
                continue
            _atomic_write(target, payload)
            restored += 1

    msg = f"Restored {restored} session/MIDI/TTL/symlink entry(ies) from {archive}"
    if renamed_name and ardour_entries:
        orig_name = Path(ardour_entries[0][0]).name
        if orig_name != f"{renamed_name}.ardour":
            msg += f" (renamed {orig_name} -> {renamed_name}.ardour)"
    print(msg)
    return restored


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Pack and restore Ardour XML, MIDI sources, LV2 TTL state, and links"
    )
    commands = parser.add_subparsers(dest="command", required=True)

    pack_parser = commands.add_parser("pack", help="create a text archive")
    pack_parser.add_argument("session_root", type=Path)
    pack_parser.add_argument("archive", type=Path)
    pack_parser.add_argument(
        "--clean-xml",
        action="store_true",
        help="prune unreferenced <Source> and orphaned <Region> entries from .ardour XML",
    )
    pack_parser.add_argument(
        "--used-midi-only",
        action="store_true",
        help="only include MIDI files referenced by active playlists in review.py",
    )
    pack_parser.add_argument(
        "--no-dedup-ttl-states",
        action="store_true",
        help="keep duplicate TTL state files across stateN directories within a plugin",
    )

    unpack_parser = commands.add_parser("unpack", help="restore session/MIDI/TTL/links")
    unpack_parser.add_argument("session_root", type=Path)
    unpack_parser.add_argument("archive", type=Path)
    unpack_parser.add_argument(
        "--force",
        action="store_true",
        help="replace existing files or symlinks even if they differ",
    )
    unpack_parser.add_argument(
        "--no-rename-session",
        action="store_true",
        help="keep the archived .ardour filename instead of matching session_root",
    )

    args = parser.parse_args()
    try:
        if args.command == "pack":
            pack(
                args.session_root,
                args.archive,
                clean_xml=args.clean_xml,
                used_midi_only=args.used_midi_only,
                dedup_ttl_states=not args.no_dedup_ttl_states,
            )
        else:
            unpack(
                args.session_root,
                args.archive,
                args.force,
                rename_session=not args.no_rename_session,
            )
    except (OSError, ValueError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
