#!/usr/bin/env bash
# Mod+<n> and Mod+Ctrl+<n>: go to, or move the column to, the nth workspace on the focused monitor as
# numbered in waybar. On the monitor that holds "term" (always first there), niri's index is one
# higher, because term is not counted.
#
#   workspace.sh focus|move <n>
set -euo pipefail

n=$2
if niri msg --json workspaces | jq -e '
    (.[] | select(.is_focused) | .output) as $o | any(.[]; .name == "term" and .output == $o)' >/dev/null; then
    n=$((n + 1))
fi

case "$1" in
    focus) niri msg action focus-workspace "$n" ;;
    move) niri msg action move-column-to-workspace "$n" ;;
    *) echo "usage: $0 focus|move <n>" >&2; exit 2 ;;
esac
