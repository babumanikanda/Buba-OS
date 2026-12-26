Buba OS is a Linux system with a floating glass desktop, based on NixOS and Hyprland. It starts from a USB stick or from the ISO file on your hard disk, and it can be installed next to Windows.

> **This is a beta.** It has run in virtual machines only, not yet on a real laptop. Back up your files before you install.

## Download

A file on GitHub must be smaller than 2 GB, so the ISO comes in two parts.

1. Download `buba-os-x86_64.iso.001`, `buba-os-x86_64.iso.002`, `SHA256SUMS` and `buba-check.zip` into one folder.
2. **Windows:** right-click `buba-check.zip`, choose Extract All, and double-click `buba-check.cmd`. It joins the parts, checks the result and says whether your laptop is ready. To join them by hand, open a command window in that folder and run `copy /b buba-os-x86_64.iso.001 + buba-os-x86_64.iso.002 buba-os-x86_64.iso`

   **Linux and macOS:** `cat buba-os-x86_64.iso.00? > buba-os-x86_64.iso`
3. Start it: [from a USB stick or without one](https://github.com/@REPOSITORY@#bootable-system), and [install it next to Windows](https://github.com/@REPOSITORY@#install-it-next-to-windows-optional).

SHA-256 of the joined ISO: `@SHA256@`

The same ISO in one piece is a GitHub package. With [ORAS](https://oras.land) installed: `oras pull @PACKAGE@:@VERSION@`

## What is in it

- Glass bar, and one pill that grows into a home panel, launcher, clipboard history and power menu
- Quick settings, notifications, lock screen, matching login screen and boot splash
- Light and dark theme with an accent colour taken from the wallpaper
- Firefox, files, terminal, text editor, calculator, picture and video viewer
- An installer that formats one empty partition you choose, and leaves the partition table and the EFI partition alone

## What it needs

A 64-bit PC with UEFI, 4 GB of memory, 30 GB of empty disk space to install, and Secure Boot switched off.

## What was tested

In virtual machines: starting the ISO file through the boot menu of Grub2Win 3.0.5.6 from a disk with an old MBR partition table, installing to a second partition of such a disk, starting the installed system through the same menu and logging in. The other partition and the partition table were identical before and after.

## Known limits

- After installing you add the system to an existing GRUB menu yourself, for example Grub2Win. The README has the text to paste.
- NVIDIA graphics use the open driver that comes with Linux, and were not tested. If the screen stays black, choose the menu line that ends in "without the NVIDIA driver".
- With an external screen connected, the laptop's own screen stays on when you close the lid.
- Bluetooth devices that ask for a code cannot be paired yet. There is no printing.

## Source and licences

- Buba OS code: MIT. This ISO was built from commit @COMMIT@. The commit of the release tag holds the same system; only texts and tools differ.
- Everything else keeps its own licence. The exact nixpkgs snapshot is in `flake.lock`, which records the source of every package. If you need the source of a GPL program from this ISO and cannot get it that way, open an issue and we will provide it.
- Based on NixOS. Not made or endorsed by the NixOS project.
