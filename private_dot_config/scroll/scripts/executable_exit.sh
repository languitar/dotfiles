#!/usr/bin/env bash
# scroll version of ~/.config/niri/scripts/exit.sh.
close_windows() {
    scrollmsg -q kill all
    sleep 2
}

op=$(printf "Shutdown\nReboot\nSuspend\nExit scroll" | fuzzel --dmenu --minimal-lines -p "Power: ")
case "$op" in
    Shutdown) close_windows; systemctl poweroff ;;
    Reboot) close_windows; systemctl reboot ;;
    Suspend) systemctl suspend ;;
    "Exit scroll") scrollmsg exit ;;
esac
