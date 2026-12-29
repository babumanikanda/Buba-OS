# buba-install: put Buba OS on ONE partition that you prepared yourself.
# It never writes a partition table, never mounts the EFI partition and never touches a partition that holds data.
[ "$(id -u)" -eq 0 ] || { echo "Run it as: sudo buba-install"; exit 1; }
export LC_ALL=C   # so that a-z means the plain letters only
MIN_GB=30
MNT=/mnt/buba

stop() { echo; echo "Stopped: $*"; echo "Nothing was changed."; exit 1; }
value() { blkid -p -s "$1" -o value "$2" 2>/dev/null || true; }          # value FIELD DEVICE, read from the disk itself
gb() { awk -v b="$1" 'BEGIN { printf "%.1f GB", b / 1073741824 }'; }     # the way Windows counts

# Counts the bytes that are not zero in 201 small samples, first and last block included. Fails when the disk cannot be read.
old_bytes() {
    local i last=$(($(blockdev --getsize64 "$1") / 65536 - 1))
    for i in $(seq 0 200); do dd if="$1" bs=64K count=1 skip=$((i * last / 200)) 2>/dev/null || exit 1; done | tr -d '\0' | wc -c
}

# Why a partition may not be used. Prints nothing when it is safe, and a reason whenever something is unclear.
reason_against() {
    local dev=$1 bytes type label disk
    if ! bytes=$(blockdev --getsize64 "$dev" 2>/dev/null); then echo "cannot be read"; return; fi
    if [ -n "$(lsblk -no MOUNTPOINTS "$dev" | tr -d '[:space:]')" ]; then echo "in use"; return; fi
    # started from an ISO file on this partition: it is open through a loop device, not a normal mount
    if [ -n "$(losetup -nO NAME -j "$dev")" ]; then echo "holds the running Buba OS image"; return; fi
    # On a Windows dynamic disk one drive can be spread over several partitions, and only the first shows it.
    disk=$(lsblk -dnpo PKNAME "$dev")
    case $(partx -sgo TYPE "$disk" 2>/dev/null | tr '[:upper:]' '[:lower:]') in
        *0x42* | *5808c8aa-7e8f-42e0-85d2-e1e90434cfb3* | *af9b60a0-1431-4f62-bc68-3311714a69ad*) echo "Windows dynamic disk"; return ;;
    esac
    case $(value PART_ENTRY_TYPE "$dev") in
        ebd0a0a2-b9e5-4433-87c0-68b6b72699c7 | 0x6 | 0x7 | 0xb | 0xc | 0xe) ;;   # normal Windows volume
        0fc63daf-8483-4772-8e79-3d69d8477de4 | 0x83) ;;                           # normal Linux partition
        c12a7328-f81f-11d2-ba4b-00a0c93ec93b | 0xef) echo "EFI partition"; return ;;
        e3c9e316-0b5c-4db8-817d-f92df00215ae) echo "Windows reserved"; return ;;
        de94bba4-06d1-4d40-a16a-bfd50179d6ac | 0x27) echo "Windows recovery"; return ;;
        0x5 | 0xf) echo "contains other partitions"; return ;;
        *) echo "special kind, not usable"; return ;;
    esac
    type=$(value TYPE "$dev")
    label=$(value LABEL "$dev" | tr -cd '[:print:]' | head -c 20)
    if [ "$label" != BUBA_ROOT ] || [ "$type" != ext4 ]; then
        if [ -n "$type" ]; then echo "holds data ($type)${label:+ \"$label\"}"; return; fi
        if [ -n "$(wipefs -n "$dev" 2>&1)" ]; then echo "holds data (unknown kind)"; return; fi
    fi
    if [ "$bytes" -lt $((MIN_GB * 1000 * 1000 * 1000)) ]; then echo "smaller than $MIN_GB GB"; return; fi
    old_bytes "$dev" >/dev/null || echo "cannot be read, bad disk or cable"
}

