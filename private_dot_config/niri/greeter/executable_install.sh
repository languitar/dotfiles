#!/usr/bin/env bash
# Installs the greeter. Run it yourself, with sudo, after reviewing the files next to it:
#   sudo ~/.config/niri/greeter/install.sh
# It does not enable greetd or disable emptty; see the end of the output.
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

niri validate -c /etc/greetd/niri-greeter.kdl

cat <<'MSG'

Installed. To switch over (keep emptty installed as a fallback):
  sudo systemctl disable emptty.service
  sudo systemctl enable greetd.service
  reboot
To go back from a TTY:
  sudo systemctl disable greetd.service && sudo systemctl enable emptty.service
MSG
