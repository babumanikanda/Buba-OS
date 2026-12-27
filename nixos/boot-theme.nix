# The look of the boot menu, for the USB stick and for the installed system: our wallpaper, our font, one rounded bar.
{ runCommand, grub2, imagemagick, inter, librsvg }:
runCommand "buba-boot-theme" { nativeBuildInputs = [ grub2 imagemagick librsvg ]; } ''
  mkdir $out && cd $out
  magick ${../wallpapers/dusk.png} -resize 1920x1080! -fill "#0c0a14" -colorize 40% -strip PNG24:background.png
  rsvg-convert -w 96 -h 96 ${../shell/assets/apps/buba.svg} -o logo.png

  font=$(find ${inter}/share/fonts -iname 'InterVariable.ttf' | head -n1)
  for size in 17 22 34; do
    grub-mkfont --name=Buba --size=$size --range=0x20-0x7e,0xa0-0xff,0x2190-0x2193,0x2026-0x2026 --output=buba$size.pf2 "$font"
  done

  cp ${grub2}/share/grub/unicode.pf2 .   # for the line editor, and for the frame if a firmware cannot show the theme

  # The selected line: one rounded bar, cut into nine pieces that GRUB stretches. They lie around the line, so item_spacing
  # has room for two of them.
  magick -size 42x42 xc:none -fill "#ffffff2e" -draw "roundrectangle 0,0 41,41 13,13" bar.png
  i=0
  for piece in nw n ne w c e sw s se; do
    magick bar.png -crop 14x14+$((i % 3 * 14))+$((i / 3 * 14)) +repage PNG32:select_$piece.png
    magick -size 14x14 xc:none PNG32:item_$piece.png     # the other lines get an invisible one, or the text would jump
    i=$((i + 1))
  done
  rm bar.png

  cat >theme.txt <<'T'
  title-text: ""
  desktop-image: "background.png"
  desktop-image-scale-method: "crop"
  desktop-color: "#0c0a14"
  terminal-font: "Unifont Regular 16"
  terminal-left: "10%"
  terminal-top: "10%"
  terminal-width: "80%"
  terminal-height: "80%"
  terminal-border: "0"
  + image { left = 50%-48 top = 17% width = 96 height = 96 file = "logo.png" }
  + label { left = 0 top = 17%+112 width = 100% align = "center" color = "#f6f6f8" font = "Buba Regular 34" text = "Buba OS" }
  + boot_menu {
    left = 50%-300 top = 17%+190 width = 600 height = 50%
    item_font = "Buba Regular 22" item_color = "#c3bfd0" selected_item_color = "#ffffff"
    item_height = 24 item_padding = 8 item_spacing = 34
    item_pixmap_style = "item_*.png"
    selected_item_pixmap_style = "select_*.png"
    scrollbar = false
  }
  + label { id = "__timeout__" left = 0 top = 100%-86 width = 100% align = "center" color = "#c3bfd0" font = "Buba Regular 17" text = "Starts by itself in %d seconds" }
  + label { left = 0 top = 100%-56 width = 100% align = "center" color = "#8f8a9e" font = "Buba Regular 17" text = "↑ ↓  choose      Enter  start      E  change this line once" }
  T
  sed -i 's/^  //' theme.txt
''