cat <<T

  Install Buba OS

  This formats one empty partition and copies the system to it. Windows stays as it is.
  First, in Windows Disk Management: shrink a drive by $MIN_GB GB or more, choose
  "New Simple Volume" on the free space, and select "Do not format this volume".

  Sizes are counted as in Windows. Looking at the disks, this can take a minute.
T
usable=()
note=
last=
while read -r disk start dev; do
    if [ "$disk" != "$last" ]; then
        last=$disk
        printf '\n  Disk %s, %s  %s\n' "$disk" "$(gb "$(blockdev --getsize64 "$disk")")" "$(lsblk -dno MODEL,TRAN "$disk" | tr -s ' ')"
        printf '  %-16s %10s %10s  %s\n' PARTITION SIZE "STARTS AT" STATUS
    fi
    why=$(reason_against "$dev")
    if [ -z "$why" ]; then
        usable+=("$dev")
        if [ "$(value LABEL "$dev")" = BUBA_ROOT ]; then why="old Buba OS, would be ERASED"
        elif [ "$(old_bytes "$dev")" = 0 ]; then why="can be used, looks blank"
        else why="can be used, NOT BLANK (see note)"; note=yes; fi
    fi
    printf '  %-16s %10s %10s  %s\n' "$dev" "$(gb "$(blockdev --getsize64 "$dev")")" "$(gb $((start * 512)))" "$why"
