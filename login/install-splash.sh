#!/usr/bin/env bash
# Install the boot splash. This is the riskiest step of the project, so it is separate and explains itself.
set -euo pipefail
ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)
command -v plymouth-set-default-theme >/dev/null || { echo "Plymouth is not installed. The splash needs it; nothing was changed."; exit 1; }
cat <<'T'
What this does
  The splash is shown before the disk is mounted, so it lives inside the initramfs: the small
  start-up image that the bootloader loads. Changing the theme rebuilds that image.
Risk
  If the rebuild fails or the disk is full, Linux may not start until it is repaired from the
  fallback entry or a live USB stick. Windows and the Grub2Win menu are not affected.
T
where=$(findmnt -n -o FSTYPE --target /boot || true)
if [ "$where" = vfat ]; then
    echo
    echo "Stopping: on this laptop /boot is on the EFI partition, and the rebuild would write there."
    echo "That breaks safety rule 1, so I will not do it."
    exit 1
fi
free=$(df --output=avail -m /boot | tail -n1 | tr -d ' ')
[ "$free" -ge 300 ] || { echo "Stopping: only $free MB free on /boot, 300 MB needed for a safe rebuild."; exit 1; }
old=$(plymouth-set-default-theme)
draft=$(mktemp -d)
cp "$ROOT"/login/plymouth/* "$draft/"
sed -i "s|@NAME@|$("$ROOT/bin/buba" name)|" "$draft/buba.script"
ask() {
    local reason=$1 a
    shift
    printf '\nReason:  %s\nCommand: sudo %s\nRun it? [y/N] ' "$reason" "$*"
    read -r a </dev/tty || a=n
    [[ $a =~ ^[Yy]$ ]] || { echo "Stopped. Nothing more was changed."; exit 1; }
    sudo "$@"
}
ask "copy the splash theme" install -Dm644 -t /usr/share/plymouth/themes/buba "$draft"/*
ask "choose it and rebuild the initramfs" plymouth-set-default-theme -R buba
echo
echo "Done. To go back: sudo plymouth-set-default-theme -R $old"
echo "The splash only shows if the kernel options contain 'quiet splash'. This script does not edit the bootloader."
