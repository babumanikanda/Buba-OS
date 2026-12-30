Buba OS is a Linux system with a floating glass desktop, based on NixOS and Hyprland. It starts from a USB stick or from the ISO file on your hard disk, and it can be installed next to Windows.

> **This is a beta.** It has run in virtual machines only, not yet on a real laptop. Back up your files before you install.

## New in this version

- **The installer has a window of its own**, with a picture of the disk, your account, LibreOffice, a last check and the progress. No
  terminal any more.
- **Maximise always does something.** A window that is alone on the screen filled it already, so the button seemed dead. It now becomes
  a smaller free window, and the next click fills the screen.
- **Settings shows the Wi-Fi networks around you.** It started looking before the adapter was known, and found nothing.

## New in 1.1-beta

- **One ISO file.** No more parts to join: the image is a quarter smaller. It leaves out firmware for phones, ARM boards and data
  centre cards, and old versions of Intel Wi-Fi firmware.
- **USB sticks start again.** 1.0-beta stopped with "could not find the file" on every stick. Now sticks written with balenaEtcher,
  Rufus (both modes) and Ventoy start, with UEFI and with the older BIOS.
- **Files**, our own file manager, with USB sticks, search, thumbnails, drag and drop and a bin
- **Settings**, with ten pages from Wi-Fi to keyboard layouts
- **Minimise, maximise and close** on every window, on the right or on the left, and free windows next to the side by side style
- **LibreOffice** as a download while you install, or later from the launcher
- **Less work for the laptop.** The bar no longer draws all the time while nothing happens. On battery the glass gets lighter by itself,
  and a low battery switches to the power saver. Installing reads far less from the stick.
- **Safe start** in the menu, without any graphics driver, and a screen that says what is known when the desktop does not come up
- Pinned programs, tooltips and menus in the bar, a welcome panel, a new boot menu, and a terminal in the same look
- Documents, Downloads and the other usual folders are there from the start

## Download

1. Download `buba-os-x86_64.iso`. That one file is the whole system.
2. If you like, check it. **Windows:** download `SHA256SUMS` and `buba-check.zip` into the same folder, right-click the zip, choose Extract All, and double-click `buba-check.cmd`. It also says whether your laptop is ready. **Linux:** `sha256sum -c SHA256SUMS`
3. Start it: [from a USB stick or without one](https://github.com/@REPOSITORY@#bootable-system), and [install it next to Windows](https://github.com/@REPOSITORY@#install-it-next-to-windows-optional).

SHA-256 of the ISO: `@SHA256@`

The same ISO is a GitHub package too. With [ORAS](https://oras.land) installed: `oras pull @PACKAGE@:@VERSION@`

## What is in it

- Glass bar, and one pill that grows into a home panel, launcher, clipboard history and power menu
- Quick settings, notifications, lock screen, matching login screen and boot splash
- Light and dark theme with an accent colour taken from the wallpaper
- Files and Settings, made for this desktop
- Firefox, terminal, text editor, calculator, picture and video viewer
- An installer that formats one empty partition you choose, and leaves the partition table and the EFI partition alone

## What it needs

A 64-bit PC with UEFI, 4 GB of memory, 30 GB of empty disk space to install, and Secure Boot switched off.

## What was tested

In virtual machines: starting the ISO from a USB stick written in four ways (raw, files copied to FAT32, another stick name, Ventoy 1.1.12), with UEFI and with BIOS; starting the ISO file from an NTFS drive with the GRUB code of the README; installing to an empty partition next to an EFI and an NTFS partition, starting the installed system with the GRUB code of the README and logging in. The other partitions and the partition table were identical before and after. The Windows program of Grub2Win itself was not run. No real laptop was used.

## Known limits

- After installing you add the system to an existing GRUB menu yourself, for example Grub2Win. The README has the text to paste.
- NVIDIA graphics use the open driver that comes with Linux, and were not tested. If the screen stays black, choose the menu line that ends in "without the NVIDIA driver", or "safe start".
- With an external screen connected, the laptop's own screen stays on when you close the lid.
- Bluetooth devices that ask for a code cannot be paired yet. There is no printing.

## Source and licences

- Buba OS code: MIT. This ISO was built from commit @COMMIT@. The commit of the release tag holds the same system; only texts and tools differ.
- Everything else keeps its own licence. The exact nixpkgs snapshot is in `flake.lock`, which records the source of every package. If you need the source of a GPL program from this ISO and cannot get it that way, open an issue and we will provide it.
- Based on NixOS. Not made or endorsed by the NixOS project.
