#!/usr/bin/env bash
# Installs an ISO next to a pretend Windows, in a virtual machine, and starts the installed system. The ISO is not changed.
#   tests/install.sh FILE.iso
# It checks that the other partitions stay as they were, that LibreOffice was downloaded and makes a PDF, and that the login
# screen comes up. Needs the internet, and what tests/usb.sh needs.
# shellcheck disable=SC2016     # the commands in single quotes run inside the machine
set -euo pipefail
iso=$(realpath "${1:?which ISO}")
work=${BUBA_TEST_DIR:-}
if [ -n "$work" ]; then mkdir -p "$work"; else work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; fi
export MTOOLS_SKIP_CHECK=1
# shellcheck source=tests/vm.sh
. "$(dirname "$0")/vm.sh"
uefi

echo "== A disk with an EFI partition, a Windows drive and an empty partition"
disk=$work/disk.img
rm -f "$disk"
truncate -s 41G "$disk"
printf '%s\n' 'label: gpt' 'start=2048,size=100M,type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B' 'size=300M,type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7' \
    'size=40G,type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7' | sfdisk -q "$disk"
mkfs.vfat -F32 -n EFI --offset 2048 "$disk" 102400 >/dev/null 2>&1
truncate -s 300M "$work/ntfs.img"
mkfs.ntfs -Q -F -L Windows "$work/ntfs.img" >/dev/null 2>&1
dd if="$work/ntfs.img" of="$disk" bs=1M seek=101 conv=notrunc,sparse status=none
others() { head -c 401M "$disk" | sha256sum; }      # everything before the empty partition, with the partition table
before=$(others)

run() {   # run SECONDS UNIT-FILE QEMU-OPTIONS...: starts the machine with one more unit, which writes to the serial port
    local limit=$1 test pull
    test=$(unit systemd.extra-unit.buba-test.service <"$2")
    pull=$(unit systemd.unit-dropin.multi-user.target <<<$'[Unit]\nWants=buba-test.service')
    shift 2
    : >"$work/serial.log"
    timeout $((limit * slow)) qemu-system-x86_64 -name buba-install "${machine[@]}" -nic user,model=virtio-net-pci -device ahci,id=sata \
        -drive "if=none,id=disk,format=raw,cache=unsafe,file=$disk" -device ide-hd,drive=disk,bus=sata.0,bootindex=2 "$@" \
        -smbios "$test" -smbios "$pull" -serial "file:$work/serial.log" -monitor "unix:$work/monitor,server,nowait" || true
}
fail() { echo "FAILED: $1. Last lines of the serial port:"; tr '\r' '\n' <"$work/serial.log" | tail -n 40; exit 1; }
service() {   # service COMMAND: a unit that runs it, writes to the serial port and switches off
    printf '[Unit]\nAfter=network.target\n[Service]\nType=oneshot\nTTYPath=/dev/ttyS0\nStandardOutput=tty\nStandardError=tty\n'
    printf 'Environment=PATH=/run/wrappers/bin:/run/current-system/sw/bin HOME=/root\nExecStart=/run/current-system/sw/bin/bash -c %s\n' "'$1; systemctl poweroff'"
}

echo "== Install"
# The same commands that the installer window uses
service 'set -o pipefail; for i in $(seq 30); do buba-install online && break; sleep 2; done; buba-install list; id=$(buba-install list | grep "|/dev/sda3|" | grep "|blank|" | cut -d "|" -f 9); printf "%%s\n" /dev/sda3 "$id" mani "secret pass" yes | buba-install run | grep --line-buffered -v "^@percent .*[1-9]$" && echo BUBA-TEST installed' >"$work/install.service"
run 900 "$work/install.service" -drive "if=none,id=iso,format=raw,readonly=on,file=$iso" -device virtio-blk-pci,drive=iso,bootindex=1
grep -aq "BUBA-TEST installed" "$work/serial.log" || fail "the installer"
! grep -aq "^@office failed" "$work/serial.log" || fail "the download of LibreOffice"
[ "$(others)" = "$before" ] || fail "the other partitions changed"

echo "== Start the installed system with the code from the README"
grub_disk 2 "$work/start.img"
service 'until systemctl is-active -q display-manager && pgrep -f sddm-greeter >/dev/null; do sleep 1; done; echo BUBA-TEST login screen; cd /tmp; echo Vanakkam >letter.txt; su mani -l -c "cd /tmp; mkdir -p t; soffice --headless --convert-to pdf --outdir /tmp/t /tmp/letter.txt"; head -c 5 t/letter.pdf; echo; [ -s t/letter.pdf ] && echo BUBA-TEST LibreOffice works' >"$work/start.service"
run 300 "$work/start.service" -drive "if=none,id=start,format=raw,readonly=on,file=$work/start.img" -device virtio-blk-pci,drive=start,bootindex=1
grep -a "BUBA-TEST login screen" "$work/serial.log" || fail "the installed system"
grep -a "BUBA-TEST LibreOffice works" "$work/serial.log" || fail "LibreOffice"
echo "ok: installed, started, and the other partitions are the same"
