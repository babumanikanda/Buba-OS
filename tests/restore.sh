#!/usr/bin/env bash
# Install and restore in a throwaway home folder, with stand-ins for the desktop programs.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
mkdir -p "$work/fake" "$work/home/.config/systemd/user" "$work/run"
for c in hyprlock hypridle hyprsunset brightnessctl wl-copy cliphist grim slurp notify-send foot systemctl gsettings; do printf '#!/bin/sh\n' >"$work/fake/$c"; done
printf '#!/bin/sh\necho Hyprland 0.57.2\n' >"$work/fake/Hyprland"
printf '#!/bin/sh\necho Quickshell 0.3.2\n' >"$work/fake/qs"
chmod +x "$work"/fake/*
echo mine >"$work/home/.config/systemd/user/buba-idle.service"
go() { env -i HOME="$work/home" XDG_RUNTIME_DIR="$work/run" PATH="$work/fake:/usr/bin:/bin" "$@"; }
if [ "$(id -u)" -eq 0 ]; then echo "restore test skipped: install.sh refuses root"; exit 0; fi
go "$ROOT/install.sh" --no-sudo >/dev/null
[ -L "$work/home/.config/systemd/user/buba-idle.service" ] && [ -x "$work/home/.local/bin/buba" ]
[ -f "$work/home/.local/share/applications/buba.files.desktop" ] && [ -f "$work/home/.local/share/icons/hicolor/scalable/apps/buba.files.svg" ] && [ -x "$work/home/.local/bin/buba-fs" ]
before=$(find "$work/home/.local/share/buba/backup" -name manifest | wc -l)
go "$ROOT/install.sh" --no-sudo >/dev/null
[ "$before" = "$(find "$work/home/.local/share/buba/backup" -name manifest | wc -l)" ]   # second run changes nothing
go "$ROOT/bin/buba" restore >/dev/null
[ "$(cat "$work/home/.config/systemd/user/buba-idle.service")" = mine ] && [ ! -L "$work/home/.config/systemd/user/buba-idle.service" ]
[ ! -e "$work/home/.local/bin/buba" ] && [ ! -e "$work/home/.config/buba/hypr" ] && [ ! -e "$work/home/.local/share/applications/buba.files.desktop" ]
echo "install and restore ok"
