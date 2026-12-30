# buba-install: put Buba OS on ONE partition that you prepared yourself.
# It never writes a partition table, never mounts the EFI partition and never touches a partition that holds data.
#   buba-install              asks its questions in the terminal
# The window (shell/installer) uses the same code through these:
#   buba-install list         the partitions, one per line; see partitions() below
#   buba-install name NAME    says why this user name cannot be used, or nothing
#   buba-install online       is the server of LibreOffice there?
#   buba-install run          reads the answers, one per line: partition, its UUID, user name, password, LibreOffice yes or no.
#                             It reports with lines that start with @: @step ID, @percent N, @office failed, @failed WHY, @done
mode=${1:-ask}
[ "$(id -u)" -eq 0 ] || { echo "Run it as: sudo buba-install"; exit 1; }
export LC_ALL=C   # so that a-z means the plain letters only
MIN_GB=30
MNT=/mnt/buba

stop() {
    if [ "$mode" = run ]; then echo "@failed $*"; else echo; echo "Stopped: $*"; echo "Nothing was changed."; fi
    exit 1
}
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

# DISK|BYTES|MODEL|PARTITION|BYTES|START|STATE|WORDS|UUID for every partition. STATE is blank, used (nothing known is on it, but
# old bytes are), old (an older Buba OS) or no.
partitions() {
    local disk start dev why state
    while read -r disk start dev; do
        why=$(reason_against "$dev")
        if [ -n "$why" ]; then state=no
        elif [ "$(value LABEL "$dev")" = BUBA_ROOT ]; then state=old why="old Buba OS, would be ERASED"
        elif [ "$(old_bytes "$dev")" = 0 ]; then state=blank why="can be used, looks blank"
        else state=used why="can be used, NOT BLANK (see note)"; fi
        printf '%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$disk" "$(blockdev --getsize64 "$disk")" "$(lsblk -dno MODEL,TRAN "$disk" | tr -s ' ' | tr -d '|')" \
            "$dev" "$(blockdev --getsize64 "$dev")" $((start * 512)) "$state" "$(tr -d '|' <<<"$why")" "$(value PART_ENTRY_UUID "$dev")"
    done < <(lsblk -bpnlo PKNAME,START,NAME,TYPE | awk '$4 == "part" { print $1, $2, $3 }' | sort -k1,1 -k2,2n)
}

name_problem() {
    [[ $1 =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || { echo "that is not a valid user name."; return; }
    # buba is only the user of this live system. Every other name in these files also exists in the installed one.
    if [ "$1" != buba ] && awk -F: -v u="$1" '$1 == u { found = 1 } END { exit !found }' /etc/passwd /etc/group; then
        echo "the system itself uses the name $1. Choose another one."
    fi
}

no_second_buba() {   # two partitions with the same name would confuse the boot menu
    local dev
    while read -r dev; do
        [ -z "$dev" ] || [ "$(readlink -f "$dev")" = "$(readlink -f "$1")" ] || stop "$dev already holds a Buba OS. Choose that one, or delete it in Windows Disk Management first."
    done < <(blkid -t LABEL=BUBA_ROOT -o device || true)
}

ask() {   # the questions in the terminal. Sets target, uuid, user, pass and office.
    cat <<T

  Install Buba OS

  This formats one empty partition and copies the system to it. Windows stays as it is.
  First, in Windows Disk Management: shrink a drive by $MIN_GB GB or more, choose
  "New Simple Volume" on the free space, and select "Do not format this volume".

  Sizes are counted as in Windows. Looking at the disks, this can take a minute.
T
    local usable=() note="" last="" disk disk_bytes model dev bytes start state why again answer ok
    while IFS='|' read -r disk disk_bytes model dev bytes start state why _; do
        if [ "$disk" != "$last" ]; then
            last=$disk
            printf '\n  Disk %s, %s  %s\n' "$disk" "$(gb "$disk_bytes")" "$model"
            printf '  %-16s %10s %10s  %s\n' PARTITION SIZE "STARTS AT" STATUS
        fi
        [ "$state" = no ] || usable+=("$dev")
        [ "$state" != used ] || note=yes
        printf '  %-16s %10s %10s  %s\n' "$dev" "$(gb "$bytes")" "$(gb "$start")" "$why"
    done < <(partitions)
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
    no_second_buba "$target"

    read -rp "Your user name (small letters): " user
    why=$(name_problem "$user")
    [ -z "$why" ] || stop "$why"
    IFS= read -rsp "Password: " pass; echo
    IFS= read -rsp "Password again: " again; echo
    if [ -z "$pass" ] || [ "$pass" != "$again" ]; then stop "the passwords are empty or do not match."; fi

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
}

answers() {   # the same from the window
    local why
    read -r target; read -r uuid; read -r user; IFS= read -r pass; read -r office
    [ "$office" = yes ] || office=
    [ -n "$pass" ] || stop "the password is empty."
    why=$(name_problem "$user")
    [ -z "$why" ] || stop "$why"
    no_second_buba "$target"
}

case $mode in
    list) partitions; exit ;;
    name) name_problem "${2:-}"; exit ;;
    online) exec buba-office --online ;;      # can LibreOffice be downloaded?
    run) answers ;;
    *) ask ;;
