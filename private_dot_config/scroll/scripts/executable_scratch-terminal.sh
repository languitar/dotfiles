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

fit() {
    scrollmsg -q "$window resize set width 95 ppt height 90 ppt, move position center"
}

toggle() {
    local before
    before=$(state)
    [ -n "$before" ] || return 1
    scrollmsg -q "$window scratchpad show"
    # Also true if it was visible on another workspace and has only been brought here.
    if [ "$(state)" = shown ]; then
        fit
        # With dpi-aware=yes the font changes between monitors with different DPI, and foot then resizes
        # the window itself, possibly several times during the animation. Correct that until it settles.
        for _ in {1..6}; do
            sleep 0.15
            [ "$(state)" = shown ] || break
            fit
        done
    fi
}

toggle && exit
# resize-by-cells=no: fill the size set above exactly instead of rounding it to whole characters.
setsid -f foot --app-id=floating-terminal -o resize-by-cells=no >/dev/null 2>&1
# The window rule puts it into the scratchpad as soon as it opens.
for _ in {1..40}; do
    sleep 0.05
    if [ "$(state)" = hidden ]; then
        toggle
        exit
    fi
done
