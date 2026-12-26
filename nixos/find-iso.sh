# Runs in the initrd (the small system that starts the real one) when GRUB passes findiso=/path/file.iso,
# or iso-scan/filename=/path/file.iso, which is what the ISO import of Grub2Win writes.
# Looks for that file on every partition and attaches it. A partition is only ever opened through a
# read-only loop device: the kernel refuses every write there, whatever the filesystem driver tries.
iso=
for word in $(</proc/cmdline); do
    case $word in findiso=* | iso-scan/filename=*) iso=${word#*=} ;; esac
done
host=/run/buba-iso
mkdir -p "$host"
locked=
failed=

try() {   # try <partition>: true if it holds the image
    local dev=$1 type loop
    type=$(blkid -p -s TYPE -o value "$dev" 2>/dev/null) || return 1
    local opts=ro
    case $type in
        ntfs) type=ntfs3 ;;
        exfat | vfat) ;;
        ext4) opts=ro,noload ;;
        BitLocker) locked=yes; return 1 ;;
        *) return 1 ;;
    esac
    loop=$(losetup --find --show --read-only "$dev") || return 1
    if mount -t "$type" -o "$opts" "$loop" "$host" 2>/dev/null; then
        if [ -f "$host$iso" ]; then
            # Keep the file manager away from it: a second, writable mount could damage the files.
            mkdir -p /run/udev/rules.d
            echo "KERNEL==\"${dev##*/}|${loop##*/}\", ENV{UDISKS_IGNORE}=\"1\"" >/run/udev/rules.d/99-buba-iso.rules
            losetup --find --read-only "$host$iso"
            echo "Buba OS image found on $dev"
            # udev may still be busy with older events of the loop devices used above, and each of them can make
            # the image disappear for a moment. The start would then go on without it, so wait until that is over.
            for _ in $(seq 12); do
                udevadm settle --timeout=10 && [ -e /dev/disk/by-label/BUBA_OS ] && break
            done
            return 0
        fi
        umount "$host"
    else
        failed=yes
    fi
    losetup --detach "$loop"
    return 1
}

for _ in $(seq 15); do
    udevadm settle --timeout=5 || true
    for sys in /sys/class/block/*; do
        [ -e "$sys/partition" ] || continue
        try "/dev/${sys##*/}" && exit 0
    done
    sleep 1
done

plymouth quit 2>/dev/null || true
kill -s RTMIN+21 1 || true   # no more systemd status lines on top of the message
{
    echo
    echo "  Buba OS could not find the file $iso on this computer."
    echo
    echo "  - Its name must be exactly this, and it must not be inside a folder or a zip file."
    [ -z "$locked" ] || echo "  - One drive is locked by BitLocker. Files on a locked drive cannot be read before Windows starts."
    [ -z "$failed" ] || echo "  - One drive could not be opened. Start Windows and choose Restart there, not Shut down."
    echo
    echo "  Nothing was changed. Press Enter to restart."
} >/dev/console
read -r _ </dev/console || sleep 60
systemctl reboot --force
