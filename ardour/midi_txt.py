# File: ardour/midi_txt.py
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 reeloc10
import argparse
import csv
import struct
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

FRAMING_ATTRS = (
    "whole-file",
    "start",
    "length",
    "sync-position",
    "ancestral-start",
    "ancestral-length",
)


def read_vlq(buf: bytes, pos: int) -> tuple[int, int]:
    val = 0
    while True:
        b = buf[pos]
        pos += 1
        val = (val << 7) | (b & 0x7F)
        if not (b & 0x80):
            return val, pos


def vlq(n: int) -> bytes:
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append((n & 0x7F) | 0x80)
        n >>= 7
    return bytes(reversed(out))


def parse_midi(path: str) -> tuple[int, int, list[tuple[int, int, int, int, int]]]:
    with open(path, "rb") as f:
        data = f.read()

    if data[:4] != b"MThd":
        raise ValueError("Not a Standard MIDI File")
    hdr_len, _fmt, ntracks, tpb = struct.unpack(">IHHH", data[4:14])
    pos = 8 + hdr_len

    bpm = 120
    active: dict[tuple[int, int], tuple[int, int]] = {}
    notes: list[tuple[int, int, int, int, int]] = []

    for _ in range(ntracks):
        if data[pos : pos + 4] != b"MTrk":
            raise ValueError("Expected MTrk chunk")
        trk_len = struct.unpack(">I", data[pos + 4 : pos + 8])[0]
        trk = data[pos + 8 : pos + 8 + trk_len]
        pos += 8 + trk_len

        t = 0
        i = 0
        running = 0
        while i < len(trk):
            dt, i = read_vlq(trk, i)
            t += dt
            status = trk[i]
            if status < 0x80:
                status = running
            else:
                i += 1
                if status < 0xF0:
                    running = status

            if status == 0xFF:
                meta_type = trk[i]
                i += 1
                length, i = read_vlq(trk, i)
                payload = trk[i : i + length]
                i += length
                if meta_type == 0x51 and length == 3:
                    mpqn = int.from_bytes(payload, "big")
                    bpm = round(60_000_000 / mpqn)
            elif status in (0xF0, 0xF7):
                length, i = read_vlq(trk, i)
                i += length
            else:
                kind = status & 0xF0
                ch = status & 0x0F
                if kind in (0xC0, 0xD0):
                    i += 1
                else:
                    d1, d2 = trk[i], trk[i + 1]
                    i += 2
                    if kind == 0x90 and d2 > 0:
                        active[(ch, d1)] = (t, d2)
                    elif kind == 0x80 or (kind == 0x90 and d2 == 0):
                        start_t, vel = active.pop((ch, d1), (t, 0))
                        notes.append((ch, start_t, max(0, t - start_t), d1, vel))

    notes.sort(key=lambda r: (r[1], r[0], r[3]))
    return bpm, tpb, notes


def read_region_framing(session_path: Path, region_name: str) -> dict[str, str]:
    root = ET.parse(session_path).getroot()
    for reg in root.iter("Region"):
        if reg.attrib.get("name") == region_name:
            framing = {"region": region_name}
            for attr in FRAMING_ATTRS:
                if attr in reg.attrib:
                    framing[attr] = reg.attrib[attr]
            return framing
    raise ValueError(f"Region not found in {session_path}: {region_name}")


def patch_session_framing(
    in_session: Path,
    out_session: Path,
    region_name: str,
    framing: dict[str, str],
) -> None:
    tree = ET.parse(in_session)
    root = tree.getroot()
    target = None
    for reg in root.iter("Region"):
        if reg.attrib.get("name") == region_name:
            target = reg
            break
    if target is None:
        raise ValueError(f"Region not found in {in_session}: {region_name}")

    for attr in FRAMING_ATTRS:
        if attr in framing:
            target.set(attr, framing[attr])

    out_session.parent.mkdir(parents=True, exist_ok=True)
    tree.write(out_session, encoding="utf-8", xml_declaration=True)


