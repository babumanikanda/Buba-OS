# The desktop from this repository as one package, plus its login and splash themes.
{ lib, stdenvNoCC, bash, gsettings-desktop-schemas, hyprpolkitagent, hyprlandPlugins, xkeyboard_config }:
stdenvNoCC.mkDerivation {
  pname = "buba";
  version = "1.2";
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../bin ../hypr ../shell ../systemd ../session ../config ../wallpapers ../login ];
  };
  buildInputs = [ bash ];
  dontConfigure = true;
  dontBuild = true;
  installPhase = ''
    mkdir -p $out/share/wayland-sessions $out/share/sddm/themes/buba $out/share/plymouth/themes/buba $out/lib/systemd/user $out/share/applications $out/share/icons/hicolor/scalable/apps
    cp -r bin hypr shell config wallpapers $out/
    chmod +x $out/bin/*   # a copy of the source may have lost this, and then no session starts

    substituteInPlace $out/bin/buba \
      --replace-fail 'set -u' 'set -u
    export GSETTINGS_SCHEMA_DIR=${gsettings-desktop-schemas}/share/gsettings-schemas/${gsettings-desktop-schemas.name}/glib-2.0/schemas
    export BUBA_HYPRBARS=${hyprlandPlugins.hyprbars}/lib/libhyprbars.so' \
      --replace-fail /usr/lib/hyprpolkitagent/hyprpolkitagent ${hyprpolkitagent}/libexec/hyprpolkitagent

    substituteInPlace $out/bin/buba-info --replace-fail /usr/share/X11/xkb ${xkeyboard_config}/share/X11/xkb

    cp session/apps/*.desktop $out/share/applications/
    cp shell/assets/apps/*.svg $out/share/icons/hicolor/scalable/apps/

    cp systemd/* $out/lib/systemd/user/
    sed -i "s|%h/.local/bin/buba|$out/bin/buba|" $out/lib/systemd/user/*.service

    sed -e 's|@NAME@|Buba OS|' -e "s|^Exec=.*|Exec=$out/bin/buba session|" session/buba.desktop > $out/share/wayland-sessions/buba.desktop

    cp login/sddm/* $out/share/sddm/themes/buba/
    cp wallpapers/dusk.png $out/share/sddm/themes/buba/background.png

    cp login/plymouth/* $out/share/plymouth/themes/buba/
    sed -i 's|@NAME@|Buba OS|' $out/share/plymouth/themes/buba/buba.script
    sed -i "s|/usr/share|$out/share|" $out/share/plymouth/themes/buba/buba.plymouth
  '';
  passthru.providedSessions = [ "buba" ];
  meta = { description = "Glass desktop shell on Hyprland and Quickshell"; mainProgram = "buba"; license = lib.licenses.mit; platforms = lib.platforms.linux; };
}
