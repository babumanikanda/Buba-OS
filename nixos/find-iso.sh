# Runs in the initrd (the small system that starts the real one) and makes the rest of Buba OS appear as
# /dev/disk/by-label/BUBA_OS. The ways it can lie there:
#   - a USB stick written with dd, balenaEtcher or Rufus: the label is there already, nothing to do
#   - a stick that holds the copied files under another label: recognised by buba-system.txt
#   - a Ventoy stick: the ISO is a file on it
#   - no stick: GRUB passes findiso=/path/file.iso, or iso-scan/filename=/path/file.iso, which is what the ISO
#     import of Grub2Win writes. Without a path GRUB still passes an empty "findiso=": that means a stick.
# A partition is only ever opened through a read-only loop device: the kernel refuses every write there,
# whatever the filesystem driver tries.
iso=
system=
for word in $(</proc/cmdline); do
    case $word in
        findiso=* | iso-scan/filename=*) iso=${word#*=} ;;
        init=*) system=${word#init=}; system=${system%/init} ;;
    esac
done
shopt -s nullglob nocaseglob
image=/dev/disk/by-label/BUBA_OS
host=/run/buba-iso
inside=/run/buba-inside
mkdir -p "$host" "$inside" /run/udev/rules.d
locked=
failed=

ready() {   # wait until the image has its name
    # udev may still be busy with older events of the loop devices used here, and each of them can make
    # the image disappear for a moment. The start would then go on without it, so wait until that is over.
    for _ in $(seq 12); do
        udevadm settle --timeout=10 && [ -e "$image" ] && return 0
    done
    return 1
}

ours() {   # ours <folder>: does it hold the system that this kernel belongs to?
    [ -n "$system" ] && [ -f "$1/buba-system.txt" ] || return 1
    case " $(tr '\r\n' '  ' <"$1/buba-system.txt") " in *" $system "*) return 0 ;; esac
    return 1
}

attach() {   # attach <image file> <partition> <its loop device>
    # Keep the file manager away from the partition: a second, writable mount could damage the files.
    echo "KERNEL==\"${2##*/}|${3##*/}\", ENV{UDISKS_IGNORE}=\"1\"" >/run/udev/rules.d/99-buba-iso.rules
    losetup --find --read-only "$1"
    echo "Buba OS image found on $2"
    ready || true
}

try() {   # try <partition>: true if it holds the image
    local dev=$1 type loop file test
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
        if [ -n "$iso" ]; then
            if [ -f "$host$iso" ]; then attach "$host$iso" "$dev" "$loop"; return 0; fi
        elif ours "$host"; then
            umount "$host"
            losetup --detach "$loop"
            echo "KERNEL==\"${dev##*/}\", SYMLINK+=\"disk/by-label/BUBA_OS\"" >/run/udev/rules.d/98-buba-stick.rules
            udevadm control --reload
            udevadm trigger --action=change "/sys/class/block/${dev##*/}"
            echo "Buba OS files found on $dev"
            ready && return 0
            return 1
        else
            for file in "$host"/*.iso "$host"/*/*.iso "$host"/*/*/*.iso; do
                [ "$(dd if="$file" bs=1 skip=32808 count=8 2>/dev/null)" = "BUBA_OS " ] || continue   # the label inside an ISO
                test=$(losetup --find --show --read-only "$file") || continue
                if mount -t iso9660 -o ro "$test" "$inside" 2>/dev/null; then
                    if ours "$inside"; then
                        umount "$inside"
                        losetup --detach "$test"
                        attach "$file" "$dev" "$loop"
                        return 0
                    fi
                    umount "$inside"
                fi
                losetup --detach "$test"
            done
        fi
        umount "$host"
    else
        failed=yes
    fi
    losetup --detach "$loop"
    return 1
}

if [ -n "$iso" ]; then rounds=15; else rounds=60; fi
for round in $(seq $rounds); do
    udevadm settle --timeout=5 || true
    [ -n "$iso" ] || [ ! -e "$image" ] || exit 0
    # A stick can need some seconds to appear, so look into the other disks only after a while.
    if [ -n "$iso" ] || [ "$round" -gt 8 ]; then
        for sys in /sys/class/block/*; do
            [ -e "$sys/partition" ] || continue
            try "/dev/${sys##*/}" && exit 0
        done
    fi
    sleep 1
done

plymouth quit 2>/dev/null || true
kill -s RTMIN+21 1 || true   # no more systemd status lines on top of the message
{
    echo
    if [ -n "$iso" ]; then
        echo "  Buba OS could not find the file $iso on this computer."
        echo
        echo "  - Its name must be exactly this, and it must not be inside a folder or a zip file."
        [ -z "$locked" ] || echo "  - One drive is locked by BitLocker. Files on a locked drive cannot be read before Windows starts."
        [ -z "$failed" ] || echo "  - One drive could not be opened. Start Windows and choose Restart there, not Shut down."
    else
        echo "  Buba OS started, but it could not read the rest of itself from the USB stick."
        echo
        echo "  - Plug the stick straight into the computer, not into a hub, and try another port."
        echo "  - If that does not help, write the stick again with balenaEtcher, or with Rufus and \"DD image\"."
    fi
    echo
    echo "  Nothing was changed. Press Enter to restart."
} >/dev/console
read -r _ </dev/console || sleep 60
systemctl reboot --force
