# System Setup

Useful commands on a fresh Fedora 45 environment.

## 1. Isolate application network

Run any command inside an empty network namespace without root privileges:

```bash
unshare --net --user --map-root-user <command>
```

> **Note on UID Mapping:** Use `--map-root-user` when a command expects UID `0` inside the namespace, and `--map-current-user` when desktop daemons (such as PipeWire/JACK sockets in `/run/user/$UID`) require matching host user permissions.

### Verification

```bash
python3 urllib_inspector.py "https://www.google.com" > /dev/shm/out
# Expected: [*] Request successful! (200 OK)

unshare --net --user --map-root-user python3 urllib_inspector.py "https://www.google.com" > /dev/shm/out
# Expected: [!] Network or URL Error: [Errno 101] Network is unreachable
```

## 2. CPU only

Add to `/etc/environment`:

```bash
# Disable Vulkan renderer for GTK 4 to avoid software rendering overhead (tested on GNOME)
# Without it, the UI may stutter and segfault eventually
GSK_RENDERER=gl
```

## 3. Counting LOC

```bash
git clone --depth 1 <clone url>
find <cloned folder> -type f -name '*.lua' -print0 | xargs -0 wc -l
```

## 4. Desktop Notification with Sound

```bash
# Requires libnotify, may require sound-theme-freedesktop and libcanberra-gtk3
notify-send -h string:sound-name:bell "Front Desk Bell" "New chat message"
```

## 5. Firefox

### Workaround: File Picker Fails Without Nautilus (`xdg-desktop-portal-gnome`)

In `about:config`, set:

- `widget.use-xdg-desktop-portal.file-picker` = `0` (uses Firefox's native GTK file dialog instead of delegating to `org.gnome.Nautilus`)

## 6. Sound

### Requirements

- `yoshimi-2.3.6.1-5.fc45.x86_64`
- `ardour9-9.10.0-1.fc45.x86_64`
- `lsp-plugins-lv2-1.2.37-2.fc45.x86_64`
- `pipewire-jack-audio-connection-kit-1.6.12-1.fc45.x86_64`

### PipeWire Monitoring & Quantum Configuration (CPU-Only / VM)

```bash
# Monitor PipeWire nodes, DSP load, and xruns (ERR column) in a separate terminal tab
pw-top
```

```bash
# Lock global PipeWire quantum to 2048 frames to prevent xrun audio dropouts under software rendering
pw-metadata -n settings 0 clock.force-quantum 2048

# Reset quantum back to dynamic default (0) when finished
pw-metadata -n settings 0 clock.force-quantum 0
```

### PipeWire JACK Graph Verification & Manual Linking

Verify active ports and link Ardour's Master output directly to the hardware playback sink if auto-connect is disabled:

```bash
# List active Ardour and hardware sink ports
pw-link -l | grep -E -i "ardour|playback_F"

# Manually route Ardour Master bus to stereo output (adjust node name if needed)
pw-link "ardour:Master/audio_out 1" "alsa_output.pci-0000_00_03.0.analog-stereo.5:playback_FL"
pw-link "ardour:Master/audio_out 2" "alsa_output.pci-0000_00_03.0.analog-stereo.5:playback_FR"
```

### Yoshimi (Standalone)

```bash
# Invoke with network sandbox (-j: JACK audio, -J: JACK MIDI)
# On first run, set internal buffer size to 2048 in Yoshimi -> Settings to match PipeWire quantum, then save and restart
unshare --net --user --map-current-user pw-jack yoshimi -j -J
```

### Ardour 9 (DAW Host & Plugin Pipeline)

Invoking Ardour inside the network sandbox via PipeWire's JACK bridge:

```bash
unshare --net --user --map-current-user pw-jack ardour9
# Note: 'Gtk-Message: Failed to load module "canberra-gtk-module"' may be ignored.
# You may pass '--bypass-plugins' for initial session recovery, but omit it for normal audio/MIDI routing.
# Confirm startup logs show JACK backend initialization rather than an ALSA fallback.
```

#### Verified Instruments & Generators

- **Yoshimi (LV2 Synthesizer):**
  - Create a **MIDI Track** (`Ctrl+Shift+N`), set **Instrument** to **Yoshimi**, and leave **Pin Mode** on **Strict-I/O**.
  - In the Mixer (`Alt+M`), enable the **In** (Input Monitoring) button so it glows orange/yellow, and route MIDI input to **Ardour > Virtual Keyboard** (`Alt+P`).
- **ACE DTMF Phone (Built-in Lua Generator):**
  - Built-in Ardour utility plugin (`ACE DTMF Phone (by Ardour Team) [Lua]`) for generating dual-tone multi-frequency audio tones directly inside Ardour without external dependencies.
- **Plugin UI "MIDI Keyboard (audition only)":**
  - Sends live MIDI notes straight into that plugin window for previewing sound without recording to the timeline or requiring record-arming (ignored by non-MIDI frequency/gain utilities).

#### Adding Effects (`lsp-plugins-lv2` & Built-in ACE)

In the Mixer (`Alt+M`), right-click the empty processor slot **below** the instrument on the track strip and choose **New Plugin**:

- **Reverb:** Search `reverb` and select **ACE Reverb** (built-in algorithmic reverb, zero external files) or **LSP Impulse Reverb Stereo** (requires loading an impulse response `.wav` file).
- **Dynamics & EQ:** Filter by `LSP` to insert stereo processors such as **LSP Parametric Equalizer x16 Stereo** or **LSP Compressor Stereo**.

#### Known Diagnostics & Troubleshooting

- **`SProv @ 0x... write failed, dropped event, time 0/0`:** Caused by Ardour's built-in Lua `SinGen` generator failing state-provider synchronization over IPC. Remove any track containing `SinGen` and use Yoshimi LV2 or ACE DTMF Phone instead.
- **No Sound Despite Moving Meters:** Check that the track's **In** monitoring button is active, the track outputs route to **Master**, and `pw-link -l` shows `ardour:Master/audio_out 1` and `2` connected to your `playback_FL`/`playback_FR` sink.
- **Licensing Note:** Ardour 9, built-in ACE Lua utilities (`ACE DTMF Phone`), `lsp-plugins-lv2`, and `yoshimi` are licensed under the **GNU General Public License (GPL)** (GPLv2+/GPLv3+), permitting unrestricted use of both the software and all generated audio output.