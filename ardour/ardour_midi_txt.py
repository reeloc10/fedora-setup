# File: ardour/ardour_midi_txt.py
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 reeloc10

"""Store an Ardour session's XML and MIDI sources in one text-only archive.

Check in:
    python3 ardour/ardour_midi_txt.py pack /path/to/session /path/to/session.txt

Check out (restore before opening the session in Ardour):
    python3 ardour/ardour_midi_txt.py unpack /path/to/session /path/to/session.txt

The archive stores .ardour XML as UTF-8 text and MIDI as readable per-track
event data. Other media, such as audio files, is not included.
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

FORMAT = "ardour-midi-text-archive"
VERSION = 4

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
                {"type": chunk_type.decode("ascii", errors="replace"),
                 "raw_hex": chunk.hex()}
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


def _session_root(path: Path, require_session_file: bool = True) -> Path:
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


def _midi_files(root: Path) -> list[Path]:
    interchange = root / "interchange"
    if not interchange.is_dir():
        return []

    files = []
    for path in interchange.rglob("*"):
        if path.suffix.lower() not in {".mid", ".midi"}:
            continue
        if path.is_symlink():
            raise ValueError(f"Refusing to archive symlinked MIDI source: {path}")
        if path.is_file() and "midifiles" in path.relative_to(interchange).parts:
            files.append(path)
    return sorted(files, key=lambda p: p.relative_to(root).as_posix())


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


def pack(root_arg: Path, archive: Path) -> int:
    root = _session_root(root_arg)
    files: list[dict[str, Any]] = []
    source_files = _session_files(root) + _midi_files(root)
    for path in sorted(source_files, key=lambda p: p.relative_to(root).as_posix()):
        data = path.read_bytes()
        relative = path.relative_to(root).as_posix()
        entry: dict[str, Any] = {"path": relative}
        suffix = Path(relative).suffix.lower()
        if suffix == ".ardour":
            try:
                entry["text"] = data.decode("utf-8")
            except UnicodeDecodeError as exc:
                raise ValueError(
                    f"Session XML is not UTF-8 text and cannot be archived as text: {path}"
                ) from exc
            entry["size"] = len(data)
            entry["sha256"] = hashlib.sha256(data).hexdigest()
        elif suffix in {".mid", ".midi"}:
            entry["encoding"] = "midi-events-v1"
            entry["midi"] = midi_to_text(data)
        else:
            raise ValueError(f"Unsupported archived file type: {path}")
        files.append(entry)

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
    midi_count = len(files) - session_count
    print(
        f"Archived {session_count} session XML file(s) and "
        f"{midi_count} MIDI file(s) to {archive}"
    )
    return len(files)


def _safe_target(root: Path, relative: str) -> Path:
    if not isinstance(relative, str) or "\\" in relative or "\x00" in relative:
        raise ValueError(f"Invalid archive path: {relative!r}")
    rel_path = PurePosixPath(relative)
    if (
        rel_path.is_absolute()
        or not rel_path.parts
        or ".." in rel_path.parts
        or "." in rel_path.parts
        or re.match(r"^[A-Za-z]:", relative)
    ):
        raise ValueError(f"Unsafe archive path: {relative!r}")
    is_session_xml = (
        len(rel_path.parts) == 1
        and Path(rel_path.name).suffix.lower() == ".ardour"
    )
    is_midi = (
        len(rel_path.parts) >= 4
        and rel_path.parts[0] == "interchange"
        and "midifiles" in rel_path.parts[1:-1]
        and Path(rel_path.name).suffix.lower() in {".mid", ".midi"}
    )
    if not (is_session_xml or is_midi):
        raise ValueError(f"Not an Ardour MIDI source path: {relative!r}")

    target = root.joinpath(*rel_path.parts)
    resolved_parent = target.parent.resolve()
    if not resolved_parent.is_relative_to(root):
        raise ValueError(f"Archive path escapes session root: {relative!r}")
    if target.is_symlink():
        raise ValueError(f"Refusing to overwrite symlink: {target}")
    return target


def _load_archive(archive: Path) -> list[tuple[str, bytes]]:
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

    decoded: list[tuple[str, bytes]] = []
    seen: set[str] = set()
    for index, entry in enumerate(entries):
        if not isinstance(entry, dict):
            raise ValueError(f"Archive file entry {index} must be an object")
        relative = entry.get("path")
        if not isinstance(relative, str):
            raise ValueError(f"Archive file entry {index} has an invalid path")
        if relative in seen:
            raise ValueError(f"Duplicate archive path: {relative!r}")
        seen.add(relative)
        is_session_xml = (
            len(PurePosixPath(relative).parts) == 1
            and Path(relative).suffix.lower() == ".ardour"
        )
        is_midi = Path(relative).suffix.lower() in {".mid", ".midi"}
        if is_midi:
            if entry.get("encoding") != "midi-events-v1":
                raise ValueError(f"Unsupported MIDI encoding for {relative!r}")
            midi_data = entry.get("midi")
            try:
                data = midi_from_text(midi_data)
            except (TypeError, ValueError) as exc:
                raise ValueError(f"Invalid MIDI event data for {relative!r}: {exc}") from exc
            decoded.append((relative, data))
            continue
        if is_session_xml:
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
        decoded.append((relative, data))
    return decoded


def unpack(root_arg: Path, archive: Path, force: bool) -> int:
    root = _session_root(root_arg, require_session_file=False)
    entries = _load_archive(archive)
    prepared: list[tuple[Path, bytes, str]] = []
    targets: set[Path] = set()

    for relative, data in entries:
        target = _safe_target(root, relative)
        if target in targets:
            raise ValueError(f"Duplicate destination path: {relative!r}")
        targets.add(target)
        if target.exists() and not force:
            current_hash = hashlib.sha256(target.read_bytes()).hexdigest()
            archive_hash = hashlib.sha256(data).hexdigest()
            if current_hash != archive_hash:
                raise ValueError(
                    f"{target} already exists with different contents; "
                    "use --force to replace it"
                )
        prepared.append((target, data, relative))

    restored = 0
    # Restore media first and session XML last, so a partially restored archive
    # does not leave a session file that appears ready to open.
    prepared.sort(key=lambda item: item[2].endswith(".ardour"))
    for target, data, relative in prepared:
        if target.exists() and not force:
            continue
        _atomic_write(target, data)
        restored += 1

    print(f"Restored {restored} session/MIDI file(s) from {archive}")
    return restored


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Pack and restore Ardour MIDI sources as one text archive"
    )
    commands = parser.add_subparsers(dest="command", required=True)

    pack_parser = commands.add_parser("pack", help="create a text archive")
    pack_parser.add_argument("session_root", type=Path)
    pack_parser.add_argument("archive", type=Path)

    unpack_parser = commands.add_parser("unpack", help="restore MIDI sources")
    unpack_parser.add_argument("session_root", type=Path)
    unpack_parser.add_argument("archive", type=Path)
    unpack_parser.add_argument(
        "--force",
        action="store_true",
        help="replace existing MIDI files even if their contents differ",
    )

    args = parser.parse_args()
    try:
        if args.command == "pack":
            pack(args.session_root, args.archive)
        else:
            unpack(args.session_root, args.archive, args.force)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
