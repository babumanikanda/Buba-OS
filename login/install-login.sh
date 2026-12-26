#!/usr/bin/env bash
# Install the matching login screen. Only for SDDM; other login screens are left alone.
set -euo pipefail
ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)
command -v sddm >/dev/null || { echo "This laptop does not use SDDM, so there is nothing to theme. Your login screen stays as it is."; exit 0; }
draft=$(mktemp -d)
cp "$ROOT"/login/sddm/* "$draft/"
cp "$("$ROOT/bin/buba" wallpaper-path)" "$draft/background.png"
sed -i "s|^name=.*|name=$("$ROOT/bin/buba" name)|" "$draft/theme.conf"
printf '[Theme]\nCurrent=buba\n' >"$draft/buba.conf"
ask() {
    local reason=$1 a
    shift
    printf '\nReason:  %s\nCommand: sudo %s\nRun it? [y/N] ' "$reason" "$*"
    read -r a </dev/tty || a=n
    [[ $a =~ ^[Yy]$ ]] || { echo "Stopped. Nothing more was changed."; exit 1; }
    sudo "$@"
}
ask "copy the login theme" install -Dm644 -t /usr/share/sddm/themes/buba "$draft"/{Main.qml,metadata.desktop,theme.conf,background.png}
echo
echo "Test it now, before it is switched on:"
echo "  sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/buba"
ask "use the theme from the next login on" install -Dm644 "$draft/buba.conf" /etc/sddm.conf.d/buba.conf
echo "Done. To go back from a text console (Ctrl+Alt+F3): sudo rm /etc/sddm.conf.d/buba.conf"
