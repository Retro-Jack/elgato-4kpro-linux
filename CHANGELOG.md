# Changelog

## v1.2.0 — 04/12/2026

- Added `elgato-4kpro-monitor.desktop` — a launcher so it runs from a desktop/menu icon.
- `elgato-view.sh` now **pauses on error** (non-zero exit) so the message is
  readable when launched from an icon; a clean quit still closes immediately.

## v1.1.0 — 04/12/2026

- `elgato-view.sh` now opens **fullscreen** by default; `FS_SCREEN=N` pins it to
  a specific monitor on multi-screen setups. (`f` toggles, `q`/Esc quits.)

## v1.0.0 — 04/12/2026

Initial release.

- `elgato-view.sh` — low-latency desktop capture monitor (mpv video +
  auto-managed PipeWire audio loopback), coexists with OBS.
- README documenting the full Elgato 4K Pro / `sc0710` setup on Arch/CachyOS:
  DKMS install (incl. Clang-kernel note), ECP5 firmware extraction, OBS video +
  HDMI audio, EDID modes, and the kernel-panic-on-resolution-change caveat.
