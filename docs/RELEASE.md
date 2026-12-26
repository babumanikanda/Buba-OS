# Release texts

Copy these when publishing. Replace the parts in capitals. Do not publish before the ISO has run on a real laptop.

## Short description (SourceForge summary)

A bootable Linux system with a floating glass desktop, based on NixOS and Hyprland.

## Release notes: Buba OS 1.0 Beta

Buba OS is a Linux system that starts from a USB stick or an ISO file and can be installed next to Windows.

**What is in it**

- Glass bar, and one pill that grows into a home panel, launcher, clipboard history and power menu
- Quick settings, notifications, lock screen, matching login screen and boot splash
- Light and dark theme with an accent colour taken from the wallpaper
- An installer that formats one empty partition you choose, and leaves the partition table and EFI partition alone

**This is a beta.** Back up your files before you install. Tested in a virtual machine and on: LIST THE REAL LAPTOPS HERE.

**Needs** a 64-bit PC with UEFI, 30 GB of empty disk space to install, and Secure Boot switched off.

**Known limits**

- After installing you add the system to an existing GRUB menu yourself, for example Grub2Win. See the README.
- NVIDIA graphics use the open driver that comes with Linux. NOT TESTED YET, UPDATE THIS LINE.

**Check your download:** SHA-256 `PASTE THE LINE FROM SHA256SUMS`

**Source and licences**

- Buba OS code: MIT, https://github.com/babumanikanda/Buba-OS, TAG OF THIS RELEASE
- Everything else keeps its own licence. The exact nixpkgs snapshot is in `flake.lock`, which records the source of every
  package. If you need the source of a GPL program from this ISO and cannot get it that way, open an issue and we will provide it.
- Based on NixOS. Not made or endorsed by the NixOS project.