def encode_txt(
    src_mid: Path,
    dst_txt: Path,
    session_path: Path | None = None,
    region_name: str | None = None,
) -> None:
    bpm, tpb, notes = parse_midi(str(src_mid))
    framing: dict[str, str] = {}
    if session_path is not None and region_name:
        framing = read_region_framing(session_path, region_name)

    dst_txt.parent.mkdir(parents=True, exist_ok=True)
    with open(dst_txt, "w", newline="", encoding="utf-8") as f:
        f.write(f"# bpm={bpm},tpb={tpb}\n")
        for key, val in framing.items():
            f.write(f"# ardour.{key}={val}\n")
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["channel", "start_beat", "note", "duration_beats", "velocity"])
        for ch, start_t, dur_t, note, vel in notes:
            w.writerow([
                ch,
                f"{start_t / tpb:.6f}".rstrip("0").rstrip("."),
                note,
                f"{dur_t / tpb:.6f}".rstrip("0").rstrip("."),
                vel,
            ])


def decode_txt(
    src_txt: Path,
    dst_mid: Path,
    session_path: Path | None = None,
    out_session: Path | None = None,
    target_region: str | None = None,
) -> None:
    bpm = 120
    tpb = 480
    framing: dict[str, str] = {}
    rows = []

    with open(src_txt, "r", encoding="utf-8") as f:
        lines = []
        for line in f:
            s = line.strip()
            if not s:
                continue
            if s.startswith("#"):
                body = s[1:].strip()
                if body.startswith("ardour.") and "=" in body:
                    k, v = body[len("ardour.") :].split("=", 1)
                    framing[k.strip()] = v.strip()
                else:
                    for part in body.split(","):
                        if "=" in part:
                            k, v = [x.strip() for x in part.split("=", 1)]
                            if k == "bpm":
                                bpm = int(v)
                            elif k == "tpb":
                                tpb = int(v)
                continue
            lines.append(line)

    for row in csv.DictReader(lines):
        ch = int(row["channel"]) & 0x0F
        start = float(row["start_beat"])
        note = int(row["note"]) & 0x7F
        dur = float(row["duration_beats"])
        vel = int(row["velocity"]) & 0x7F
        t_on = int(round(start * tpb))
        t_off = int(round((start + dur) * tpb))
        rows.append((t_on, 1, bytes([0x90 | ch, note, vel])))
        rows.append((t_off, 0, bytes([0x80 | ch, note, 0])))

    mpqn = 60_000_000 // bpm
    events = [(0, -1, b"\xFF\x51\x03" + mpqn.to_bytes(3, "big"))] + rows
    events.sort(key=lambda e: (e[0], e[1]))

    track = bytearray()
    last_t = 0
    for t, _, data in events:
        track += vlq(max(0, t - last_t)) + data
        last_t = t
    track += b"\x00\xFF\x2F\x00"

    header = b"MThd" + struct.pack(">IHHH", 6, 0, 1, tpb)
    trk_chunk = b"MTrk" + struct.pack(">I", len(track)) + bytes(track)

    dst_mid.parent.mkdir(parents=True, exist_ok=True)
    with open(dst_mid, "wb") as f:
        f.write(header + trk_chunk)

    if session_path is not None or out_session is not None:
        if not (session_path and out_session):
            sys.exit("decode requires both --session and --out-session to patch Ardour XML")
        region_name = target_region or framing.get("region")
        if not region_name:
            sys.exit("No target region specified and no ardour.region metadata in text file")
        patch_session_framing(session_path, out_session, region_name, framing)


def main() -> None:
    parser = argparse.ArgumentParser(description="Bidirectional MIDI <-> text with Ardour framing")
    sub = parser.add_subparsers(dest="cmd", required=True)

    enc = sub.add_parser("encode")
    enc.add_argument("input_mid", type=Path)
    enc.add_argument("output_txt", type=Path)
    enc.add_argument("--session", type=Path, help=".pending or .ardour session XML")
    enc.add_argument("--region", help="Region name to snapshot framing from")

    dec = sub.add_parser("decode")
    dec.add_argument("input_txt", type=Path)
    dec.add_argument("output_mid", type=Path)
    dec.add_argument("--session", type=Path, help="Input .pending or .ardour XML")
    dec.add_argument("--out-session", type=Path, help="Patched output session XML")
    dec.add_argument("--region", help="Override target Region name in session XML")

    args = parser.parse_args()
    if args.cmd == "encode":
        encode_txt(args.input_mid, args.output_txt, args.session, args.region)
    else:
        decode_txt(
            args.input_txt,
            args.output_mid,
            args.session,
            args.out_session,
            args.region,
        )


if __name__ == "__main__":
    main()
