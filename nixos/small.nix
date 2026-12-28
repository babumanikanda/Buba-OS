# Keeps the image below 2 GiB, the most GitHub takes for one file of a release, so the ISO needs no parts.
# It leaves out what a PC cannot use. To see what takes the space:
#   nix path-info -rs .#nixosConfigurations.live.config.system.build.toplevel | sort -k2 -n
{ lib, ... }:
let
  # Firmware is the small program that a chip gets from its driver at every start. Linux ships it for everything it runs
  # on, and a third of the image was that. These folders belong to phones, ARM boards and data centre cards.
  notInAPc = [
    "mellanox"        # data centre switches
    "mrvl/prestera"   # the same; the Wi-Fi chips of Marvell are in mrvl/ itself and stay
    "netronome" "qed" # server network cards
    "dpaa2"           # ARM boards
  ];

  trim = pkgs: full: pkgs.runCommand full.name {
    inherit (full) pname version meta;
    nativeBuildInputs = [ pkgs.kmod ];
    modules = pkgs.linuxPackages_latest.kernel.modules;
  } ''
    cp -r --no-preserve=mode ${full} $out
    cd $out/lib/firmware
    rm -r ${toString notInAPc}
    # Snapdragon phones and ARM laptops. Only sdx* is for PCs: modems for a SIM card.
    find qcom -mindepth 1 -maxdepth 1 ! -name 'sdx*' -exec rm -r {} +

    # Intel Wi-Fi comes with up to 17 versions for one chip. The driver asks for the newest first, so two are enough.
    ls intel/iwlwifi | sed -nE 's/-c?[0-9]+\.ucode$//p' | sort -u | while read -r chip; do
      ls intel/iwlwifi | grep -xE "$chip-c?[0-9]+\.ucode" | sort -V | head -n -2 | while read -r old; do rm -f "$old" "intel/iwlwifi/$old"; done
    done

    # Equal files are links to one of them. Where that one is gone, the file itself takes the place of the link.
    find . -xtype l | while read -r link; do
      target=$(realpath -m --relative-to=. "$link")
      case $target in qcom/*) rm "$link" ;; *) rm "$link"; cp --no-preserve=mode "${full}/lib/firmware/$link" "$link" ;; esac
    done

    # Every file that a driver of our kernel names must still be there, apart from the folders above.
    find $modules -name '*.ko*' -print0 | xargs -0 -n 50 modinfo -F firmware | sort -u >$TMPDIR/asked
    [ "$(wc -l <$TMPDIR/asked)" -gt 1000 ]
    while read -r file; do
      [ ! -e "${full}/lib/firmware/$file" ] || [ -e "$file" ] || case $file in
        ${lib.concatMapStringsSep "|" (d: "${d}/*") notInAPc}) ;;
        *) echo "A driver asks for this file, and it was removed: $file"; exit 1 ;;
      esac
    done <$TMPDIR/asked
  '';
in {
  nixpkgs.overlays = [ (final: prev: {
    linux-firmware = trim prev prev.linux-firmware;
    # The icons name KDE's icon theme as their second choice, which brings the building tools of Qt and GTK along.
    papirus-icon-theme = prev.papirus-icon-theme.overrideAttrs {
      propagatedBuildInputs = [ prev.hicolor-icon-theme ];
      postPatch = "sed -i -E 's/^Inherits=breeze(-dark)?,/Inherits=Adwaita,/' Papirus*/index.theme";
    };
    # Only the program itself. The scripts next to it want three other launchers.
    cliphist = prev.runCommand prev.cliphist.name { inherit (prev.cliphist) meta; } "install -D ${prev.cliphist}/bin/cliphist $out/bin/cliphist";
  }) ];

  # The usual set has a second Chinese, Japanese and Korean font and a bitmap font for the rarest signs.
  fonts.enableDefaultPackages = false;
}
