#!/usr/bin/env bash
# Install Buba OS on top of the current distro. Safe to run again.
#   ./install.sh            links, session entry, missing packages (asks before each sudo)
#   ./install.sh --no-sudo  only the parts inside your home folder
# It never touches partitions, EFI, bootloaders, Secure Boot, or the desktop you already have.
# Anything it replaces is moved to ~/.local/share/buba/backup/<date>/ first.
set -euo pipefail
: "${HOME:?HOME is not set}"

ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
BACKUP=${XDG_DATA_HOME:-$HOME/.local/share}/buba/backup/$(date +%Y-%m-%d_%H-%M-%S)
SUDO=1
[ "${1:-}" = --no-sudo ] && SUDO=0
[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not root."; exit 1; }

NEEDED="Hyprland qs hyprlock hypridle hyprsunset brightnessctl wl-copy cliphist grim slurp notify-send foot"
ARCH="hyprland quickshell hyprlock hypridle hyprsunset hyprpolkitagent xdg-desktop-portal-hyprland xdg-desktop-portal-gtk brightnessctl wl-clipboard cliphist grim slurp libnotify foot file-roller udisks2 xdg-user-dirs pipewire-pulse wireplumber networkmanager nm-connection-editor bluez upower power-profiles-daemon qt6-wayland qt6-svg qt6-imageformats inter-font noto-fonts papirus-icon-theme adw-gtk-theme"

ask_sudo() {   # ask_sudo "reason" command...
    local reason=$1 a
    shift
    [ $SUDO = 1 ] || { echo "skipped (--no-sudo): sudo $*"; return 1; }
    printf '\nReason:  %s\nCommand: sudo %s\nRun it? [y/N] ' "$reason" "$*"
    read -r a </dev/tty || a=n
    [[ $a =~ ^[Yy]$ ]] || { echo "skipped"; return 1; }
    sudo "$@"
}

missing=""
for c in $NEEDED; do command -v "$c" >/dev/null || missing+=" $c"; done
if [ -n "$missing" ]; then
    echo "Missing programs:$missing"
    if command -v pacman >/dev/null; then
        get=() absent=""
        for p in $ARCH; do
            pacman -Qq "$p" >/dev/null 2>&1 && continue
            if pacman -Si "$p" >/dev/null 2>&1; then get+=("$p"); else absent+=" $p"; fi
        done
        [ -z "$absent" ] || echo "Not in your repositories:$absent"
        # -Syu, because installing on top of old package lists breaks Arch
        [ ${#get[@]} -eq 0 ] || ask_sudo "install the programs the shell uses, with a normal system update" pacman -Syu --needed "${get[@]}" || true
    else
        echo "This installer only installs packages on Arch-based distros."
        echo "On yours, install the programs above with the distro's own package manager, then run me again."
    fi
    for c in Hyprland qs; do
        command -v "$c" >/dev/null || { echo "Stopping: $c is still missing. Nothing in your home folder was changed."; exit 1; }
    done
fi

at_least() { [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n1)" = "$2" ]; }
version() { "$1" --version | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1; }
v=$(version Hyprland)
at_least "$v" 0.55 || { echo "Hyprland $v is too old: 0.55 or later is needed for the Lua config."; exit 1; }
v=$(version qs)
at_least "$v" 0.3 || { echo "Quickshell $v is too old: 0.3 or later is needed."; exit 1; }

link() {   # link <path in the repo> <path under $HOME>
    local src=$ROOT/$1 dst=$HOME/$2 kind=added
    [ "$(readlink "$dst" 2>/dev/null || true)" = "$src" ] && return 0
    mkdir -p "$BACKUP/files" "$(dirname "$dst")"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mkdir -p "$(dirname "$BACKUP/files/$2")"
        mv "$dst" "$BACKUP/files/$2"
        kind=replaced
    fi
    ln -s "$src" "$dst"
    echo "$kind $2" >>"$BACKUP/manifest"
    echo "$kind  ~/$2"
}
cfg=${CONFIG#"$HOME"/}
link hypr "$cfg/buba/hypr"
link shell "$cfg/buba/shell"
for f in "$ROOT"/bin/*; do link "bin/$(basename "$f")" ".local/bin/$(basename "$f")"; done
data=${XDG_DATA_HOME:-$HOME/.local/share}
data=${data#"$HOME"/}
for f in "$ROOT"/session/apps/*; do link "session/apps/$(basename "$f")" "$data/applications/$(basename "$f")"; done
for f in "$ROOT"/shell/assets/apps/*; do link "shell/assets/apps/$(basename "$f")" "$data/icons/hicolor/scalable/apps/$(basename "$f")"; done
for f in "$ROOT"/systemd/*; do link "systemd/$(basename "$f")" "$cfg/systemd/user/$(basename "$f")"; done
[ -f "$CONFIG/buba/config.json" ] || cp "$ROOT/config/config.json" "$CONFIG/buba/config.json"
systemctl --user daemon-reload || true

NAME=$("$HOME/.local/bin/buba" name)
entry=/usr/share/wayland-sessions/buba.desktop
draft=${XDG_RUNTIME_DIR:-/tmp}/buba.desktop
sed "s|@NAME@|$NAME|" "$ROOT/session/buba.desktop" >"$draft"
if ! cmp -s "$draft" "$entry"; then
    ask_sudo "add \"$NAME\" as an extra choice on the login screen; your current desktop stays the default" \
        install -Dm644 "$draft" "$entry" || echo "Without this, start it from a text console (Ctrl+Alt+F3) with: buba session"
fi

echo
echo "Done. Log out and choose \"$NAME\" in the login screen's session list."
[ -f "/var/cache/hyprpm/$(id -un)/hyprland-plugins/hyprbars.so" ] || echo "For title bars with buttons, run once inside the session: hyprpm add https://github.com/hyprwm/hyprland-plugins && hyprpm enable hyprbars"
echo "Way back: Super+Shift+E leaves, and 'buba restore' undoes the links."
command -v sddm >/dev/null && echo "Optional, later: login/install-login.sh adds the matching login screen."
exit 0
