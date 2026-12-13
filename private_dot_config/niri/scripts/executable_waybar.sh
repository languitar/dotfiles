#!/usr/bin/env bash
# Starts waybar for niri. The bars number the workspaces like Mod+<n> (scripts/workspace.sh): on the
# monitor that holds "term" (shown as >_), the count starts after it, elsewhere at niri's index. waybar
# can only map niri's index to a label for all monitors at once, so this writes a config with one bar
# for term's monitor and one for the others, both based on ~/.config/waybar/config-niri.jsonc.
#
#   waybar.sh          write the config and start waybar
#   waybar.sh update   rewrite the config and reload waybar if term changed monitor
set -euo pipefail

conf="${XDG_RUNTIME_DIR:?}/waybar-niri.json"

write() {
    local out
    out=$(niri msg --json workspaces | jq -r '.[] | select(.name == "term") | .output')
    jq -n --arg base "$HOME/.config/waybar/config-niri.jsonc" --arg out "$out" '
        {include: [$base]} as $bar
        | if $out == "" then [$bar] else [
            # The other monitors keep the numbering from config-niri.jsonc.
            $bar + {output: ["!" + $out, "*"]},
            # Each icon opens a <span> around the name that "format" closes; for term it hides the name.
            $bar + {output: $out, "niri/workspaces": {
                format: "{icon} {name}</span>",
                "format-icons": ({term: "<span size=\"1\" alpha=\"1\">", default: "<span>"}
                    + ([range(2; 22)] | map({key: tostring, value: "\(. - 1)<span>"}) | from_entries))
            }}
        ] end' >"$conf.tmp"
    mv "$conf.tmp" "$conf"
}

case "${1:-}" in
    update)
        old=$(cat "$conf" 2>/dev/null || true)
        write
        [ "$old" != "$(cat "$conf")" ] && pkill -USR2 -x waybar
        exit 0
        ;;
    "")
        write
        exec waybar -c "$conf" -s "$HOME/.config/waybar/style-niri.css"
        ;;
    *)
        echo "usage: $0 [update]" >&2
        exit 2
        ;;
esac
