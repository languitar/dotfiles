#!/usr/bin/env bash
# Workspace housekeeping, run for the whole session:
#  - sway-like dynamic named workspaces: niri keeps named workspaces forever, so drop the name of any
#    empty, inactive workspace that isn't declared in config.kdl. niri then removes it.
#  - when "term" changes monitor (one was plugged in or out), let waybar number the workspaces anew.
set -uo pipefail

keep='["www", "mail", "term", "__pull_target"]'

cleanup() {
    niri msg --json workspaces | jq -r --argjson keep "$keep" '
        .[] | select(.name != null and .active_window_id == null and (.is_active | not)
                     and (.name as $n | $keep | index($n) | not)) | .name' |
    while IFS= read -r name; do
        niri msg action unset-workspace-name "$name"
    done
}

cleanup
niri msg --json event-stream | while IFS= read -r event; do
    case "$event" in
        '{"Workspace'*|'{"WindowClosed'*|'{"WindowOpenedOrChanged'*) cleanup; "$(dirname "$0")/waybar.sh" update ;;
    esac
done
