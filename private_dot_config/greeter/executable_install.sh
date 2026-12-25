#!/usr/bin/env bash
# Installs the greeter. Run it yourself, with sudo, after reviewing the files next to it:
#   sudo ~/.config/greeter/install.sh
# It does not enable or restart greetd.service; see the end of the output.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")")
config=$(dirname "$here")
home=$(dirname "$config")
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
command -v scroll >/dev/null || { echo "scroll is not installed (AUR: sway-scroll)" >&2; exit 1; }

# swaybg draws the plain background on the other monitors.
pacman -S --needed greetd greetd-regreet swaybg

# The greeter user cannot read $HOME, so everything is copied.
install -Dm644 "$home/Pictures/Wallpapers/nord_city_skyline.png" \
    /usr/share/backgrounds/nord_city_skyline.png
install -Dm644 "$here/scroll-greeter.conf" /etc/greetd/scroll-greeter.conf
install -Dm644 "$here/regreet.toml"        /etc/greetd/regreet.toml
install -Dm644 "$here/regreet.css"         /etc/greetd/regreet.css
# Replaces the package's session file, to set XDG_CURRENT_DESKTOP.
install -Dm644 "$here/scroll.desktop"      /usr/local/share/wayland-sessions/scroll.desktop

# PAM: the package's file plus gnome-keyring, which unlocks the login keyring at login. pacman keeps
# this file on greetd upgrades and writes its own version to /etc/pam.d/greetd.pacnew.
if [ -f /etc/pam.d/greetd ] && [ ! -e /etc/pam.d/greetd.orig ]; then
    cp /etc/pam.d/greetd /etc/pam.d/greetd.orig
fi
install -Dm644 "$here/pam-greetd" /etc/pam.d/greetd

# Machine-specific and optional: the monitor layout shared with sway and scroll, and local.conf, which
# picks the monitor for the login prompt.
install_optional() {
    if [ -f "$1" ]; then install -Dm644 "$1" "$2"; else rm -f "$2"; fi
}
install_optional "$config/sway/config.d/outputs" /etc/greetd/scroll-greeter-outputs.conf
install_optional "$here/local.conf"              /etc/greetd/scroll-greeter-local.conf

# Switch greetd over last, keeping the previous config for a rollback.
if [ -f /etc/greetd/config.toml ] && ! cmp -s "$here/config.toml" /etc/greetd/config.toml; then
    cp /etc/greetd/config.toml /etc/greetd/config.toml.bak
fi
install -Dm644 "$here/config.toml" /etc/greetd/config.toml

cat <<'MSG'

Installed; used from the next boot. If greetd is not enabled yet (disable other display managers first):
  sudo systemctl enable greetd.service
If the greeter fails, log in on another VT (Ctrl+Alt+F2) and restore the previous config:
  sudo cp /etc/greetd/config.toml.bak /etc/greetd/config.toml && sudo systemctl restart greetd
MSG
