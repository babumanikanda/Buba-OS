#!/usr/bin/env bash
# Undo install.sh: put the backed-up configs back and list what is left for you to remove.
# Packages, settings and backups stay. This script deletes nothing by itself.
set -euo pipefail
ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    echo "Log out of this session first, then run me from your other desktop or a text console."
    exit 1
fi
"$ROOT/bin/buba" restore

left=()
[ ! -e /usr/share/wayland-sessions/buba.desktop ] || left+=("sudo rm /usr/share/wayland-sessions/buba.desktop      # login screen entry")
[ ! -e /etc/sddm.conf.d/buba.conf ] || left+=("sudo rm /etc/sddm.conf.d/buba.conf                      # back to the old login theme")
[ ! -d /usr/share/sddm/themes/buba ] || left+=("sudo rm -r /usr/share/sddm/themes/buba                   # login theme files")
[ ! -d /usr/share/plymouth/themes/buba ] || left+=("sudo plymouth-set-default-theme -R THEME               # pick another boot splash first, then remove /usr/share/plymouth/themes/buba")
if [ ${#left[@]} -gt 0 ]; then
    echo
    echo "These system files are left. Remove them yourself with:"
    printf '  %s\n' "${left[@]}"
fi
echo
echo "Done. Settings, to-do list and backups are still in ~/.config/buba and ~/.local/share/buba."
