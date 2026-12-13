#!/usr/bin/env bash
# fuzzel-based window/workspace switching, mirroring the sway quickswitch bindings.
set -uo pipefail

here=$(dirname "$(readlink -f "$0")")

# jq function: a workspace's name, or its number as in waybar and Mod+<n>, which skip "term".
label='def ws_label($all): . as $w | .name // (.idx
    - ([$all[] | select(.name == "term" and .output == $w.output and .idx < $w.idx)] | length) | tostring);'

# Prints the id of the chosen window. Entries show the app icon, the title and the workspace,
# most recently used first; the id is looked up by position, so it never has to be displayed.
pick_window() {
    local windows index
    windows=$(jq -n --argjson w "$(niri msg --json windows)" --argjson ws "$(niri msg --json workspaces)" "$label"'
        ($ws | map({key: (.id | tostring), value: ws_label($ws)}) | from_entries) as $names
        | $w | sort_by(-.focus_timestamp.secs, -.focus_timestamp.nanos)
        | map({id, label: "\(.title // .app_id // "?")   · \($names[.workspace_id | tostring] // "?")",
               icon: (.app_id // "")})')
    index=$(jq -j '.[] | "\(.label | gsub("\n"; " "))\u0000icon\u001f\(.icon)\n"' <<<"$windows" \
        | fuzzel --dmenu --index -p "$1: ") || return
    jq -r --argjson i "$index" '.[$i].id' <<<"$windows"
}

# Prints the name or niri index of the chosen workspace, usable as a reference in niri actions.
pick_workspace() {
    local workspaces index
    workspaces=$(niri msg --json workspaces | jq 'sort_by(.output, .idx)')
    index=$(jq -r "$label"'. as $all | .[] | ws_label($all)' <<<"$workspaces" \
        | fuzzel --dmenu --index -p "$1: ") || return
    [ "$index" -ge 0 ] 2>/dev/null || return
    jq -r --argjson i "$index" '.[$i] | .name // (.idx | tostring)' <<<"$workspaces"
}

case "${1:-}" in
    focus-window)
        id=$(pick_window 'Focus window')
        [ -n "$id" ] && niri msg action focus-window --id "$id"
        ;;
    pull-window)
        id=$(pick_window 'Move window to the current workspace')
        [ -n "$id" ] && "$here/scratchpad.sh" pull "$id"
        ;;
    focus-workspace)
        ws=$(pick_workspace 'Focus workspace')
        [ -n "$ws" ] && niri msg action focus-workspace "$ws"
        ;;
    move-to-workspace)
        ws=$(pick_workspace 'Move the current window to workspace')
        [ -n "$ws" ] && niri msg action move-window-to-workspace "$ws"
        ;;
    new-workspace)
        name=$(fuzzel --dmenu --prompt-only 'New workspace: ')
        [ -z "$name" ] && exit 0
        if niri msg --json workspaces | jq -e --arg n "$name" 'any(.[]; .name == $n)' >/dev/null; then
            niri msg action focus-workspace "$name"
        else
            # An index past the end refers to the empty workspace at the bottom.
            niri msg action focus-workspace 255
            niri msg action set-workspace-name "$name"
        fi
        ;;
    rename-workspace)
        name=$(fuzzel --dmenu --prompt-only 'Rename workspace: ')
        if [ -n "$name" ]; then
            niri msg action set-workspace-name "$name"
        else
            niri msg action unset-workspace-name
        fi
        ;;
    urgent)
        id=$(niri msg --json windows | jq -r '[.[] | select(.is_urgent)] | first | .id // empty')
        [ -n "$id" ] && niri msg action focus-window --id "$id"
        ;;
    *)
        echo "usage: $0 focus-window|pull-window|focus-workspace|move-to-workspace|new-workspace|rename-workspace|urgent" >&2
        exit 2
        ;;
esac
