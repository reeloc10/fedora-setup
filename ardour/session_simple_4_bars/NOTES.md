# Simple 4-Bar Session (`test1Manual`)

Minimal disaster-recovery notes for `ardour/session_simple_4_bars/ardour_midi_txt.pack` (committed in `7c923bd`).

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
- **SoundFont / Plugin State:** Both `ACE Fluid Synth` instances.
- **Directory Naming:** Ensure the unpacked folder basename matches the `.ardour` filename (`test1Manual/test1Manual.ardour`) before opening in Ardour.
- **Stub / Missing-Source Warnings:** Unreferenced `<Source>` entries remain in `test1Manual.ardour` from earlier takes. If Ardour flags missing MIDI sources on open, dismiss with **OK**; `Music Bus` LV2 plugins may load as stubs, under review.

> [!TIP]
> If `Music Bus` LV2 plugins appear greyed out or stubbed on open, closing and reopening Ardour may help - check the **Recent Sessions** dialog for **Safe Mode: Disable all Plugins** and uncheck it before opening.
