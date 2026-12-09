#!/bin/bash
# Generates the Bêşop pictures (generate.py) and puts them in place in the Tails source tree.
#   render.sh <tails-source-tree>
# Needs inkscape, ImageMagick (convert) and the Archivo typeface. Text is converted to paths,
# so the image itself does not need the typeface.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; Q="$(realpath "${1:?tails source tree missing}")"; S="$H/svg"
[ -d "$Q/config/chroot_local-includes" ] || { echo "$Q is not a Tails source tree"; exit 1; }
fc-list : family | grep -q '^Archivo' || { echo "typeface Archivo is missing"; exit 1; }
python3 -I "$H/generate.py" >/dev/null
I="$Q/config/chroot_local-includes"
png()  { inkscape -o "$3" -w "$2" "$S/$1" 2>/dev/null; }                                   # source, width, target
paths(){ inkscape --export-plain-svg --export-text-to-path -o "$2" "$S/$1" 2>/dev/null; }  # SVG with text → paths
copy() { install -m 644 "$S/$1" "$2"; }
paths splash.svg "$Q/data/splash.svg"
png   splash.svg 640 "$Q/data/splash.png"
png   splash.svg 640 "$Q/config/binary_local-includes/EFI/debian/grub/splash.png"
png   mark.svg 128 "$I/usr/share/tails/bootx64.png"
png   wallpaper.svg 2560 "$I/usr/share/tails/desktop_wallpaper.png"
png   lock-screen.svg 2560 "$I/usr/share/tails/screensaver_background.png"
paths about.svg "$I/usr/share/tails/tails-logo-flat-inverted.svg"
png   installer-header.svg 269 "$I/usr/share/tails-installer/tails-liveusb-header.png"
copy  mark.svg               "$I/usr/share/icons/tails-logo-drawing.svg"
copy  tor-connection.svg     "$I/usr/share/icons/tor-connection.svg"
copy  persistent-storage.svg "$I/usr/share/icons/tails-persistent-storage.svg"
copy  persistent-storage.svg "$I/usr/share/pixmaps/tails-persistent-storage.svg"
copy  backup.svg             "$I/usr/share/icons/tails-backup.svg"
copy  installer.svg          "$I/usr/share/pixmaps/tails-installer.svg"
copy  whisperback.svg        "$I/usr/share/pixmaps/whisperback.svg"
copy  tor-circuit.svg        "$Q/wiki/src/about/walkie-talkie.svg"
copy  tor-relays.svg         "$Q/wiki/src/about/relays.svg"
copy  tor-bridge.svg         "$Q/wiki/src/about/footprints.svg"
# Pictures without metadata and as small as possible
for f in data/splash.png config/binary_local-includes/EFI/debian/grub/splash.png config/chroot_local-includes/usr/share/tails/{bootx64,desktop_wallpaper,screensaver_background}.png config/chroot_local-includes/usr/share/tails-installer/tails-liveusb-header.png; do
  convert "$Q/$f" -strip -define png:exclude-chunks=date,time "$Q/$f"
done
echo "Pictures are in place in the source tree."
