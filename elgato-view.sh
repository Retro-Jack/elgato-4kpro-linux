#!/usr/bin/env bash
# elgato-view.sh — low-latency view + hear the Elgato 4K Pro capture on the desktop.
#   Video: mpv on /dev/video0 (sc0710 is multi-client, so it coexists with OBS).
#   Audio: a temporary PipeWire loopback from the card -> your default output,
#          torn down automatically when you close the window.
#
#   ./elgato-view.sh            # /dev/video0, default output
#   ./elgato-view.sh /dev/video1
set -eo pipefail
VIDEO="${1:-/dev/video0}"

# find the Elgato audio source (PipeWire), by its PCI address
SRC="$(pactl list short sources 2>/dev/null | awk '/05_00\.0/{print $2; exit}')"

LOOP=""
if [[ -n "$SRC" ]]; then
  echo "routing $SRC -> your default output…"
  LOOP="$(pactl load-module module-loopback source="$SRC" latency_msec=30 2>/dev/null || true)"
else
  echo "⚠ Elgato audio source not found — video only (is the driver loaded + signal present?)"
fi
cleanup(){ [[ -n "$LOOP" ]] && pactl unload-module "$LOOP" 2>/dev/null || true; }
trap cleanup EXIT INT TERM

# low-latency video window (audio handled by the loopback above)
mpv --title="Elgato 4K Pro — capture monitor" \
    --profile=low-latency --no-cache --untimed --no-audio \
    --demuxer-lavf-o=input_format=yuyv422 \
    av://v4l2:"$VIDEO"