done < <(lsblk -bpnlo PKNAME,START,NAME,TYPE | awk '$4 == "part" { print $1, $2, $3 }' | sort -k1,1 -k2,2n)
echo
[ ${#usable[@]} -gt 0 ] || stop "no empty partition of $MIN_GB GB or more was found.
If the volume you made shows \"holds data (ntfs)\", Windows formatted it: delete that volume in
Disk Management and make it again with \"Do not format this volume\"."
[ -z "$note" ] || cat <<'T'
  NOT BLANK means: no file system, but old bytes are on it. That is normal on
  space you just took from another drive. If that partition was there before,
  do NOT use it: it can be a locked or damaged drive that still holds your files.

T

echo "Compare size and place with Windows Disk Management. Not sure? Press Enter to stop."
read -rp "Type the partition to use, as written in the first column: " target
[ -n "$target" ] || stop "you did not choose a partition."
ok=0
for dev in "${usable[@]}"; do [ "$dev" = "$target" ] && ok=1; done
[ $ok = 1 ] || stop "\"$target\" is not one of the partitions that can be used."
uuid=$(value PART_ENTRY_UUID "$target")
while read -r dev; do
    [ -z "$dev" ] || [ "$(readlink -f "$dev")" = "$(readlink -f "$target")" ] || stop "$dev already holds a Buba OS. Choose that one, or delete it in Windows Disk Management first."
done < <(blkid -t LABEL=BUBA_ROOT -o device || true)

read -rp "Your user name (small letters): " user
[[ $user =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || stop "that is not a valid user name."
# buba is only the user of this live system. Every other name in these files also exists in the installed one.
if [ "$user" != buba ] && awk -F: -v u="$user" '$1 == u { found = 1 } END { exit !found }' /etc/passwd /etc/group; then
    stop "the system itself uses the name $user. Choose another one."
fi
IFS= read -rsp "Password: " pass; echo
IFS= read -rsp "Password again: " again; echo
[ -n "$pass" ] && [ "$pass" = "$again" ] || stop "the passwords are empty or do not match."

cat <<'T'

LibreOffice (letters, tables, slides) is not on this stick, but it can be downloaded now: about 340 MB,
and 1.7 GB on the disk. You can also get it later: "Get LibreOffice" in the launcher.
T
office=
read -rp "Download LibreOffice too? Type y or n: " answer
case $answer in
    [yY]*)
        office=yes
        until buba-office --online; do
            echo "The download server does not answer. Connect to the internet first: the Wi-Fi sign in the bar at the bottom."
            read -rp "Press Enter to try again, or type n to go on without LibreOffice: " answer
            case $answer in [nN]*) office=; break ;; esac
        done ;;
esac

disk=$(lsblk -dnpo PKNAME "$target")
echo
echo "  Partition  $target, $(gb "$(blockdev --getsize64 "$target")"), starts at $(gb $(($(lsblk -dno START "$target") * 512)))"
echo "  On disk    $disk, $(gb "$(blockdev --getsize64 "$disk")")  $(lsblk -dno MODEL,TRAN "$disk" | tr -s ' ')"
echo
read -rp "Everything on $target will be erased. Type ERASE to go on: " answer
[ "$answer" = ERASE ] || stop "you did not type ERASE."
[ -z "$(reason_against "$target")" ] && [ "$(value PART_ENTRY_UUID "$target")" = "$uuid" ] || stop "$target changed while you were typing."

finish() {
    local code=$?
    umount -R "$MNT" 2>/dev/null || true
    [ $code -ne 0 ] || return 0
    echo; echo
    echo "  The installation did NOT finish. The reason is in the lines above."
    echo "  Only $target was changed, your other partitions are as they were."
    echo "  Check the disk cable, start the installer again and choose the same partition."
}
trap finish EXIT

echo; echo "Formatting $target"
# GRUB before 2.12 cannot open an ext4 that has metadata_csum_seed, and Grub2Win may be older than that.
mkfs.ext4 -q -F -O ^metadata_csum_seed -L BUBA_ROOT "$target"
udevadm settle || true
mkdir -p "$MNT"
mount "$target" "$MNT"

echo "Copying about 6 GB. On a hard disk this can take half an hour or more, and the"
echo "number can stand still for minutes. Keep this window open and the charger connected."
total=$(nix-store -qR "$SYSTEM" | wc -l)
# One package after the other. Nix would copy 16 at once, and then the small files of different packages push each other
# out of memory: the stick is read many times over (8 GB instead of 0.4 GB in a test with 200 packages).
nixos-install --root "$MNT" --system "$SYSTEM" --no-root-passwd --no-channel-copy --option max-substitution-jobs 1 2>&1 |
    awk -v t="$total" '/^copying path/ { n++; if (n % 20 == 0) { printf "\r  %d%%", 100 * n / t; fflush(); shown = 1 } next } /^(these|  \/nix\/store|warning: unable to download|installation finished)/ { next } { if (shown) print ""; shown = 0; print; fflush() }'
echo

echo "Creating the account"
nixos-enter --root "$MNT" -- useradd -m -G wheel,video,input,networkmanager "$user"
printf '%s:%s\n' "$user" "$pass" | nixos-enter --root "$MNT" -- chpasswd
nixos-enter --root "$MNT" -- passwd -l root >/dev/null

# The source of the system, so it can be changed and rebuilt later.
mkdir -p "$MNT/etc/nixos"
cp -r "$SOURCE/." "$MNT/etc/nixos/"          # keeps the executable bits: a rebuild needs them
chmod -R u+w "$MNT/etc/nixos"
[ -s "$MNT/boot/grub/grub.cfg" ] || { echo "The boot menu was not written, so Grub2Win could not start the system."; exit 1; }

# The system is complete here. Whatever happens to the download, it stays that way.
if [ -n "$office" ]; then
    echo "Downloading LibreOffice. Press Ctrl+C to go on without it."
    trap 'office=failed' INT
    buba-office --into "$MNT" || office=failed
    trap - INT
fi
echo "Writing the last data to the disk. This can take some minutes."
sync -f "$MNT"
umount -R "$MNT" || true

[ "$office" != failed ] || cat <<'T'

  LibreOffice could not be downloaded. Everything else is complete.
  Get it later in the new system: press the Super key and type "Get LibreOffice".
T
cat <<'T'

  Done. One step is left, and it is yours: add Buba OS to the Grub2Win menu.

  1. Start Windows and open Grub2Win.
  2. Open Manage Boot Menu and add an entry that uses your own custom code.
  3. Paste these lines and save:

       insmod part_gpt
       insmod part_msdos
       insmod ext2
       search --no-floppy --set=root --label BUBA_ROOT
       configfile /boot/grub/grub.cfg

  They are also in the README. Restart when you are ready.
  Windows cannot read this partition and may offer to format it. Always choose Cancel.
T
