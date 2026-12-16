#!/usr/bin/env bash
# Type a password (or, with --user, a username) from rbw into the focused window.
# Works in any wlroots-style compositor; used by scroll and niri. Port of ~/.config/sway/wofibw.sh.

set -e
set -o pipefail

if [ "${1}" = "--user" ]
then
    dmenu_prompt="Type username for"
else
    dmenu_prompt="Type password for"
fi

# in case rbw has to ask for a passphrase, do this before focus of fuzzel and rbw compete
options="$(rbw list --fields name,user,folder)"

# fuzzel can't hide the tab-separated fields, so show a readable version and map back by index.
index="$(echo -e "${options}" | sed 's/\t*$//; s/\t/   /g' | fuzzel --dmenu --index -p "${dmenu_prompt}: ")"
output="$(echo -e "${options}" | sed -n "$((index + 1))p")"

name="$(echo "${output}" | cut -f 1)"
user="$(echo "${output}" | cut -f 2)"
folder="$(echo "${output}" | cut -f 3)"

if [ -z "${name}" ]
then
    exit 1
fi

if [ "${1}" = "--user" ]
then
    echo "${user}"
else

    cmd=(get)

    if [ -n "${folder}" ]
    then
        cmd+=(--folder "${folder}")
    fi

    cmd+=("${name}")

    if [ -n "$user" ]
    then
        cmd+=("${user}")
    fi

    rbw "${cmd[@]}"

fi | { read -r pass; printf %s "$pass"; } | wtype -s 150 -
