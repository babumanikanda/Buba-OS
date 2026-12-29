# buba-office: downloads LibreOffice, and after an update of the system the newer one. It is not part of the image, which
# has to stay one file below 2 GiB. The installer runs it too, for the system it has just written.
#   buba-office                  for this system
#   buba-office --into FOLDER    for the system in that folder, without questions
#   buba-office --online         is the download server there?
into=
case ${1:-} in
    --into) into=$2 ;;
    --online) exec curl -fsS --max-time 15 -o /dev/null https://cache.nixos.org/nix-cache-info ;;
esac
# A profile is a link that Nix keeps: what it points to is never cleaned away. This one is in PATH, see nixos/office.nix.
profile=$into/nix/var/nix/profiles/buba-office

if [ -z "$into" ]; then
    cat <<'T'

  LibreOffice: Writer, Calc, Impress and Draw
  It opens and saves Word, Excel and PowerPoint files.
  The download is about 340 MB and takes 1.7 GB on the disk.

T
    if [ "$(readlink -f "$profile")" = "$OFFICE" ]; then echo "  It is installed already."; exit 0; fi
    if [ "$(id -u)" -ne 0 ]; then
        echo "  It becomes part of the system, so your password is needed. Nothing shows while you type it."
        exec sudo "$0"
    fi
    until "$0" --online; do
        echo "  The download server does not answer. Connect to the internet first: the Wi-Fi sign in the bar."
        read -rp "  Press Enter to try again, or close this window. " _
    done
fi

nix --extra-experimental-features nix-command build ${into:+--store "$into"} --profile "$profile" "$OFFICE"
if [ -z "$into" ]; then
    # The launcher looks for programs when it starts.
    [ -z "${SUDO_USER:-}" ] || systemctl --user -M "$SUDO_USER@" try-restart buba-shell.service || true
    echo "  Done. Press the Super key and type Writer, Calc or Impress."
fi
