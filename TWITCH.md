# Twitch Streaming Setup

## Official Documentation & Ingest Servers

- [Official Ingest Recommendation Page](https://help.twitch.tv/s/twitch-ingest-recommendation)

## Video Constraints

- **Supported resolution:** `720p` only (`1280x720`)

## OBS Setup and Workarounds

### Recovering from OBS echo

While OBS is closed:

```bash
systemctl --user restart wireplumber pipewire pipewire-pulse
```

### OBS CPU usage

- Minimize OBS window to save CPU/GPU (~30% CPU)
- Restore or open GNOME Overview (`Super` or custom shortcut like `F2`) to glance at windows

### Audio Isolation & Multi-Track Routing (PipeWire + OBS)

#### 1. Isolate Desktop Audio (Per-Application Capture)

Disable global Desktop Audio capture so browser tutorials, system notifications, or `pw-play` checks stay private in your headphones:

1. Open **File > Settings > Audio**, set **Desktop Audio** and **Desktop Audio 2** to **Disabled**, and click **Apply**.
2. In the **Sources** dock, click **+** and add **Application Audio Capture (PipeWire)** for each application viewers should hear (e.g., `Ardour` / `ardour9`).
3. In the source properties, set **Match Priority** to **Match title, otherwise find window of same class/executable** so OBS reconnects automatically across sessions.

#### 2. Multi-Track Matrix (`Edit > Advanced Audio Properties`)

Configure up to 6 independent stereo audio tracks to separate live stream audio and the saved Twitch VOD track (leave **Audio Monitoring** set to **Monitor Off** for captured apps to prevent echo):

| Track | Purpose | Checked Sources |
| :--- | :--- | :--- |
| **Track 1** | Live Stream Mix | `Mic/Aux` + `Ardour Audio` (and any live-safe sources) |
| **Track 2** | Twitch VOD Track | `Mic/Aux` + `Ardour Audio` (exclude audio stripped from VODs) |

#### 3. Output & VOD Binding (`File > Settings > Output`)

Set **Output Mode** to **Advanced**:

- **Streaming tab:** Set **Audio Track** to **1**. Enable **Twitch VOD Track** and set it to **2**.
