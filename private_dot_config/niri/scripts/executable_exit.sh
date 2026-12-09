#!/usr/bin/env bash
# niri port of ~/.config/sway/exit.sh.
close_windows() {
    for id in $(niri msg --json windows | jq -r '.[].id'); do
        niri msg action close-window --id "$id"
    done
    sleep 2
}

op=$(printf "Shutdown\nReboot\nSuspend\nExit niri" | fuzzel --dmenu --minimal-lines -p "Power: ")
case "$op" in
    Shutdown) close_windows; systemctl poweroff ;;
    Reboot) close_windows; systemctl reboot ;;
    Suspend) systemctl suspend ;;
    "Exit niri") niri msg action quit --skip-confirmation ;;
esac
