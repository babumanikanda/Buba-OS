<div align="center">

# Buba OS

**A calm glass desktop for Linux, as a complete system you can start without installing.**

Built on [NixOS](https://nixos.org), [Hyprland](https://hypr.land) and [Quickshell](https://quickshell.org).

[Download](https://github.com/babumanikanda/Buba-OS/releases) ·
[Try it](#bootable-system) ·
[Install](#install-it-next-to-windows-optional) ·
[Keys](#keys) ·
[Help](#when-something-breaks)

![Buba OS home panel with player, timer, to-do list, calendar and notifications](docs/home-panel.png)

</div>

> [!WARNING]
> **This is a beta.** It has run in virtual machines only, not yet on a real laptop. Back up your files before you install it.

## What you get

- **Files.** Our own file manager: folders, USB sticks and Windows drives, search, thumbnails, drag and drop, a bin with "Put back".
- **Settings.** Wi-Fi, Bluetooth, theme and wallpaper, windows, screen, sound, power, keyboard layouts and more in one place.
- **Windows with buttons.** Every window has minimise, maximise and close. Let windows share the screen side by side, or lie free on
  top of each other.
- **One pill that grows.** The button in the middle of the bar opens into the home panel, launcher, clipboard history or power menu.
- **A launcher that also does sums.** Press Super and type an app, a file name, a setting or `12*3.5`.
- **Quick settings.** Wi-Fi, Bluetooth, sound, brightness, night light and power mode in one place.
- **One look everywhere.** Light and dark theme, an accent colour taken from your wallpaper, and matching lock screen, login screen
  and boot splash.
- **An installer with a window.** Choose the empty partition on a picture of the disk, watch the progress, keep using the desktop.
- **Everyday apps included.** Firefox, terminal, text editor, calculator, picture and video viewer. LibreOffice is one download away.
- **Easy on the battery.** An idle desktop draws almost nothing. On battery the glass gets lighter by itself, and a low battery switches to
  the power saver until you plug in again.
- **Ways back.** Safe mode without effects, and older versions of the system in the boot menu.
- **No telemetry.** The Buba OS desktop collects nothing and sends nothing. Firefox has its own privacy settings.

| Desktop | Launcher |
|---|---|
| ![Files and a terminal side by side, above the floating bar](docs/desktop.png) | ![Launcher with a list of apps](docs/launcher.png) |
| **Files** | **Settings** |
| ![Files with a folder of documents and a USB stick in the sidebar](docs/files.png) | ![Settings, page Look and wallpaper](docs/settings.png) |
| **Quick settings** | **Lock screen** |
| ![Quick settings above the bar](docs/quick-settings.png) | ![Lock screen with a large clock](docs/lock.png) |

The pictures come from virtual machines.

## Two ways to use it

| | What it is | Start here |
|---|---|---|
| **Bootable system** | A complete operating system. Start it from a USB stick or an ISO file, install it if you like it. | [Bootable system](#bootable-system) |
| **Desktop only** | Adds the desktop to a Linux you already have. Your present desktop stays. | [Desktop only](#desktop-only) |

## Bootable system

**You need** a 64-bit PC with UEFI, 4 GB of memory and Secure Boot switched off, because the image is not signed. Installing takes
an empty partition of 30 GB or more. If BitLocker is on in Windows, save its recovery key before you change Secure Boot.

### 1. Get the ISO

From the [releases page](https://github.com/babumanikanda/Buba-OS/releases) download `buba-os-x86_64.iso`. That one file is the whole
system. To check the download, get `SHA256SUMS` and `buba-check.zip` into the same folder too:

- **Windows:** extract `buba-check.zip` and double-click `buba-check.cmd`
- **Linux:** `sha256sum -c SHA256SUMS`

Version 1.0-beta came in two parts. Do not use it: it does not start from a USB stick.

<details>
<summary>Other ways to get it</summary>

- With [ORAS](https://oras.land): `oras pull ghcr.io/babumanikanda/buba-os:latest`
- Build it on a Linux with Nix: `nix build .#iso`
- The newest untested build: Actions, "Build ISO", Artifacts

</details>

### 2. Start it

The live system starts by itself and installs nothing. Choose one way:

- **With a USB stick** of 8 GB or more: write the `.iso` to it with [balenaEtcher](https://etcher.balena.io) or
  [Rufus](https://rufus.ie) (both of its modes work). **This erases the stick.** With [Ventoy](https://www.ventoy.net) copy the `.iso`
  to the stick. Then restart, open the boot menu (often F12, F9 or Esc) and choose the stick, if there are two lines the one with
  "UEFI". If Windows offers to format the stick, choose Cancel. It does not start? [Look here](#when-something-breaks).
- **Without one:** follow the next section.

### No USB stick

Grub2Win, a boot menu for Windows PCs, can start the ISO file from the hard disk. The file is only read: the live system opens that
drive through a read-only layer, so it cannot write to it.

1. **Check the laptop.** `buba-check` reads the disks, Secure Boot and BitLocker and says what is fine and what is not. If you say
   yes, it also copies the ISO to the right place and puts the code below on the clipboard. It changes nothing else.
2. **Copy the ISO** straight into a drive, for example `C:\buba-os-x86_64.iso`, if `buba-check` has not done it. Not in a folder, same
   name. The drive must not be encrypted by BitLocker, which hides the file from GRUB: `manage-bde -status`, run as administrator,
   must say "Fully Decrypted". An SSD is faster than a hard disk.
3. **Add the menu entry.** In Grub2Win: Manage Boot Menu, Add A New Entry, Type "Custom Code", give it a title, Edit Custom Code,
   paste this, File > Save, File > Exit, then OK, Apply and OK. Do not use "Import ISO", it does not know this ISO.

   ```
   insmod part_gpt
   insmod part_msdos
   insmod ntfs
   insmod fat
   insmod exfat
   insmod iso9660
   insmod loopback
   insmod search_fs_file
   set iso_path=/buba-os-x86_64.iso
   export iso_path
   search --no-floppy --set=isodev --file $iso_path
   if [ -n "$isodev" ] ; then
     loopback buba ($isodev)$iso_path
     set root=(buba)
     configfile /boot/grub/loopback.cfg
   else
     echo "GRUB cannot see $iso_path on any disk. Disks it can see:"
     ls
     sleep 60
   fi
   ```

4. **Restart** Windows. Do not use Shut down: it keeps Windows half asleep on the disk. Choose the entry in the Grub2Win menu.

Leave the ISO file where it is until you have installed or no longer need the live system.

### Install it next to Windows (optional)

The installer formats the one empty partition you choose. It never writes the partition table, the EFI partition or a partition that
holds data.

1. **Back up your files.**
2. **Make room.** In Windows Disk Management shrink a drive by 30 GB or more (60 GB is comfortable: type 61440). Choose "New Simple
   Volume" on the free space, "Do not assign a drive letter" and "Do not format this volume". If Windows wants to convert the disk to
   a dynamic disk, say No and stop: that disk cannot be used this way.
3. **Install.** Start the live system, press Super and open **Install Buba OS**. Its window shows every disk as a picture, as Disk
   Management does, and only empty partitions can be chosen. Then it asks for a user name and password, whether it should download
   **LibreOffice** (340 MB, 1.7 GB on the disk; you can also get it later with "Get LibreOffice"), and for a last yes. A hard disk
   can need half an hour or more. The same without the window: `sudo buba-install` in the terminal.
   ![The installer with a picture of the disk: only the empty partition can be chosen](docs/installer.png)
4. **Add it to the boot menu.** The installer does not touch your PC's boot loader. In Windows add a second Grub2Win entry with
   custom code, the same way as above:

   ```
   insmod part_gpt
   insmod part_msdos
   insmod ext2
   search --no-floppy --set=root --label BUBA_ROOT
   configfile /boot/grub/grub.cfg
   ```

### Remove or update LibreOffice

It lies beside the system, so an update of the system does not change it. Run `buba-office` after such an update to get the newer
one. To remove it: `sudo rm /nix/var/nix/profiles/buba-office*`, and `sudo nix-collect-garbage` gives the space back.

### Change or update the system

The source is in `/etc/nixos`. Edit `nixos/common.nix` and run `sudo nixos-rebuild switch --flake /etc/nixos#buba`. The boot menu
keeps the older versions, so you can undo a bad change by choosing the previous one. This was not tested after an installation yet.
For NVIDIA's own driver see `nixos/nvidia.nix`; it is off, and Linux uses its built-in driver.

## Desktop only

Needs Hyprland 0.55 or later and Quickshell 0.3 or later.

```sh
git clone https://github.com/babumanikanda/Buba-OS ~/Projects/buba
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

Super is the Windows key.

| Key | Does |
|---|---|
| Super | Launcher: apps, files, sums |
| Super+V | Clipboard history |
| Super+A | Quick settings |
| Super+H | Home panel: player, timer, to-do, calendar, notifications |
| Super+Esc | Power menu |
| Super+Enter, E, B, I | Terminal, files, browser, settings |
| Super+Q, M, N | Close, maximise, minimise |
| Super+F, T | Full screen, free window or side by side |
| Super+arrows, Super+Shift+arrows | Move focus, move window |
| Super+1..9, Super+Shift+1..9 | Go to workspace, send window there |
| Super+L | Lock |
| Print, Shift+Print | Screenshot of an area, of the screen |
| **Super+Shift+E** | **Leave the session** |
| Super+Shift+R | Restart the shell |
| Super+Shift+B | Safe mode on or off |

## When something breaks

**The USB stick does not start.**

- Version 1.0-beta could not start from a stick at all. Use 1.1 or later.
- *The stick is not in the boot menu, or "Secure Boot violation":* switch Secure Boot off in the firmware settings (BIOS). Save the
  BitLocker key first. Some laptops also need "USB boot" switched on there.
- *"could not read the rest of itself from the USB stick":* plug the stick straight into the computer, try another port, or write it
  again.

**The screen stays black at the start.** Wait three minutes: if no desktop comes up, the live system says what it knows about the
computer. A photo of that screen in an [issue](https://github.com/babumanikanda/Buba-OS/issues) is what we need to find the reason.
Then restart and choose another line in the menu:

- *without the NVIDIA driver:* for laptops with two graphics chips
- *safe start:* uses no graphics driver at all, so it is slower and has no blur. It shows what it does while it starts. If it stops
  there, send a photo of the last lines.

The installed system has the first choice in its own menu too. For the second one, press `e` on a line there, add the word
`nomodeset` at the end of the line that starts with `linux`, and press Ctrl+X.

**The desktop misbehaves.**

1. `Super+Shift+B`: safe mode, no blur, no animations and no title bars (Super+Q closes a window).
2. `Super+Shift+E`: leave the session. With "Desktop only" you can then choose your old desktop.
3. "Desktop only": `Ctrl+Alt+F3`, log in, then `~/.local/bin/buba restore` puts the replaced configs back.

The shell restarts by itself after a crash. After three crashes in a minute it stops and shows a message.
`buba log` shows the last errors, `buba doctor` reports the hardware, `buba perf` measures idle CPU and memory.

**Known limits**

- NVIDIA graphics were not tested.
- With an external screen connected, the laptop's own screen stays on when you close the lid.
- Bluetooth devices that ask for a code cannot be paired yet.
- There is no printing.
- Windows drives open read-only on purpose. Phones and network folders open in a second program, "Phones and network folders".

Something else wrong? [Report it](https://github.com/babumanikanda/Buba-OS/issues/new?template=bug_report.yml), with your laptop's model.

## Settings

Open **Settings** with Super+I, or from the bar. It saves into two small files that you can also edit yourself:
`~/.config/buba/config.json` (programs, keyboard, screen scale, clock, times and battery limits) and `~/.local/state/buba/state.json`
(theme, wallpaper, window style). Your own Hyprland lines go in `~/.config/buba/user.lua`.

A keyboard layout with a variant is written with a colon: `"keyboard": "us,in:tamilnet"` is English and Tamil. Alt+Shift changes between them.

## For developers

<details>
<summary>Where things are</summary>

| Path | What |
|---|---|
| `hypr/` | compositor, idle and lock config |
| `shell/theme`, `shell/kit` | colours, springs, glass shader, buttons, tiles, sliders |
| `shell/files.qml`, `shell/files`, `bin/buba-fs` | the Files app, and the script that does its disk work |
| `shell/settings.qml`, `shell/settings` | the Settings app, one file per page |
| `shell/bar`, `shell/pill`, `shell/panels`, `shell/services` | what you see, and the data behind it |
| `bin/buba` | start, stop, safe mode, restore, doctor |
| `systemd/`, `session/` | user services and the login screen entry |
| `login/` | SDDM theme and boot splash |
| `flake.nix`, `nixos/` | the bootable system and its disk installer |
| `tests/run.sh` | checks that need no desktop |
| `tests/usb.sh` | starts an ISO as a USB stick in a virtual machine |
| `tests/install.sh` | installs an ISO in a virtual machine and starts the installed system |
| `tools/` | the Windows check, the release script, scripts that made the wallpapers and the icon file |

</details>

- [CONTRIBUTING.md](CONTRIBUTING.md) explains how to report a problem or send a change.
- `tests/run.sh` runs the checks that need no desktop.
- `qs -p shell/test.qml` opens the kit test page.
- `tests/usb.sh FILE.iso raw` (or `copied`, `other`, `ventoy`) checks that an ISO starts from a stick written that way. The Build ISO
  workflow runs it for every image.
- After editing `shell/kit/glass.frag`, rebuild it with
  `qsb --glsl "300 es,120,150" --hlsl 50 --msl 12 -o glass.frag.qsb glass.frag`.
- [docs/RELEASE.md](docs/RELEASE.md) explains how a release is made.

## Credits

Icons: [Lucide](https://lucide.dev), ISC licence, see `shell/assets/icons/LICENSE`. The glass idea was inspired by the
Smooth shell for Windows; no code or artwork of it is used. Wallpapers are drawn by `tools/make_wallpapers.py`.

## License

The code in this repository is under the [MIT License](LICENSE), copyright 2026 Babumanikanda. The Lucide icons keep
their ISC licence.

The ISO also contains many programs by other people, such as the Linux kernel, systemd, Hyprland, Quickshell and Firefox.
Each keeps its own licence. They come from the nixpkgs snapshot named in `flake.lock`, which records the exact source of
every package. Buba OS is based on NixOS. It is not made or endorsed by the NixOS project.
