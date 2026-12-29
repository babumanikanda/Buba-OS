# The system that `buba-install` puts on the disk. It is built ahead of time, so installing needs no internet.
{ config, pkgs, modulesPath, ... }:
{
  imports = [ "${modulesPath}/profiles/all-hardware.nix" ./nvidia.nix ];
  fileSystems."/" = { device = "/dev/disk/by-label/BUBA_ROOT"; fsType = "ext4"; options = [ "noatime" ]; };   # reading a file then writes nothing

  # Write a GRUB menu into /boot/grub on our own partition, and install no bootloader anywhere.
  # Grub2Win opens that menu. The EFI partition is neither mounted nor written.
  boot.loader.grub = { enable = true; device = "nodev"; efiSupport = false; useOSProber = false; configurationLimit = 8; theme = config.buba.bootTheme; splashImage = config.buba.menuPicture; };
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.timeout = 5;

  # A second line in that menu, for laptops where the NVIDIA chip leaves the screen black. Same system, one more kernel
  # option. Each such line makes a rebuild need about 500 MB more memory, so there is only this one. If the screen is
  # still black: press e on a line, add the word nomodeset at the end of the line that starts with "linux", press Ctrl+X.
  specialisation.no-nvidia.configuration = {
    boot.loader.grub.configurationName = "without the NVIDIA driver";
    boot.kernelParams = [ "modprobe.blacklist=nouveau,nvidia,nvidia_modeset,nvidia_drm,nvidia_uvm" ];
  };

  environment.systemPackages = [
    config.buba.office
    (pkgs.makeDesktopItem {
      name = "buba-office"; desktopName = "Get LibreOffice"; icon = "libreoffice-startcenter";
      comment = "Download Writer, Calc and Impress"; keywords = [ "office" "word" "excel" "powerpoint" "document" ];
      exec = "foot --hold --title=\"Get LibreOffice\" buba-office"; categories = [ "Office" ];
    })
  ];

  # The person's account is created by the installer.
  users.mutableUsers = true;
}
