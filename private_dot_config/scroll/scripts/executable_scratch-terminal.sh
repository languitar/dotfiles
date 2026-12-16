#!/usr/bin/env bash
# Show or hide the floating terminal in the scratchpad; start it first if it isn't running.
# It is sized when shown, because foot resets a size set by a window rule and monitors differ.
window='[app_id="^floating-terminal$"]'

# Prints "shown" or "hidden", or nothing if there is no such window.
state() {
    scrollmsg -t get_tree | jq -r '
        [.. | objects | select(.type == "workspace") | .name as $ws
         | .. | objects | select(.app_id? == "floating-terminal")
         | if $ws == "__i3_scratch" then "hidden" else "shown" end] | first // empty'
}

toggle() {
    local before
    before=$(state)
    [ -n "$before" ] || return 1
    scrollmsg -q "$window scratchpad show"
    # Also true if it was visible on another workspace and has only been brought here.
    if [ "$(state)" = shown ]; then
        scrollmsg -q "$window resize set width 95 ppt height 90 ppt, move position center"
    fi
}

toggle && exit
# With dpi-aware=yes the font changes between monitors, and by default foot then resizes the window to fit
# its rows and columns, undoing the size set above. keep-grid=no alone is not enough.
setsid -f foot --app-id=floating-terminal -o resize-keep-grid=no -o resize-by-cells=no >/dev/null 2>&1
# The window rule puts it into the scratchpad as soon as it opens.
for _ in {1..40}; do
    sleep 0.05
    if [ "$(state)" = hidden ]; then
        toggle
        exit
    fi
done
