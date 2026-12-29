#!/usr/bin/env bash
# Starts an ISO as a USB stick in a virtual machine and waits for the desktop. The ISO is not changed.
#   tests/usb.sh FILE.iso WAY [uefi|bios]
# WAY is how the stick was written:
#   raw     dd, balenaEtcher, Rufus "DD image"
#   copied  Rufus "ISO image", the mode it recommends: one FAT32 partition with the files
#   other   the same with another name on the stick, as when somebody copies the files by hand
#   windows no stick: the ISO lies on an NTFS drive, and GRUB starts it with the code from the README, as Grub2Win does
#   ventoy  a data partition that holds the ISO as a file, next to another ISO, started through its GRUB code
# Needs qemu, OVMF, xorriso, mtools, dosfstools and util-linux; for "windows" also ntfs-3g and grub-mkstandalone. Uses KVM when it can, and is slow without it.
set -euo pipefail
iso=$(realpath "${1:?which ISO}") way=${2:?raw, copied, other, ventoy or windows} firmware=${3:-uefi}
work=${BUBA_TEST_DIR:-}
if [ -n "$work" ]; then mkdir -p "$work"; else work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; fi     # the stick is as big as the ISO
stick=$work/stick.img
export MTOOLS_SKIP_CHECK=1
# shellcheck source=tests/vm.sh
. "$(dirname "$0")/vm.sh"

partition() {   # partition LABEL MEGABYTES: one FAT32 partition, starting at 1 MB
    rm -f "$stick"
    truncate -s "$2M" "$stick"
    printf 'label: dos\n2048,,c,*\n' | sfdisk -q "$stick"
    mkfs.vfat -F32 -n "$1" --offset 2048 "$stick" $((($2 - 1) * 1024)) >/dev/null
}
size=$(($(stat -c %s "$iso") / 1048576))
case $way in
    raw) stick=$iso ;;
    copied | other)
        rm -rf "$work/files"
        xorriso -osirrox on -indev "$iso" -extract / "$work/files" >/dev/null 2>&1
        chmod -R u+w "$work/files"
        if [ "$way" = copied ]; then partition BUBA_OS $((size + 300)); else partition MY_STICK $((size + 300)); fi
        (cd "$work/files" && mcopy -s -Q -i "$stick@@1M" ./* ::/)
        ;;
    ventoy)
        partition VENTOY $((size + 300))
        mmd -i "$stick@@1M" ::/isos ::/EFI ::/EFI/BOOT
        mcopy -Q -i "$stick@@1M" "$iso" "::/isos/Buba OS (1).iso"
        # An older Buba OS on the same stick must not be taken for this one: same label, no list of systems.
        head -c 34816 "$iso" >"$work/old.iso"
        mcopy -i "$stick@@1M" "$work/old.iso" ::/isos/A-old.iso
        # Ventoy gives the ISO to the firmware as a disk of its own and starts the ISO's own GRUB. The same thing here:
        # a second, internal disk holds the start files only, so the system must find the ISO on the stick by itself.
        ;;
    windows)
        truncate -s "$((size + 200))M" "$work/part.img"
        mkfs.ntfs -Q -F -L Data "$work/part.img" >/dev/null 2>&1
        ntfscp "$work/part.img" "$iso" buba-os-x86_64.iso >/dev/null
        truncate -s "$((size + 202))M" "$stick"
        printf 'label: dos\n2048,%d,7\n' $(((size + 200) * 2048)) | sfdisk -q "$stick"
        dd if="$work/part.img" of="$stick" bs=1M seek=1 conv=notrunc,sparse status=none
        rm "$work/part.img"
        grub_disk 1 "$work/start.iso"      # the code block of "No USB stick"
        ;;
    *) echo "unknown way: $way"; exit 1 ;;
esac

# One extra unit reports the desktop on the serial port.
report=$(unit systemd.extra-unit.buba-test.service <<'U'
[Service]
Type=oneshot
TTYPath=/dev/ttyS0
StandardOutput=tty
StandardError=tty
Environment=PATH=/run/current-system/sw/bin
ExecStart=/run/current-system/sw/bin/bash -c 'until systemctl --user -M buba@ is-active -q buba-shell.service && [ -n "$(pgrep -f shell/shell.qml || pgrep quickshell)" ]; do sleep 2; done; sleep 5; systemctl --user -M buba@ is-active -q buba-shell.service && echo "BUBA-TEST desktop is up, image on $(findmnt -no SOURCE,FSTYPE /iso)"; systemctl poweroff'
U
)
pull=$(unit systemd.unit-dropin.multi-user.target <<<$'[Unit]\nWants=buba-test.service')

machine+=(-nic none)
limit=${BUBA_TEST_SECONDS:-$((240 * slow))}
[ "$firmware" != uefi ] || uefi
stickdevice=usb-storage,drive=stick,removable=on,bootindex=2
[ "$way" != windows ] || stickdevice=virtio-blk-pci,drive=stick,bootindex=2
if [ "$way" = ventoy ]; then
    rm -f "$work/start.iso"
    xorriso -indev "$iso" -outdev "$work/start.iso" -volid VENTOY_DISK -boot_image any replay -rm /nix-store.squashfs -- >/dev/null 2>&1
fi
if [ -f "$work/start.iso" ]; then
    machine+=(-drive "if=none,id=start,format=raw,readonly=on,file=$work/start.iso" -device "virtio-blk-pci,drive=start,bootindex=1")
fi
rm -f "$work/serial.log"
: >"$work/serial.log"
timeout "$limit" qemu-system-x86_64 -name "buba-usb-$way-$firmware" "${machine[@]}" -device qemu-xhci \
    -drive "if=none,id=stick,format=raw,snapshot=on,file=$stick" -device "$stickdevice" \
    -smbios "$report" -smbios "$pull" -serial "file:$work/serial.log" -monitor "unix:$work/monitor,server,nowait" || true
if grep -a "BUBA-TEST desktop is up" "$work/serial.log"; then echo "ok: $way, $firmware"; exit 0; fi
echo "FAILED: $way, $firmware. No desktop after $limit s. Last lines of the serial port:"
tail -n 20 "$work/serial.log"
exit 1