esac
# The last look before anything is written: still the same partition, and still free.
why=$(reason_against "$target")
[ -z "$why" ] || stop "$target cannot be used: $why."
[ "$(value PART_ENTRY_UUID "$target")" = "$uuid" ] || stop "$target changed in the meantime. Look at the disks again."

finish() {
    local code=$?
    [ -z "${watcher:-}" ] || kill "$watcher" 2>/dev/null || true
    umount -R "$MNT" 2>/dev/null || true
    [ $code -ne 0 ] || return 0
    if [ "$mode" = run ]; then echo "@failed Only $target was changed, your other partitions are as they were. Check the disk, then try again with the same partition."; return; fi
    echo; echo
    echo "  The installation did NOT finish. The reason is in the lines above."
    echo "  Only $target was changed, your other partitions are as they were."
    echo "  Check the disk cable, start the installer again and choose the same partition."
}
trap finish EXIT

step() { if [ "$mode" = run ]; then echo "@step $1"; else echo; echo "$2"; fi; }      # step ID WORDS

# Shows how much of MEGABYTES has arrived on the new partition, until the command after it has ended.
used() { df --output=used -B1M "$MNT" | tail -n 1; }
with_percent() {   # with_percent MEGABYTES COMMAND...
    local all=$1 before code=0
    before=$(used)
    shift
    while sleep 1; do
        now=$((($(used) - before) * 100 / all))
        [ "$now" -lt 99 ] || now=99
        if [ "$mode" = run ]; then echo "@percent $now"; else printf '\r  %d%% ' "$now"; fi
    done &
    watcher=$!
    "$@" || code=$?
    kill "$watcher" 2>/dev/null || true
    wait "$watcher" 2>/dev/null || true
    watcher=
    [ "$mode" = run ] || echo
    return $code
}

copy_system() {
    # One package after the other. Nix would copy 16 at once, and then the small files of different packages push each other
    # out of memory: the stick is read many times over (8 GB instead of 0.4 GB in a test with 200 packages).
    nixos-install --root "$MNT" --system "$SYSTEM" --no-root-passwd --no-channel-copy --option max-substitution-jobs 1 2>&1 |
        awk '/^(copying path|these|  \/nix\/store|warning: unable to download|installation finished)/ { next } { print; fflush() }'
}

step format "Formatting $target"
# GRUB before 2.12 cannot open an ext4 that has metadata_csum_seed, and Grub2Win may be older than that.
mkfs.ext4 -q -F -O ^metadata_csum_seed -L BUBA_ROOT "$target"
udevadm settle || true
mkdir -p "$MNT"
mount "$target" "$MNT"

step copy "Copying about 6 GB. On a hard disk this can take half an hour or more, and the
number can stand still for minutes. Keep this window open and the charger connected."
# Many small files take more room on the disk than their size: 13 % in a test.
with_percent $(($(nix --extra-experimental-features nix-command path-info -S "$SYSTEM" | awk '{ print $NF }') * 113 / 100 / 1048576)) copy_system

step account "Creating the account"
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
    step office "Downloading LibreOffice. Press Ctrl+C to go on without it."
    trap 'office=failed' INT
    with_percent 1850 buba-office --into "$MNT" || office=failed
    trap - INT
fi
step finish "Writing the last data to the disk. This can take some minutes."
sync -f "$MNT"
umount -R "$MNT" || true

if [ "$mode" = run ]; then
    [ "$office" != failed ] || echo "@office failed"
    echo "@done"
    exit 0
fi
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
