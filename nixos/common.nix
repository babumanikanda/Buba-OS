# What the live USB system and the installed system share.
{ pkgs, lib, ... }:
let
  buba = pkgs.callPackage ./package.nix { };
  menuPicture = pkgs.runCommand "buba-menu.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    magick ${../wallpapers/dusk.png} -resize 1920x1080! -fill black -colorize 45% -strip PNG24:$out
  '';
in {
  options.buba.menuPicture = lib.mkOption { type = lib.types.package; default = menuPicture; description = "Background of the boot menus."; };
  config = {
  system.nixos.distroName = "Buba OS";
  system.stateVersion = "26.11";
  networking.hostName = lib.mkDefault "buba";
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  documentation = { nixos.enable = false; doc.enable = false; info.enable = false; };
  services.speechd.enable = false;         # 700 MB of voices that nothing here uses

  # --- start-up: quiet, with our splash
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.plymouth = { enable = true; theme = "buba"; themePackages = [ buba ]; };
  boot.kernelParams = [ "quiet" "splash" "plymouth.use-simpledrm" ];   # draw on the firmware's screen until the GPU driver is up
  boot.initrd.availableKernelModules = [
    "virtio_gpu"   # the same for virtual machines
    "vmd"          # many Intel laptops (11th generation and later) hide their disks behind this controller
  ];
  boot.consoleLogLevel = 3;
  zramSwap.enable = true;

  # --- slow hard disks: let the desktop read while something else writes, and compress unused memory
  # instead of dropping program files that would have to be read from the disk again
  hardware.block.defaultSchedulerRotational = "bfq";
  boot.kernel.sysctl = { "vm.swappiness" = 150; "vm.page-cluster" = 0; };

  # --- hardware
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;   # bug fixes for the processor, loaded first; the other maker's file is ignored
  hardware.cpu.amd.updateMicrocode = true;
  hardware.graphics.enable = true;
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];   # video decoding on Intel; Mesa already has it for AMD
  hardware.bluetooth.enable = true;
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  services.pipewire = { enable = true; pulse.enable = true; alsa.enable = true; };
  security.rtkit.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  # A short press opens our power menu (hypr/buba.lua) instead of switching off at once. Holding it still shuts down.
  services.logind.settings.Login = { HandlePowerKey = "ignore"; HandlePowerKeyLongPress = "poweroff"; };
  services.udisks2 = {
    enable = true;
    # Windows drives open read-only in the file manager. Writing to them while Windows sleeps can damage them.
    settings."mount_options.conf".defaults = {
      "ntfs:ntfs3_defaults" = "uid=$UID,gid=$GID,ro";
      "ntfs:ntfs_defaults" = "uid=$UID,gid=$GID,ro";
    };
  };
  services.gvfs.enable = true;
  services.fwupd.enable = false;   # firmware updates write to the EFI partition

  # --- login and desktop
  services.displayManager = {
    sddm = { enable = true; wayland.enable = true; theme = "buba"; };
    sessionPackages = [ buba ];
    defaultSession = "buba";
  };
  programs.hyprland.enable = true;
  programs.hyprlock.enable = true;
  programs.dconf.enable = true;
  security.polkit.enable = true;
  systemd.packages = [ buba ];

  time.timeZone = lib.mkDefault "Asia/Kolkata";
  time.hardwareClockInLocalTime = true;    # Windows keeps the clock this way
  i18n.defaultLocale = lib.mkDefault "en_IN";
  fonts.packages = with pkgs; [ inter noto-fonts noto-fonts-color-emoji ];

  environment.systemPackages = with pkgs; [
    buba quickshell hypridle hyprsunset
    grim slurp wl-clipboard cliphist brightnessctl libnotify playerctl xdg-utils xdg-user-dirs
    foot nautilus firefox gnome-text-editor gnome-calculator loupe file-roller (mpv.override { youtubeSupport = false; }) networkmanagerapplet
    adw-gtk3 papirus-icon-theme adwaita-icon-theme kdePackages.qtsvg
    git pciutils usbutils
  ];
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  };
}
