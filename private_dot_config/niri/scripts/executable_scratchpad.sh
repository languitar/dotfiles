#!/usr/bin/env bash
# Window helpers for niri.
#
#   scratchpad.sh toggle <workspace> <app-id-regex> [cmd...]
#                                          go to the named workspace, starting cmd if no matching
#                                          window exists; when already there, go back to the exact
#                                          workspace and window that were focused before
#   scratchpad.sh pull <window-id>         move any window to the current workspace and focus it
set -euo pipefail

ws_json() { niri msg --json workspaces; }
win_json() { niri msg --json windows; }

pull() {
    local id=$1 name tmp=""
    name=$(ws_json | jq -r '.[] | select(.is_focused) | .name // empty')
    if [ -z "$name" ]; then
        # Workspace indices are per monitor, names are not: name the current workspace temporarily.
        name="__pull_target"
        tmp=1
        niri msg action set-workspace-name "$name"
    fi
    niri msg action move-window-to-workspace --window-id "$id" --focus false "$name"
    [ -n "$tmp" ] && niri msg action unset-workspace-name "$name"
    niri msg action focus-window --id "$id"
}

# go_back <state-file>: the file holds "<workspace-id> <window-id or ->". Ids are stable, unlike
# workspace indices, which shift when workspaces come and go.
go_back() {
    local ws="" win="" output idx
    [ -f "$1" ] && read -r ws win <"$1"
    rm -f "$1"

    # The window is still where it was: focusing it also selects its workspace and monitor.
    if [ -n "$ws" ] && win_json | jq -e --arg w "$win" --arg s "$ws" \
        'any(.[]; (.id | tostring) == $w and (.workspace_id | tostring) == $s)' >/dev/null; then
        niri msg action focus-window --id "$win"
        return
    fi

    # It was closed or moved, or the workspace was empty: go to the workspace itself.
    read -r output idx < <(ws_json | jq -r --arg s "$ws" \
        '.[] | select((.id | tostring) == $s) | "\(.output) \(.idx)"') || true
    if [ -n "${idx:-}" ]; then
        niri msg action focus-monitor "$output"
        niri msg action focus-workspace "$idx"
    else
        niri msg action focus-workspace-previous
    fi
}

case "${1:-}" in
    toggle)
        target=$2
        regex=$3
        shift 3
        state="${XDG_RUNTIME_DIR:?}/niri-return-$target"
        focused=$(ws_json | jq -c '.[] | select(.is_focused)')
        if [ "$(jq -r '.name // empty' <<<"$focused")" = "$target" ]; then
            go_back "$state"
            exit 0
        fi
        jq -r '"\(.id) \(.active_window_id // "-")"' <<<"$focused" >"$state"
        niri msg action focus-workspace "$target"
        if [ $# -gt 0 ] && ! win_json | jq -e --arg r "$regex" 'any(.[]; .app_id // "" | test($r))' >/dev/null; then
            setsid -f "$@" >/dev/null 2>&1
        fi
        ;;
    pull)
        pull "$2"
        ;;
    *)
        echo "usage: $0 toggle <workspace> <app-id-regex> [cmd...]|pull <window-id>" >&2
        exit 2
        ;;
esac
