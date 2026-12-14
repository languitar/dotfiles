#!/usr/bin/env bash
# Installs the greeter. Run it yourself, with sudo, after reviewing the files next to it:
#   sudo ~/.config/niri/greeter/install.sh
# It does not enable greetd.service; see the end of the output.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")")
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }

pacman -S --needed greetd greetd-regreet

install -Dm644 /home/languitar/Pictures/Wallpapers/nord_city_skyline.png \
    /usr/share/backgrounds/nord_city_skyline.png
if [ -f /etc/greetd/config.toml ] && [ ! -e /etc/greetd/config.toml.orig ]; then
    cp /etc/greetd/config.toml /etc/greetd/config.toml.orig
fi
install -Dm644 "$here/config.toml"        /etc/greetd/config.toml
install -Dm644 "$here/niri-greeter.kdl"   /etc/greetd/niri-greeter.kdl
install -Dm644 "$here/regreet.toml"       /etc/greetd/regreet.toml
install -Dm644 "$here/regreet.css"        /etc/greetd/regreet.css

# The monitor layout is machine-specific: copy the session's outputs.kdl (the output with
# focus-at-startup is where the login prompt appears). The greeter user cannot read $HOME.
if [ -f "$here/../outputs.kdl" ]; then
    install -Dm644 "$here/../outputs.kdl" /etc/greetd/niri-greeter-outputs.kdl
else
    rm -f /etc/greetd/niri-greeter-outputs.kdl
fi

niri validate -c /etc/greetd/niri-greeter.kdl

cat <<'MSG'

Installed. To use it, enable greetd (and disable any other display manager):
  sudo systemctl enable greetd.service
MSG
