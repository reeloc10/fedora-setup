<!-- File: LV2_README.md -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
<!-- Copyright 2026 reeloc10 -->

# LV2 Audio Denoisers (`speex_lv2` & `rnnoise_lv2`)

Lightweight, buffer-safe stereo LV2 audio noise suppression plugins built around **SpeexDSP** and **RNNoise**.

- **Fixed Sample Rate:** Requires a `48000 Hz` audio stream (`47990 Hz` – `48010 Hz` tolerance).
- **Frame Size:** 480 samples (10 ms latency).
- **License:** Apache-2.0

## Bundle Structure

LV2 hosts (such as Ardour) require binaries and Turtle metadata to reside inside a directory ending in `.lv2`:

> [!NOTE]
> Assumes an LV2 bundle named `reeloc-denoisers.lv2` containing two filters: `speex_lv2` and `rnnoise_lv2`.

```text
reeloc-denoisers.lv2/
├── manifest.ttl
├── speex_lv2.ttl
├── rnnoise_lv2.ttl
├── speex_lv2.so
└── rnnoise_lv2.so
```

## Installation & Host Configuration

Copy or bind-mount the `.lv2` bundle into a path scanned by your DAW:

- **System-wide:** `/usr/lib64/lv2/reeloc-denoisers.lv2`
- **User-local:** `~/.lv2/reeloc-denoisers.lv2`
- **Custom / Sandboxed (`bwrap`):** Set `LV2_PATH="/usr/lib64/lv2:/path/to/bundles"`

## Plugins

> [!NOTE]
> Source code for both filters resides in [https://github.com/reeloc10/fedora-setup](https://github.com/reeloc10/fedora-setup).

| Plugin Name | URI | Controls |
| :--- | :--- | :--- |
| **Speex Stereo Noise Suppressor** | `http://github.com/reeloc10/speex_stereo_suppressor` | Noise Suppression (`-60 dB` to `0 dB`, default `-30 dB`) |
| **RNNoise Stereo Suppressor** | `http://github.com/reeloc10/rnnoise_stereo` | None (automatic neural suppression) |
