# LibreOffice, as a download: the installer offers it, and later the launcher has "Get LibreOffice".
{ config, lib, pkgs, ... }:
{
  options.buba.office = lib.mkOption {
    type = lib.types.package;
    description = "The command that downloads LibreOffice.";
    default = pkgs.writeShellApplication {
      name = "buba-office";
      runtimeInputs = [ pkgs.curl pkgs.coreutils config.nix.package ];
      # Only the name of the package. Without "discard" it would be built into the image.
      text = "OFFICE=${builtins.unsafeDiscardStringContext pkgs.libreoffice.outPath}\n" + builtins.readFile ./buba-office.sh;
    };
  };

  config = {
    environment.profiles = [ "/nix/var/nix/profiles/buba-office" ];

    # Letters with the widths of Calibri and Cambria, so documents from Word keep their lines and pages.
    fonts.packages = [ pkgs.carlito pkgs.caladea ];

    # Without LibreOffice a double click on a document offers the download.
    xdg.mime.defaultApplications =
      let to = app: types: lib.genAttrs types (_: [ app "buba-office.desktop" ]); in
      to "writer.desktop" [ "application/vnd.oasis.opendocument.text" "application/vnd.openxmlformats-officedocument.wordprocessingml.document" "application/msword" "application/rtf" ]
      // to "calc.desktop" [ "application/vnd.oasis.opendocument.spreadsheet" "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" "application/vnd.ms-excel" ]
      // to "impress.desktop" [ "application/vnd.oasis.opendocument.presentation" "application/vnd.openxmlformats-officedocument.presentationml.presentation" "application/vnd.ms-powerpoint" ];
  };
}
