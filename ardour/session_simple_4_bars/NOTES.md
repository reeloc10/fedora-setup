# Simple 4-Bar Session (`test1Manual`)

Minimal recovery notes for `ardour/session_simple_4_bars/ardour_midi_txt.pack` (committed in `7c923bd`).

## Session Settings
- **Tempo / Meter:** 76 BPM, 4/4
- **Loop Span:** `1|1|0` to `5|1|0`
- **Sample Rate:** 48000 Hz
- **Ardour Version:** 9.10
- **Render Baseline:** `-12.1 dBFS` peak, `-25.4 LUFS` integrated loudness

## Active MIDI Sources & Instruments
Only 2 `.mid` files are referenced by active playlists (verified via `ardour/review.py`):

| Track Name | Instrument | Active MIDI File | Source ID | Notes / Content |
| :--- | :--- | :--- | :--- | :--- |
| `ACE Fluid Synth` | Rhodes (`urn:ardour:a-fluidsynth`, `state-dir="state1"`) | `interchange/test1Manual/midifiles/ACE Fluid Synth-2.mid` | `823` | 4-bar chords: `D4–A4–D5` → `F4–B4–E5` |
| `ACE Fluid Synth 1` | Vibraphone (`urn:ardour:a-fluidsynth`, `state-dir="state1"`) | `interchange/test1Manual/midifiles/Take7_ACE Fluid Synth 1-1.mid` | `1199` | 4-bar line: `F4 → G4 → B4 → E4` |

## Routing & Plugins Used
Both synth tracks route stereo audio (`audio_out 1/2`) into `Music Bus`, which routes to `Master`.

| Plugin / Processor | Location | Format | Fedora 45 Package / Source |
| :--- | :--- | :--- | :--- |
| `ACE Fluid Synth` (`urn:ardour:a-fluidsynth`) | `ACE Fluid Synth`, `ACE Fluid Synth 1` | LV2 | Bundled with Ardour (`ardour9`) |
| `x42-eq` (Parametric Equalizer) | `Music Bus` (slot 1) | LV2 | `lv2-x42-plugins` (`0.21.0-0.4.20250512.fc45`) |
| `MDA Ambience` | `Music Bus` (slot 2) | LV2 | `lv2-mdala-plugins` |
| `x42-dpl` (Digital Peak Limiter) | `Music Bus` (slot 3) | LV2 | `lv2-x42-plugins` (`0.21.0-0.4.20250512.fc45`) |

## Recovery Notes
- **SoundFont / Plugin State:** Both `ACE Fluid Synth` instances (`ACE Fluid Synth` and `ACE Fluid Synth 1`) restore their `.ttl` state files, but their external SoundFont symlinks (`plugins/*/state*/FluidR3_GM.sf2` → `../../../externals/FluidR3_GM.sf2.<n>`) are not self-contained if `externals/` is missing on a fresh restore—leaving **SF2 File** as `(None)` and producing silence until populated or reselected. Non-SoundFont plugin states such as `x42-eq` on `Music Bus` restore cleanly from `.ttl`.
- **Directory Naming:** `ardour_midi_txt.py` (`VERSION = 6`) creates missing target directories on `unpack` and renames a single `.ardour` file to match the folder basename by default (use `--no-rename-session` to preserve the original name, e.g., `test1Manual/test1Manual.ardour`).
- **Stub / Missing-Source Warnings:** Packing with `--clean-xml --used-midi-only` prunes unreferenced `<Source>` and orphaned `<Region>` entries and keeps only active MIDI files. If an older archive still flags missing MIDI sources on open, dismiss with **OK**.

> [!TIP]
> If `Music Bus` plugins appear greyed out or stubbed on open, close and reopen Ardour—check the **Recent Sessions** dialog for **Safe Mode: Disable all Plugins** and uncheck it before opening. Opening an Ardour project expose the same checkbox and may be sufficient for recovery.
