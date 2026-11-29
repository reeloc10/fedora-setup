# Twitch Streaming Setup

## Official Documentation & Ingest Servers

* [Official Ingest Recommendation Page](https://help.twitch.tv/s/twitch-ingest-recommendation)

## Video Constraints

* **Supported resolution:** `720p` only (`1280x720`)
- **OBS CPU usage:** Minimize OBS window to save CPU/GPU (~30% CPU); restore or open GNOME Overview (`Super` or custom shortcut like `F2`) to glance at windows.

## OBS Setup and Workarounds

* **Recovering from OBS echo:** Run `systemctl --user restart wireplumber pipewire pipewire-pulse` while OBS is closed.
