# Runs in the live system only. When no desktop has come up after three minutes, this leaves the start picture and says
# what is known about the computer, so that one photo of the screen is enough to look for the reason.
wait=${1:-180}
desktop() { systemctl --user -M buba@ is-active -q buba-shell.service 2>/dev/null; }
hyprland() { pgrep -u buba -f 'yprland --watchdog-fd' >/dev/null; }

waited=0
until desktop; do
    sleep 5
    waited=$((waited + 5))
    # On a slow stick Hyprland can be there long before the bar, so that gets more time.
    if [ $waited -ge "$wait" ] && ! hyprland; then break; fi
    if [ $waited -ge $((wait * 3)) ]; then break; fi
done
if desktop; then exit 0; fi

{
    echo "== Desktop"
    systemctl is-active display-manager.service | sed 's/^/login screen: /'
    coredumpctl list --no-pager --no-legend 2>/dev/null | awk '{ n = split($(NF - 1), path, "/"); print "crashed: " path[n], $(NF - 3) }' | sort | uniq -c | tail -4
    cat /run/user/1000/hypr/*/hyprland.log 2>/dev/null | grep -E '^(ERR|CRIT)' | uniq | tail -6
    echo "== Graphics"
    lspci -nnk | grep -A3 -E 'VGA|3D|Display' | grep -vE 'Subsystem|DeviceName|Kernel modules'
    ls /dev/dri 2>/dev/null | tr '\n' ' '; echo
    echo "== Computer"
    (cd /sys/class/dmi/id && cat sys_vendor product_name bios_version) 2>/dev/null | tr '\n' ' '; echo
    free -h | awk 'NR == 2 { print "memory:", $2, "free:", $7 }'
    tr ' ' '\n' </proc/cmdline | grep -E '^(nomodeset|modprobe|findiso|iso-scan|root)' | tr '\n' ' '; echo
    echo "== Errors"
    systemctl --failed --no-legend --plain | awk '{ print "failed:", $1 }' | head -4
    journalctl -b -p err --no-pager -o cat | grep -vE '^$|^#[0-9]|^(Stack trace|ELF object|Module) ' | uniq | tail -10
} >/run/buba-report.txt 2>&1 || true

systemctl stop display-manager.service || true
plymouth quit 2>/dev/null || true
chvt 8 || true
printf '\033[2J\033[H\033[?25h'
echo "  Buba OS started, but its desktop did not come up. Nothing on this computer was changed."
echo "  Please take a photo of this screen and send it: github.com/babumanikanda/Buba-OS, Issues."
echo
cut -c1-150 /run/buba-report.txt | sed 's/^/  /'
echo
if grep -q nomodeset /proc/cmdline; then echo "  Then press Enter to restart."
else echo "  Then press Enter to restart, and choose \"safe start\" in the menu."; fi
read -r _
systemctl reboot
