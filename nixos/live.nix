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
    image.baseName = lib.mkForce "buba-os-x86_64";

    users.users.buba = { isNormalUser = true; description = "Buba"; initialHashedPassword = ""; extraGroups = [ "wheel" "video" "input" "networkmanager" ]; };
    security.sudo.wheelNeedsPassword = false;
    services.displayManager.autoLogin = { enable = true; user = "buba"; };
    systemd.user.services.buba-idle.enable = false;   # a live session has no password to unlock with
    environment.systemPackages = [ installer menuEntry ];
  };
}
