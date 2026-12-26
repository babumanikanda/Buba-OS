# Buba OS

A glass desktop shell for Linux: a floating bar, one pill that grows into panels, a launcher, quick settings,
a lock screen and matching login and boot looks. It runs on top of your normal distro with
[Hyprland](https://hypr.land) (the program that draws and arranges windows) and
[Quickshell](https://quickshell.org) (the program that draws the bar and panels, written in QML).

There are two ways to use it:

| | What you get |
|---|---|
| **Bootable system** (ISO) | A complete operating system: boot it from USB, and install it if you like it. Kernel, drivers and packages come from [NixOS](https://nixos.org). |
| **Desktop only** (`install.sh`) | Adds the desktop to a Linux you already have. Your present desktop stays the default. |

![Home panel, captured from Hyprland in a test VM](docs/home-panel.png)

## Bootable system

**Get the ISO.** On GitHub open Actions, "Build ISO", the newest green run, and download `buba-os-iso` under Artifacts. Unzip it.
Or build it on a Linux with Nix: `nix build .#iso`.

**Make the USB stick.** Write the `.iso` to an 8 GB or larger stick with Rufus (choose "DD image" when it asks) or balenaEtcher.
This erases the stick.

**Boot it.** Restart, open the boot menu (often F12, F9 or Esc) and choose the stick. Secure Boot must be off, because the
image is not signed. If BitLocker is on in Windows, save its recovery key before you change that setting.
The live system starts by itself and changes nothing on the computer.

**Install it next to Windows** (optional):

1. Back up your files.
2. In Windows Disk Management shrink a drive by 30 GB or more, choose "New Simple Volume" on the free space and select
   "Do not format this volume".
3. Boot the stick, press Super, open **Install Buba OS**. It lists the partitions, accepts only an empty one, asks for a
   user name and password, and formats that partition after you type `ERASE`.
4. In Windows open Grub2Win, add an entry with your own code ("Create user section") and paste:

   ```
   search --no-floppy --set=root --label BUBA_ROOT
   configfile /boot/grub/grub.cfg
   ```

The installer never writes the partition table, the EFI partition or a partition that holds data.

**Change or update the system.** The source is in `/etc/nixos`. Edit `nixos/common.nix` and run
`sudo nixos-rebuild switch --flake /etc/nixos#buba`. The boot menu keeps the older versions, so a bad change can be undone by
choosing the previous one.

## Desktop only

Needs Hyprland 0.55 or later and Quickshell 0.3 or later.

```sh
git clone <this repository> ~/Projects/buba
cd ~/Projects/buba
bin/buba doctor     # report hardware and versions, changes nothing
./install.sh        # shows every sudo command with its reason and asks first
```

Then log out and pick **Buba OS** in the session list of the login screen.

- On Arch-based distros the installer offers the packages. On others it lists what is missing and stops.
- It links files into `~/.config/buba`, `~/.config/systemd/user` and `~/.local/bin`. Anything already there is
  moved to `~/.local/share/buba/backup/<date>/` first. `~/.config/hypr` is never read or changed.
- It never touches partitions, EFI, the bootloader, Secure Boot or Windows.

Optional, after the desktop has worked for a few days:

- `login/install-login.sh`: matching login screen, only for SDDM.
- `login/install-splash.sh`: boot splash. It rebuilds the initramfs, explains the risk first, and refuses if `/boot` is on the EFI partition.

## Keys

| Key | Does |
|---|---|
| Super | Launcher: apps, files, sums |
| Super+V | Clipboard history |
| Super+A | Quick settings |
| Super+H | Home panel: player, timer, to-do, calendar, notifications |
| Super+Esc | Power menu |
| Super+Enter, E, B | Terminal, files, browser |
| Super+Q, F, T | Close, full screen, float |
| Super+arrows, Super+Shift+arrows | Move focus, move window |
| Super+1..9, Super+Shift+1..9 | Go to workspace, send window there |
| Super+L | Lock |
| Print, Shift+Print | Screenshot of an area, of the screen |
| **Super+Shift+E** | **Leave the session** |
| Super+Shift+R | Restart the shell |
| Super+Shift+B | Safe mode on or off |

## When something breaks

1. `Super+Shift+B`: safe mode, no blur and no animations.
2. `Super+Shift+E`: log out and choose your old desktop.
3. `Ctrl+Alt+F3`, log in, then `~/.local/bin/buba restore`: puts the replaced configs back.

The shell restarts by itself after a crash. After three crashes in a minute it stops and shows a message.
`buba log` shows the last errors, `buba perf` measures idle CPU and memory.

## Settings

`~/.config/buba/config.json`: name, terminal, browser, keyboard layout, screen scale, clock format, battery limits.
Name, clock and battery limits apply at once. Terminal, keyboard and scale need `hyprctl reload`.
Your own Hyprland lines go in `~/.config/buba/user.lua`.

## Layout

| Path | What |
|---|---|
| `hypr/` | compositor, idle and lock config |
| `shell/theme`, `shell/kit` | colours, springs, glass shader, buttons, tiles, sliders |
| `shell/bar`, `shell/pill`, `shell/panels`, `shell/services` | what you see, and the data behind it |
| `bin/buba` | start, stop, safe mode, restore, doctor |
| `systemd/`, `session/` | user services and the login screen entry |
| `login/` | SDDM theme and boot splash |
| `flake.nix`, `nixos/` | the bootable system and its disk installer |
| `tests/run.sh` | checks that need no desktop |
| `tools/` | scripts that made the wallpapers and the icon file |

`qs -p shell/test.qml` opens the kit test page. After editing `shell/kit/glass.frag`, rebuild it with
`qsb --glsl "300 es,120,150" --hlsl 50 --msl 12 -o glass.frag.qsb glass.frag`.

## Credits

Icons: [Lucide](https://lucide.dev), ISC licence, see `shell/assets/icons/LICENSE`. The glass idea was inspired by the
Smooth shell for Windows; no code or artwork of it is used. Wallpapers are drawn by `tools/make_wallpapers.py`.
