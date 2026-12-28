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
    name = "buba-install"; desktopName = "Install Buba OS"; icon = "buba";
    exec = "foot --hold --title=\"Install Buba OS\" sudo buba-install"; categories = [ "System" ];
  };

  # `configfile` this from another GRUB, with iso_path set and exported. isoboot is what the ISO's own menu
  # adds to the kernel options; it is exported because submenus do not see plain variables.
  loopbackCfg = pkgs.writeText "loopback.cfg" ''
    set isoboot="findiso=$iso_path"
    export isoboot
    configfile /EFI/BOOT/grub.cfg
  '';

  # The base system and the one of every extra line in the start menu.
  systemNames = pkgs.writeText "buba-system.txt" (lib.concatMapStrings (c: "${c.system.build.toplevel}\n")
    ([ config ] ++ map (s: s.configuration) (lib.attrValues config.specialisation)));
in {
  imports = [ "${modulesPath}/installer/cd-dvd/iso-image.nix" "${modulesPath}/profiles/all-hardware.nix" ];
  options.buba.installedSystem = lib.mkOption { type = lib.types.package; description = "System that the installer copies to the disk."; };

  config = {
    isoImage = {
      volumeID = "BUBA_OS";
      makeEfiBootable = true;
      makeUsbBootable = true;
      squashfsCompression = "zstd -Xcompression-level 19";   # 8 % smaller than 15, and as quick to read
      storeContents = [ config.buba.installedSystem ];
      appendToMenuLabel = " live";
      grubTheme = config.buba.bootTheme;
      splashImage = lightPicture;
      efiSplashImage = lightPicture;
    };
    isoImage.contents = [
      { source = loopbackCfg; target = "/boot/grub/loopback.cfg"; }
      # The ISO import of Grub2Win looks for a kernel with this name. NixOS calls it bzImage.
      { source = "${config.boot.kernelPackages.kernel}/${config.system.boot.loader.kernelFile}"; target = "/boot/vmlinuz"; }
      # find-iso.sh recognises the image that belongs to the running kernel by this list.
      { source = systemNames; target = "/buba-system.txt"; }
      # Ventoy changes the initrd of every system it does not know. This file asks it not to: find-iso.sh finds the ISO by itself.
      { source = pkgs.writeText "ventoy.dat" "Buba OS finds its own ISO file on a Ventoy stick.\n"; target = "/ventoy.dat"; }
    ];

    # A second line in the start menu, for laptops where the NVIDIA chip leaves the screen black.
    # The next step is in the same menu: Options, "No modesetting", which uses no graphics driver at all.
    specialisation.no-nvidia.configuration = {
      isoImage.configurationName = "without the NVIDIA driver";
      boot.kernelParams = [ "modprobe.blacklist=nouveau" ];
    };

    # The normal start looks for the volume label BUBA_OS. find-iso.sh gives that name to the image where it is missing.
    # The type is "auto" because Rufus, in the mode it recommends, copies the files to a FAT32 stick: that is no iso9660.
    fileSystems."/iso" = lib.mkImageMediaOverride { fsType = lib.mkForce "auto"; options = [ "ro" "x-systemd.device-timeout=3min" ]; };
    boot.initrd.availableKernelModules = [ "ntfs3" "exfat" "vfat" "nls_cp437" "nls_iso8859_1" "nls_utf8" "ext4" ];
    boot.initrd.systemd.services.buba-find-iso = {
      description = "Find the Buba OS image on a disk";
      wantedBy = [ "initrd.target" ];
      after = [ "systemd-udevd.service" "systemd-modules-load.service" ];
      before = [ "sysroot-iso.mount" ];
      unitConfig.DefaultDependencies = false;
      serviceConfig = { Type = "oneshot"; RemainAfterExit = true; TimeoutStartSec = "infinity"; };
      script = builtins.readFile ./find-iso.sh;
    };

    # The boot menu of the image has its own copy of the initrd (the small system that starts the real one). The live
    # system never writes a boot menu, so it needs no second one inside: 50 MB less. This is the last step of building
    # the system folder, and what it replaces would write boot.json, a list for boot menus that names the initrd again.
    boot.bootspec.writer = lib.mkForce "rm $out/initrd";

    image.baseName = lib.mkForce "buba-os-x86_64";

    users.users.buba = { isNormalUser = true; description = "Buba"; initialHashedPassword = ""; extraGroups = [ "wheel" "video" "input" "networkmanager" ]; };
    security.sudo.wheelNeedsPassword = false;
    # The live user has no password to type, so opening a drive in Files must not ask for one. Windows drives open read-only.
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (/^org\.freedesktop\.udisks2\.(filesystem-mount|filesystem-mount-system|filesystem-unmount-others|eject-media|power-off-drive)$/.test(action.id) && subject.local && subject.active && subject.isInGroup("wheel")) return "yes";
      });
    '';
    services.displayManager.autoLogin = { enable = true; user = "buba"; };
    systemd.user.services.buba-idle.enable = false;   # a live session has no password to unlock with
    environment.systemPackages = [ installer menuEntry ];
  };
}
