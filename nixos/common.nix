# What the live USB system and the installed system share.
{ pkgs, lib, ... }:
let
  buba = pkgs.callPackage ./package.nix { };
  bootTheme = pkgs.callPackage ./boot-theme.nix { };
  menuPicture = pkgs.runCommand "buba-menu.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    magick ${../wallpapers/dusk.png} -resize 1920x1080! -fill black -colorize 45% -strip PNG24:$out
  '';
in {
  imports = [ ./small.nix ./office.nix ];
  options.buba.menuPicture = lib.mkOption { type = lib.types.package; default = menuPicture; description = "Background of the boot menus."; };
  options.buba.bootTheme = lib.mkOption { type = lib.types.package; default = bootTheme; description = "Look of the boot menus."; };
  config = {
  system.nixos.distroName = "Buba OS";
  system.nixos.label = buba.version;           # in the boot menu, instead of the long number of the NixOS snapshot
  system.nixos.extraOSReleaseArgs.PRETTY_NAME = "Buba OS ${buba.version}";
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
  services.journald.settings.Journal.SystemMaxUse = "200M";     # the log could take 4 GB of the disk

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
  fonts.packages = with pkgs; [ inter jetbrains-mono noto-fonts noto-fonts-color-emoji noto-fonts-cjk-sans dejavu_fonts liberation_ttf ];
  # Inter has no Indian scripts. Without the names here fontconfig takes a serif font for Tamil.
  fonts.fontconfig.defaultFonts =
    let indian = map (s: "Noto Sans ${s}") [ "Tamil" "Devanagari" "Malayalam" "Telugu" "Kannada" "Bengali" "Gujarati" "Gurmukhi" "Oriya" ]; in
    { sansSerif = [ "Inter" "Noto Sans" ] ++ indian; monospace = [ "JetBrains Mono" "Noto Sans Mono" ] ++ indian; };
  environment.etc."xdg/foot/foot.ini".source = ../config/foot.ini;

  # What a double click in Files opens. GTK's `gio` reads this list too.
  xdg.mime.defaultApplications =
    let to = app: types: lib.genAttrs types (_: app); in
    to "buba.files.desktop" [ "inode/directory" ]
    // to "org.gnome.Loupe.desktop" [ "image/png" "image/jpeg" "image/webp" "image/gif" "image/svg+xml" "image/bmp" "image/tiff" "image/avif" "image/heic" ]
    // to "mpv.desktop" [ "video/mp4" "video/x-matroska" "video/webm" "video/quicktime" "video/x-msvideo" "audio/mpeg" "audio/flac" "audio/ogg" "audio/x-wav" "audio/mp4" "audio/x-opus+ogg" ]
    // to "org.gnome.TextEditor.desktop" [ "text/plain" "text/markdown" "application/json" "application/xml" "text/x-csrc" "text/x-python" "text/x-arduino" "application/x-shellscript" ]
    // to "firefox.desktop" [ "application/pdf" "text/html" "x-scheme-handler/http" "x-scheme-handler/https" ]
    // to "org.gnome.FileRoller.desktop" [ "application/zip" "application/x-7z-compressed" "application/vnd.rar" "application/x-tar" "application/gzip" "application/x-compressed-tar" "application/x-xz-compressed-tar" "application/zstd" ];

  environment.systemPackages = with pkgs; [
    buba quickshell hypridle hyprsunset
    grim slurp wl-clipboard cliphist brightnessctl libnotify playerctl xdg-utils xdg-user-dirs
    foot nautilus firefox gnome-text-editor gnome-calculator loupe file-roller (mpv.override { youtubeSupport = false; }) networkmanagerapplet
    adw-gtk3 papirus-icon-theme adwaita-icon-theme kdePackages.qtsvg kdePackages.qtimageformats
    glib     # `gio`, for the bin and for opening files
    gitMinimal pciutils usbutils
    # Names that say what a program does, and no lines in the launcher for things nobody opens by hand.
    # Our own Files is the file manager; Nautilus stays for what ours cannot do yet.
    (lib.hiPrio (runCommand "launcher-names" { } ''
      out=$out/share/applications
      mkdir -p $out
      called() { sed -e '/^Name\[/d' -e "0,/^Name=.*/s//Name=$2/" "$1" >"$out/$(basename "$1")"; }
      hidden() { sed -e 's/^\[Desktop Entry\]$/&\nNoDisplay=true/' "$1" >"$out/$(basename "$1")"; }
      called ${nautilus}/share/applications/org.gnome.Nautilus.desktop "Phones and network folders"
      called ${foot}/share/applications/foot.desktop "Terminal"
      called ${mpv}/share/applications/mpv.desktop "Video and music player"
      called ${file-roller}/share/applications/org.gnome.FileRoller.desktop "Archives"
      hidden ${foot}/share/applications/footclient.desktop
      hidden ${foot}/share/applications/foot-server.desktop
      hidden ${networkmanagerapplet}/share/applications/nm-connection-editor.desktop
    ''))
  ];
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  };
}
