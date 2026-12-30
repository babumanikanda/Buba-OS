#!/usr/bin/env bash
# Runs nixos/buba-install.sh against made-up disks: every disk command is a stand-in, no real disk is read or written.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"

# name  GB  partition type  file system  label  bytes found inside
cat >"$tmp/disks" <<'T'
/dev/sda1 100 0x7 ntfs Movies 9
/dev/sda2 60 0x7 - - 0
/dev/sda3 60 0x7 - - 9
/dev/sda4 20 0x7 - - 0
/dev/sda5 60 0x7 - - bad
/dev/sda6 60 0xef - - 0
/dev/sda7 60 - - - 0
/dev/sdb1 60 af9b60a0-1431-4f62-bc68-3311714a69ad - - 0
/dev/sdb2 60 ebd0a0a2-b9e5-4433-87c0-68b6b72699c7 - - 0
T
cat >"$tmp/bin/stand-in" <<'T'
#!/usr/bin/env bash
dev=${*: -1}
field() { awk -v d="$dev" -v n="$1" '$1 == d && $n != "-" { print $n }' "$DISKS"; }
case ${0##*/} in
    id) echo 0 ;;
    blockdev) gb=$(field 2); echo $((${gb:-500} * 1073741824)) ;;
    lsblk) case "$*" in
        *PKNAME,START*) awk '{ print substr($1, 1, 8), NR * 2048, $1, "part" }' "$DISKS" ;;
        *PKNAME*) echo "${dev%[0-9]}" ;;
        *START*) echo 2048 ;;
        *MODEL*) echo "TEST DISK sata" ;;
        esac ;;
    partx) awk -v d="$dev" 'index($1, d) == 1 { print $3 }' "$DISKS" ;;
    blkid) case "$*" in *PART_ENTRY_TYPE*) field 3 ;; *PART_ENTRY_UUID*) echo "id$dev" ;; *" TYPE "*) field 4 ;; *" LABEL "*) field 5 ;; esac ;;
    dd) for arg; do case $arg in if=*) dev=${arg#if=} ;; esac; done
        case $(field 6) in 0) ;; bad) exit 1 ;; *) echo old ;; esac ;;
    mkfs.ext4) touch "$DISKS.formatted"; exit 1 ;;
    buba-office) [ -e "$DISKS.online" ] ;;
esac
T
chmod +x "$tmp/bin/stand-in"
for name in id blockdev lsblk partx blkid dd mkfs.ext4 losetup wipefs udevadm umount mount buba-office; do ln -s stand-in "$tmp/bin/$name"; done
{ echo 'set -o errexit -o nounset -o pipefail'; cat nixos/buba-install.sh; } >"$tmp/install"
run() { printf '%s\n' "$@" | DISKS="$tmp/disks" PATH="$tmp/bin:$PATH" bash "$tmp/install" ${mode[@]+"${mode[@]}"} 2>&1 || true; }
mode=()
expect() { grep -qF -- "$2" <<<"$1" || { echo "installer: expected: $2"; echo "$1"; exit 1; }; }

list=$(run "" | tr -s ' ')
expect "$list" '/dev/sda1 100.0 GB 0.0 GB holds data (ntfs) "Movies"'
expect "$list" '/dev/sda2 60.0 GB 0.0 GB can be used, looks blank'
expect "$list" '/dev/sda3 60.0 GB 0.0 GB can be used, NOT BLANK'
expect "$list" '/dev/sda4 20.0 GB 0.0 GB smaller than 30 GB'
expect "$list" '/dev/sda5 60.0 GB 0.0 GB cannot be read'
expect "$list" '/dev/sda6 60.0 GB 0.0 GB EFI partition'
expect "$list" '/dev/sda7 60.0 GB 0.0 GB special kind'
expect "$list" '/dev/sdb1 60.0 GB 0.0 GB Windows dynamic disk'
expect "$list" '/dev/sdb2 60.0 GB 0.0 GB Windows dynamic disk'
expect "$(run /dev/sda1)" "is not one of the partitions that can be used"
expect "$(run /dev/sda)" "is not one of the partitions that can be used"
expect "$(run /dev/sda2 Babu)" "not a valid user name"
expect "$(run /dev/sda2 "$(cut -d: -f1 /etc/passwd | sed -n 2p)")" "the system itself uses the name"
expect "$(run /dev/sda2 babu 'x ' x)" "do not match"
expect "$(run /dev/sda2 babu x x n erase)" "you did not type ERASE"
expect "$(run /dev/sda2 babu x x y '' n erase)" "you did not type ERASE"     # wants LibreOffice, but has no internet
expect "$(run /dev/sda2 babu x x y '' n erase)" "The download server does not answer"
[ ! -e "$tmp/disks.formatted" ] || { echo "installer: it formatted without a clear yes"; exit 1; }
touch "$tmp/disks.online"
expect "$(run /dev/sda2 babu x x y ERASE)" "The installation did NOT finish"
[ -e "$tmp/disks.formatted" ] || { echo "installer: it never came to formatting"; exit 1; }
rm "$tmp/disks.formatted"

# What the window uses
mode=(list)
expect "$(run)" '|/dev/sda1|107374182400|1048576|no|holds data (ntfs) "Movies"|id/dev/sda1'
expect "$(run)" '|/dev/sda2|64424509440|2097152|blank|can be used, looks blank|id/dev/sda2'
expect "$(run)" '|/dev/sda3|64424509440|3145728|used|'
mode=(name Babu); expect "$(run)" "not a valid user name"
mode=(name babu); [ -z "$(run)" ] || { echo "installer: babu is a good name"; exit 1; }
mode=(run)
expect "$(run /dev/sda1 id/dev/sda1 babu x no)" "@failed /dev/sda1 cannot be used: holds data (ntfs)"
expect "$(run /dev/sda6 id/dev/sda6 babu x no)" "@failed /dev/sda6 cannot be used: EFI partition"
expect "$(run /dev/sda id/dev/sda babu x no)" "@failed /dev/sda cannot be used"
expect "$(run /dev/sda2 other babu x no)" "@failed /dev/sda2 changed in the meantime"
expect "$(run /dev/sda2 id/dev/sda2 babu '' no)" "@failed the password is empty"
expect "$(run /dev/sda2 id/dev/sda2 root x no)" "@failed the system itself uses the name"
run >/dev/null      # no answers at all
[ ! -e "$tmp/disks.formatted" ] || { echo "installer: the window could format without good answers"; exit 1; }
list=$(run /dev/sda2 id/dev/sda2 babu x no)
expect "$list" "@step format"
expect "$list" "@failed Only /dev/sda2 was changed"
[ -e "$tmp/disks.formatted" ] || { echo "installer: the window never came to formatting"; exit 1; }
echo "installer ok"
