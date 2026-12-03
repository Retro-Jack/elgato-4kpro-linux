#!/usr/bin/env bash
# elgato-view.sh — low-latency view + hear the Elgato 4K Pro capture on the desktop.
#   Video: mpv on /dev/video0 (sc0710 is multi-client, so it coexists with OBS).
#   Audio: a temporary PipeWire loopback from the card -> your default output,
#          torn down automatically when you close the window.
#   Built to run from a desktop icon: on error it PAUSES so you can read the
#   message before the terminal closes; a clean quit (q/Esc) closes straight away.
#
#   ./elgato-view.sh                 # fullscreen, /dev/video0, audio to default output
#   ./elgato-view.sh /dev/video1
#   FS_SCREEN=1 ./elgato-view.sh     # pin fullscreen to monitor 1 (multi-monitor)
# In the window: f = toggle fullscreen/windowed, q/Esc = quit.
set -o pipefail

VIDEO="${1:-/dev/video0}"
FS_SCREEN="${FS_SCREEN:-}"
LOOP=""

on_exit() {
  local code=$?
  [[ -n "$LOOP" ]] && pactl unload-module "$LOOP" 2>/dev/null
  if (( code != 0 )); then
    echo
    echo "⚠  elgato-view exited with code $code — see the message above."
    read -rp "Press Enter to close… "
  fi
}
trap on_exit EXIT

# route the card's HDMI audio to your default output so you can hear it
SRC="$(pactl list short sources 2>/dev/null | awk '/05_00\.0/{print $2; exit}')"
if [[ -n "$SRC" ]]; then
  echo "routing $SRC -> your default output…"
  LOOP="$(pactl load-module module-loopback source="$SRC" latency_msec=30 2>/dev/null)" || LOOP=""
else
  echo "⚠  Elgato audio source not found — video only (driver loaded? signal present?)"
fi

# low-latency fullscreen video (audio handled by the loopback above)
mpv --title="Elgato 4K Pro — capture monitor" \
    --fullscreen ${FS_SCREEN:+--fs-screen="$FS_SCREEN"} \
    --profile=low-latency --no-cache --untimed --no-audio \
    --demuxer-lavf-o=input_format=yuyv422 \
    av://v4l2:"$VIDEO"
