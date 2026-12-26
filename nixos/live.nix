# The USB stick: boots straight into the desktop and changes nothing on the computer.
{ config, lib, pkgs, modulesPath, ... }:
let
  installer = pkgs.writeShellApplication {
    name = "buba-install";
    runtimeInputs = with pkgs; [ util-linux e2fsprogs nixos-install-tools coreutils gnused gawk shadow nix ];
    text = ''
      SYSTEM=${config.buba.installedSystem}
      SOURCE=${../.}
    '' + builtins.readFile ./buba-install.sh;
  };
  # NixOS writes this menu in black letters, so it gets the light wallpaper.
  lightPicture = pkgs.runCommand "buba-menu-light.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    magick ${../wallpapers/dawn.png} -resize 1920x1080! -fill white -colorize 25% -strip PNG24:$out
  '';
  menuEntry = pkgs.makeDesktopItem {
    name = "buba-install"; desktopName = "Install Buba OS"; icon = "system-software-install";
    exec = "foot --hold --title=\"Install Buba OS\" sudo buba-install"; categories = [ "System" ];
  };

  # `configfile` this from another GRUB, with iso_path set and exported. isoboot is what the ISO's own menu
  # adds to the kernel options; it is exported because submenus do not see plain variables.
  loopbackCfg = pkgs.writeText "loopback.cfg" ''
    set isoboot="findiso=$iso_path"
    export isoboot
    configfile /EFI/BOOT/grub.cfg
  '';
in {
  imports = [ "${modulesPath}/installer/cd-dvd/iso-image.nix" "${modulesPath}/profiles/all-hardware.nix" ];
  options.buba.installedSystem = lib.mkOption { type = lib.types.package; description = "System that the installer copies to the disk."; };

  config = {
    isoImage = {
      volumeID = "BUBA_OS";
      makeEfiBootable = true;
      makeUsbBootable = true;
      squashfsCompression = "zstd -Xcompression-level 15";
      storeContents = [ config.buba.installedSystem ];
      appendToMenuLabel = " live";
      grubTheme = null;
      splashImage = lightPicture;
      efiSplashImage = lightPicture;
    };
    isoImage.contents = [
      { source = loopbackCfg; target = "/boot/grub/loopback.cfg"; }
      # The ISO import of Grub2Win looks for a kernel with this name. NixOS calls it bzImage.
      { source = "${config.boot.kernelPackages.kernel}/${config.system.boot.loader.kernelFile}"; target = "/boot/vmlinuz"; }
    ];

    # A second line in the start menu, for laptops where the NVIDIA chip leaves the screen black.
    # The next step is in the same menu: Options, "No modesetting", which uses no graphics driver at all.
    specialisation.no-nvidia.configuration = {
      isoImage.configurationName = "without the NVIDIA driver";
      boot.kernelParams = [ "modprobe.blacklist=nouveau" ];
    };

    # Without a USB stick: the ISO is a file on a disk, and GRUB passes findiso=/name.iso.
    # Once the file is attached as a loop device, the normal start finds it by its volume label.
    fileSystems."/iso" = lib.mkImageMediaOverride { options = [ "x-systemd.device-timeout=3min" ]; };
    boot.initrd.availableKernelModules = [ "ntfs3" "exfat" "vfat" "nls_cp437" "nls_iso8859_1" "nls_utf8" "ext4" ];
    boot.initrd.systemd.services.buba-find-iso = {
      description = "Find the Buba OS image on a disk";
      wantedBy = [ "initrd.target" ];
      after = [ "systemd-udevd.service" "systemd-modules-load.service" ];
      before = [ "sysroot-iso.mount" ];
      unitConfig = { DefaultDependencies = false; ConditionKernelCommandLine = [ "|findiso" "|iso-scan/filename" ]; };   # | means: one is enough
      serviceConfig = { Type = "oneshot"; RemainAfterExit = true; TimeoutStartSec = "infinity"; };
      script = builtins.readFile ./find-iso.sh;
    };

    image.baseName = lib.mkForce "buba-os-x86_64";

    users.users.buba = { isNormalUser = true; description = "Buba"; initialHashedPassword = ""; extraGroups = [ "wheel" "video" "input" "networkmanager" ]; };
    security.sudo.wheelNeedsPassword = false;
    services.displayManager.autoLogin = { enable = true; user = "buba"; };
    systemd.user.services.buba-idle.enable = false;   # a live session has no password to unlock with
    environment.systemPackages = [ installer menuEntry ];
  };
}
