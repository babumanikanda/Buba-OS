# NVIDIA's own driver. Off by default: Linux then uses its built-in one (nouveau) and nothing below applies.
# To turn it on, add this line to /etc/nixos/nixos/installed.nix and rebuild. It needs the internet, because the
# driver is downloaded and then compiled on the laptop.
#
#     buba.nvidia.enable = true;
#
# If the screen stays black afterwards, choose the line "without the NVIDIA driver" in the boot menu.
{ config, lib, ... }:
{
  options.buba.nvidia.enable = lib.mkEnableOption "NVIDIA's own driver in place of nouveau";

  config = lib.mkIf config.buba.nvidia.enable {
    # The only non-free programs this allows.
    nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "nvidia-x11" "nvidia-settings" "nvidia-kernel-modules" ];

    services.xserver.videoDrivers = [ "modesetting" "nvidia" ];   # also what turns the driver on without X11
    hardware.nvidia = {
      modesetting.enable = true;                # Wayland needs it
      powerManagement.enable = true;            # keep the picture in memory during sleep
      open = lib.mkDefault true;                # NVIDIA's open kernel part: right for GTX 16, RTX and later
    };

    # Older chips (GTX 900 and 1000, MX150 to MX350) are no longer in the current driver. Add for them:
    #
    #     hardware.nvidia.open = false;
    #     hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
    #
    # Laptops that also have Intel or AMD graphics: the desktop runs on that chip. To start single programs on the
    # NVIDIA one with `nvidia-offload program`, add the addresses of both, which differ from laptop to laptop.
    # `lspci -D | grep -E "VGA|3D|Display"` shows them in hexadecimal; write them in decimal: 0000:01:00.0 is "PCI:1@0:0:0".
    #
    #     hardware.nvidia.prime = {
    #       offload = { enable = true; enableOffloadCmd = true; };
    #       intelBusId = "PCI:0@0:2:0";         # for AMD: amdgpuBusId
    #       nvidiaBusId = "PCI:1@0:0:0";
    #     };
  };
}
