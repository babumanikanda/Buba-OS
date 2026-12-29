#!/usr/bin/env bash
# What tests/usb.sh and tests/install.sh share. They source it after setting `work`, a folder for the files of the machine.
# shellcheck disable=SC2154,SC2034

# systemd takes extra units from the machine's SMBIOS strings, so an unchanged system runs a test inside.
unit() { printf 'type=11,value=io.systemd.credential.binary:%s=%s' "$1" "$(base64 -w0)"; }

# The code block number N of the README that belongs into Grub2Win, made into a GRUB that starts by itself: $1 is N, $2 the disk image.
grub_disk() {
    awk -v n="$1" '/^   ```$/ { if (on) { on = 0; next } on = 1; i++; next } on && i == n { sub(/^   /, ""); print }' "$(dirname "$0")/../README.md" >"$work/grub.cfg"
    grub-mkstandalone ${GRUB_EFI:+-d "$GRUB_EFI"} -O x86_64-efi -o "$work/BOOTX64.EFI" "boot/grub/grub.cfg=$work/grub.cfg"
    rm -f "$2"
    truncate -s 64M "$2"
    mkfs.vfat "$2" >/dev/null
    mmd -i "$2" ::/EFI ::/EFI/BOOT
    mcopy -i "$2" "$work/BOOTX64.EFI" ::/EFI/BOOT/
}

machine=(-machine q35 -m 4096 -smp "$(nproc)" -vga none -device virtio-vga -display none)
if [ -w /dev/kvm ]; then machine+=(-accel kvm -cpu host) slow=1; else machine+=(-accel "tcg,thread=multi" -cpu max) slow=4; fi

uefi() {   # a fresh UEFI firmware for the machine
    local dir x code vars
    for dir in "${OVMF:-/usr/share/OVMF}" /usr/share/OVMF; do for x in _4M ""; do [ ! -f "$dir/OVMF_CODE$x.fd" ] || { code=$dir/OVMF_CODE$x.fd vars=$dir/OVMF_VARS$x.fd; break 2; }; done; done
    install -m644 "$vars" "$work/vars.fd"
    machine+=(-drive "if=pflash,format=raw,readonly=on,file=$code" -drive "if=pflash,format=raw,file=$work/vars.fd")
}
