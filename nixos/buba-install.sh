# buba-install: put Buba OS on ONE partition that you prepared yourself.
# It never writes a partition table, never mounts the EFI partition and never touches a partition that holds data.
[ "$(id -u)" -eq 0 ] || { echo "Run it as: sudo buba-install"; exit 1; }
MIN_GB=30
MNT=/mnt/buba

stop() { echo; echo "Stopped: $*"; echo "Nothing more was changed."; exit 1; }

# Why a partition may not be used. Prints nothing when it is safe.
reason_against() {
    local dev=$1 bytes type ptype label
    bytes=$(lsblk -bdno SIZE "$dev")
    ptype=$(lsblk -dno PARTTYPE "$dev" | tr '[:upper:]' '[:lower:]')
    label=$(blkid -p -s LABEL -o value "$dev" 2>/dev/null || true)
    type=$(blkid -p -s TYPE -o value "$dev" 2>/dev/null || true)
    if [ -n "$(lsblk -no MOUNTPOINTS "$dev" | tr -d '[:space:]')" ]; then echo "in use"; return; fi
    # started from an ISO file on this partition: it is open through a loop device, not a normal mount
    if [ -n "$(losetup -nO NAME -j "$dev")" ]; then echo "holds the running Buba OS image"; return; fi
    case $ptype in
        c12a7328-f81f-11d2-ba4b-00a0c93ec93b) echo "EFI partition"; return ;;
        e3c9e316-0b5c-4db8-817d-f92df00215ae) echo "Windows reserved"; return ;;
        de94bba4-06d1-4d40-a16a-bfd50179d6ac) echo "Windows recovery"; return ;;
    esac
    if [ "$label" != BUBA_ROOT ] || [ "$type" != ext4 ]; then
        if [ -n "$type" ]; then echo "holds data ($type)"; return; fi
        if [ -n "$(wipefs -n "$dev" 2>/dev/null)" ]; then echo "holds data (unknown kind)"; return; fi
    fi
    if [ "$bytes" -lt $((MIN_GB * 1000 * 1000 * 1000)) ]; then echo "smaller than $MIN_GB GB"; return; fi
}

cat <<T

  Install Buba OS

  This formats one empty partition and copies the system to it. Windows stays as it is.
  First, in Windows Disk Management: shrink a drive by $MIN_GB GB or more, choose
  "New Simple Volume" on the free space, and select "Do not format this volume".

T
usable=()
printf '  %-16s %8s  %s\n' PARTITION SIZE STATUS
while read -r dev kind; do
    [ "$kind" = part ] || continue
    why=$(reason_against "$dev")
    if [ -z "$why" ]; then
        usable+=("$dev")
        why="can be used"
        [ "$(blkid -p -s LABEL -o value "$dev" 2>/dev/null || true)" = BUBA_ROOT ] && why="old Buba OS, would be ERASED"
    fi
    printf '  %-16s %8s  %s\n' "$dev" "$(lsblk -dno SIZE "$dev" | tr -d ' ')" "$why"
done < <(lsblk -pnlo NAME,TYPE)
echo
[ ${#usable[@]} -gt 0 ] || stop "no empty partition of $MIN_GB GB or more was found."

read -rp "Type the partition to use, for example ${usable[0]}: " target
ok=0
for dev in "${usable[@]}"; do [ "$dev" = "$target" ] && ok=1; done
[ $ok = 1 ] || stop "$target is not in the list of usable partitions."
while read -r dev; do
    [ -z "$dev" ] || [ "$(readlink -f "$dev")" = "$(readlink -f "$target")" ] || stop "$dev already holds a Buba OS. Choose that one, or erase it yourself first."
done < <(blkid -t LABEL=BUBA_ROOT -o device || true)

read -rp "Your user name (small letters): " user
[[ $user =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || stop "that is not a valid user name."
if [ "$user" = root ]; then stop "choose a name other than root."; fi
read -rsp "Password: " pass; echo
read -rsp "Password again: " again; echo
[ -n "$pass" ] && [ "$pass" = "$again" ] || stop "the passwords are empty or do not match."

echo
lsblk -po NAME,SIZE,FSTYPE,LABEL,PARTLABEL "$target"
echo
read -rp "Everything on $target will be erased. Type ERASE to go on: " answer
[ "$answer" = ERASE ] || stop "you did not type ERASE."
[ -z "$(reason_against "$target")" ] || stop "$target changed while you were typing."

echo; echo "Formatting $target"
mkfs.ext4 -q -F -L BUBA_ROOT "$target"
udevadm settle || true
mkdir -p "$MNT"
mount "$target" "$MNT"
finish() { umount -R "$MNT" 2>/dev/null || true; }
trap finish EXIT

echo "Copying the system. This takes a few minutes."
total=$(nix-store -qR "$SYSTEM" | wc -l)
nixos-install --root "$MNT" --system "$SYSTEM" --no-root-passwd --no-channel-copy 2>&1 |
    awk -v t="$total" '/^copying path/ { n++; if (n % 20 == 0) { printf "\r  %d%%", 100 * n / t; fflush() } next } /^(these|  \/nix\/store|warning: unable to download)/ { next } { print }'
echo

echo "Creating the account"
nixos-enter --root "$MNT" -- useradd -m -G wheel,video,input,networkmanager "$user"
printf '%s:%s\n' "$user" "$pass" | nixos-enter --root "$MNT" -- chpasswd
nixos-enter --root "$MNT" -- passwd -l root >/dev/null

# The source of the system, so it can be changed and rebuilt later.
mkdir -p "$MNT/etc/nixos"
cp -r --no-preserve=mode "$SOURCE/." "$MNT/etc/nixos/"
[ -s "$MNT/boot/grub/grub.cfg" ] || stop "the boot menu was not written. The system will not start from Grub2Win."
sync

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
T
