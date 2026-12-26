# The system that `buba-install` puts on the disk. It is built ahead of time, so installing needs no internet.
{ config, modulesPath, ... }:
{
  imports = [ "${modulesPath}/profiles/all-hardware.nix" ];
  fileSystems."/" = { device = "/dev/disk/by-label/BUBA_ROOT"; fsType = "ext4"; };

  # Write a GRUB menu into /boot/grub on our own partition, and install no bootloader anywhere.
  # Grub2Win opens that menu. The EFI partition is neither mounted nor written.
  boot.loader.grub = { enable = true; device = "nodev"; efiSupport = false; useOSProber = false; configurationLimit = 8; theme = null; splashImage = config.buba.menuPicture; };
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.timeout = 2;

  # The person's account is created by the installer.
  users.mutableUsers = true;
}
