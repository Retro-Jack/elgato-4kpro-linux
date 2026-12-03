# Elgato 4K Pro on Linux (sc0710) + desktop capture monitor

Getting the **Elgato Game Capture 4K Pro** (internal PCIe card) working on Linux
with the `sc0710` driver — video **and** HDMI audio in OBS — plus a one-command
low-latency desktop monitor (`elgato-view.sh`). Tested on CachyOS (Arch), kernel
7.3.6, late 2026.

## The card

```
05:00.0 Multimedia controller: YUAN High-Tech  [12ab:0710]
        Subsystem: Corsair Memory (Elgato)      [1cfa:0012]   <- identify by THIS
```

The silicon is a YUAN `sc0710`; the Elgato product is named by the **subsystem
id `1cfa:0012`** (4K Pro). Don't go by the device id — `12ab:0710` only says
"YUAN", who make the OEM chip for several brands.

> **Wrong tool:** `elgato4k-linux` is for the **USB** 4K X/4K S dongles only and
> cannot see a PCIe card. The right driver is **`sc0710`**.

## Install (Arch / CachyOS)

Driver: [Nakildias/sc0710](https://github.com/Nakildias/sc0710), AUR package
`sc0710-dkms-git`.

**Prerequisites**
- `dkms`, and kernel **headers that match your _running_ kernel**
  (`/lib/modules/$(uname -r)/build` must exist — this is the usual blocker)
- `7zip` (firmware extraction)
- On a **Clang-built kernel** (CachyOS default): `clang lld llvm` installed. The
  package's `sc0710-dkms-make.sh` wrapper handles the Clang build itself — **no
  `LLVM=1` needed**.

**Steps**
```bash
paru -S sc0710-dkms-git                       # DKMS builds against your kernel(s)
sudo bash /usr/lib/sc0710/extract-firmware.sh # 4K Pro ECP5 firmware (see below)
sudo sc0710-cli --restart                     # programs the FPGA
sc0710-cli --status ; ls -l /dev/video*       # expect /dev/video0
```

### ECP5 firmware (4K Pro specific)

The 4K Pro has a **Lattice ECP5 FPGA whose firmware is volatile** (lost on full
power-off). `extract-firmware.sh` downloads Elgato's **official 4K Pro Windows
driver** from `edge.elgato.com`, verifies a **pinned SHA-256**, and extracts
`SC0710.FWI.HEX` into `/lib/firmware/sc0710/` (plus 15 EDID profiles into
`.../sc0710/edid/`). It asks before downloading.

The driver re-programs the FPGA on **every module load**, so after the one-time
extraction, reboots just work. The pacman hook rebuilds DKMS on kernel updates.

## OBS

Video and audio come off the card as **separate devices**:

- **Video** — a *V4L2 Video Capture Device* source → `/dev/video0`.
  YUYV 4:2:2 at 1080p (uncompressed, full quality); use **NV12** for 4K.
- **Audio** — a separate **Audio Input Capture (PulseAudio)** source →
  **"Elgato 4K Pro Stereo"**.
  - The *ALSA Input Capture* plugin will **not** list the card — PipeWire already
    owns it, and raw ALSA can't grab a held device. Use the PulseAudio/PipeWire
    source instead.
  - For an always-available channel, set it as a global aux in
    **Settings → Audio → Mic/Auxiliary Audio** (behaves like Desktop Audio).
  - HDMI audio only flows **while video is being captured** (4K Pro default).
    Force always-on with `sudo sc0710-cli --keep-audio-alive`.

## Desktop monitor — `elgato-view.sh`

A standalone low-latency "view + hear" window, independent of OBS (the sc0710
driver is **multi-client**, so both can run at once):

```bash
./elgato-view.sh                 # fullscreen, /dev/video0, audio to default output
FS_SCREEN=1 ./elgato-view.sh     # pin fullscreen to monitor 1 (multi-monitor)
```

- **Video:** `mpv`, low-latency profile, no buffering, **fullscreen** by default.
  `FS_SCREEN=N` pins it to a specific monitor. In the window: `f` toggles
  fullscreen/windowed, `q`/Esc quits.
- **Audio:** a temporary PipeWire loopback from the card to your default output,
  torn down automatically when you close the window (via the script's `trap`).

If mpv complains about the capture format, add the exact mode to the
`--demuxer-lavf-o` line, e.g. `video_size=1920x1080,framerate=60`.

### Run it from an icon

`elgato-4kpro-monitor.desktop` is a terminal launcher. Install it:

```bash
cp elgato-4kpro-monitor.desktop ~/.local/share/applications/            # app menu
cp elgato-4kpro-monitor.desktop ~/Desktop/ && chmod +x ~/Desktop/elgato-4kpro-monitor.desktop
```

A clean quit (`q`/Esc) closes the terminal immediately; on **error** the script
**pauses** ("Press Enter to close…") so you can read the message — handy when
launched from an icon. (KDE may ask to trust the desktop file on first run.)

## Gotchas

- **Don't change capture resolution while a capture app is attached** — the
  historical kernel-panic path on this chip. Stop the source first.
- **Force a mode** (if a source won't output what you want) with the module
  param: `options sc0710 edid=1440p` (or `4k240`, …) in `/etc/modprobe.d/`.
- Identify the card by its **subsystem id**, not the device id.

## Manage

```bash
sc0710-cli --status     # module, card, signal, ECP5 firmware state
sc0710-cli --restart    # full reload + reprogram FPGA
sc0710-cli --help
```
