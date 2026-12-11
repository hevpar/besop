#!/bin/bash
# Turns a freshly built Têkilî desktop package (built on Ubuntu or Linux Mint) into a package for Bêşop (Debian 13).
#   package-for-besop.sh <tekili_X_amd64.deb from the build> <target folder>
# Two changes, everything else stays the same:
#  1. The dependency libjpeg-turbo8 (Ubuntu name) becomes libjpeg62-turbo (Debian name).
#  2. The bundled Java runtime needs libjpeg.so.8. Debian does not ship this version, so the library is taken
#     from the verified Ubuntu package libjpeg-turbo8 of the build machine and placed next to the Java libraries.
# Result: tekili_<version>+besop1_amd64.deb, its checksum is written to scripts/tekili-package.sha256.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; R="$(cd "$H/.." && pwd)"
IN="${1:?package missing}"; TARGET="${2:?target folder missing}"
[ "$(dpkg-deb -f "$IN" Package)" = tekili ] || { echo "This is not a Têkilî package."; exit 1; }
JPEG="$(readlink -f /usr/lib/x86_64-linux-gnu/libjpeg.so.8)"
[ -f "$JPEG" ] || { echo "libjpeg.so.8 is missing on this machine."; exit 1; }
[ "$(dpkg -S "$JPEG" | cut -d: -f1)" = libjpeg-turbo8 ] || { echo "$JPEG does not belong to the package libjpeg-turbo8."; exit 1; }
[ -z "$(dpkg --verify libjpeg-turbo8)" ] || { echo "The package libjpeg-turbo8 is modified on this machine."; exit 1; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
dpkg-deb -R "$IN" "$T/r"
grep -q '^Depends:.*libjpeg-turbo8' "$T/r/DEBIAN/control" || { echo "Dependency libjpeg-turbo8 not found (package already converted?)."; exit 1; }
sed -i -e '/^Depends:/ s/libjpeg-turbo8/libjpeg62-turbo/' -e 's/^Version: \(.*\)$/Version: \1+besop1/' "$T/r/DEBIAN/control"
install -m 644 "$JPEG" "$T/r/opt/tekili/lib/runtime/lib/libjpeg.so.8"
mkdir -p "$T/r/usr/share/doc/tekili"
cat > "$T/r/usr/share/doc/tekili/README.Besop" <<TXT
Têkilî for Bêşop. Same program as the published Têkilî package, with:
- the switch for the system Tor (see /etc/tekili/system-tor),
- dependency libjpeg62-turbo instead of libjpeg-turbo8,
- libjpeg.so.8 (libjpeg-turbo, from the Ubuntu package libjpeg-turbo8 $(dpkg-query -W -f='${Version}' libjpeg-turbo8)) next to the bundled Java runtime.
Têkilî is based on SimpleX Chat (AGPL-3.0).
TXT
chmod 644 "$T/r/usr/share/doc/tekili/README.Besop"
V="$(sed -n 's/^Version: //p' "$T/r/DEBIAN/control")"
OUT="$TARGET/tekili_${V}_amd64.deb"
mkdir -p "$TARGET"
SOURCE_DATE_EPOCH="$(stat -c %Y "$IN")" dpkg-deb --root-owner-group -Zxz -b "$T/r" "$OUT" >/dev/null
sha256sum "$OUT" | sed "s|  .*/|  |" > "$R/scripts/tekili-package.sha256"
echo "Done: $OUT"; cat "$R/scripts/tekili-package.sha256"
