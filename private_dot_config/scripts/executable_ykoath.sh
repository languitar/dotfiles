#!/usr/bin/env bash
# Type a YubiKey OTP code into the focused window.
# Used by scroll and niri. Port of ~/.config/sway/ykoath.sh.

set -e
set -o pipefail

account="$(ykman oath accounts list | fuzzel --dmenu -p "OTP account: ")"

ykman oath accounts code -s "${account}" | tr -d '\n' | wtype -s 150 -
