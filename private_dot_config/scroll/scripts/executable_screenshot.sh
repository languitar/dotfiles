#!/usr/bin/env bash
# scroll version of ~/.config/niri/scripts/screenshot.sh (grim + satty).
prompt="screenshot: "
[ "${1:-}" = "--delay" ] && prompt="screenshot (5s delay): "

ACTION=$(printf 'Everything\nCurrent screen\nRegion\n' | fuzzel --dmenu --minimal-lines -p "${prompt}") || exit

if [ "$ACTION" = "Region" ]; then
    geometry=$(slurp) || exit
fi

[ "${1:-}" = "--delay" ] && sleep 5

mkdir -p ~/Pictures/Screenshots && cd ~/Pictures/Screenshots || exit
filename="$(date --iso-8601=seconds).png"

case "$ACTION" in
    Everything) grim -t ppm - ;;
    "Current screen") grim -o "$(scrollmsg -t get_outputs | jq -r '.[] | select(.focused) | .name')" -t ppm - ;;
    Region) grim -g "$geometry" -t ppm - ;;
    *) exit ;;
esac | satty --resize smart --filename - --output-filename "${filename}"
