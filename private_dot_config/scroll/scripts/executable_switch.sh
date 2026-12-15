#!/usr/bin/env bash
# fuzzel-based window/workspace switching, the scroll version of ~/.config/niri/scripts/switch.sh.
set -uo pipefail

# Quote a name for use in a scroll command. scroll keeps backslashes, so pick the quotes that fit.
quote() { if [[ $1 == *\"* ]]; then printf "'%s'" "$1"; else printf '"%s"' "$1"; fi; }

# Prints the id of the chosen window. Entries show icon, title and workspace; the id is looked up by position.
pick_window() {
    local windows index
    windows=$(scrollmsg -t get_tree | jq '
        [.. | objects | select(.type == "workspace") | .name as $ws
         | .. | objects | select((.type == "con" or .type == "floating_con") and .pid != null)
         | {id, icon: (.app_id // .window_properties.class // ""),
            label: "\(.name // .app_id // "?")   · \(if $ws == "__i3_scratch" then "scratchpad" else $ws end)"}]
        | unique_by(.id)')
    index=$(jq -j '.[] | "\(.label | gsub("\n"; " "))\u0000icon\u001f\(.icon)\n"' <<<"$windows" \
        | fuzzel --dmenu --index -p "$1: ") || return
    [ "$index" -ge 0 ] 2>/dev/null || return
    jq -r --argjson i "$index" '.[$i].id' <<<"$windows"
}

pick_workspace() {
    scrollmsg -t get_workspaces | jq -r '.[].name' | fuzzel --dmenu -p "$1: "
}

case "${1:-}" in
    focus-window)
        id=$(pick_window 'Focus window')
        [ -n "$id" ] && scrollmsg -q "[con_id=$id] focus"
        ;;
    pull-window)
        id=$(pick_window 'Move window to the current workspace')
        [ -n "$id" ] && scrollmsg -q "[con_id=$id] move container to workspace current, focus"
        ;;
    focus-workspace)
        ws=$(pick_workspace 'Focus workspace')
        [ -n "$ws" ] && scrollmsg -q "workspace $(quote "$ws")"
        ;;
    move-to-workspace)
        ws=$(pick_workspace 'Move the current window to workspace')
        [ -n "$ws" ] && scrollmsg -q "move container to workspace $(quote "$ws")"
        ;;
    new-workspace)
        ws=$(fuzzel --dmenu --prompt-only 'New workspace: ')
        [ -n "$ws" ] && scrollmsg -q "workspace $(quote "$ws")"
        ;;
    rename-workspace)
        ws=$(fuzzel --dmenu --prompt-only 'Rename workspace: ')
        [ -n "$ws" ] && scrollmsg -q "rename workspace to $(quote "$ws")"
        ;;
    *)
        echo "usage: $0 focus-window|pull-window|focus-workspace|move-to-workspace|new-workspace|rename-workspace" >&2
        exit 2
        ;;
esac
