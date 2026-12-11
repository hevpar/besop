#!/bin/bash
# Checks a finished Bêşop image from the outside, without starting or modifying it.
#   check-image.sh <besop.img> <original-tails.img> [with-tekili|without-tekili] [with-peyv|without-peyv]
# 1. Content: name, languages, disabled services, removed programs, Kurmanji packages, Têkilî, Peyv,
#    own update function (key, service switched on, only Bêşop addresses in the upgrader),
#    no setuid or setgid file other than those of the original.
# 2. Security core in the image: the runtime files of the core (firewall, Tor, AppArmor, sudo rules,
#    Tor Browser, MAC address anonymization, storage encryption) are extracted from both images and compared.
# Needs mtools and squashfs-tools, no root. Works in a temporary folder that is removed at the end.
set -euo pipefail
B="${1:?Bêşop image missing}"; O="${2:?original image missing}"; TEK="${3:-with-tekili}"; PEY="${4:-with-peyv}"
[ -f "$B" ] && [ -f "$O" ] || { echo "Image missing."; exit 2; }
case "$TEK" in with-tekili|without-tekili) ;; *) echo "with-tekili or without-tekili"; exit 2;; esac
case "$PEY" in with-peyv|without-peyv) ;; *) echo "with-peyv or without-peyv"; exit 2;; esac
# Peyv: permissions of the Chromium sandbox helper, as set by the hook 55-besop-peyv (PEYV_SANDBOX_HELPER_MODE=0755,
# so no setuid; the sandbox uses user namespaces). If it is changed to 4755 there, put "-rwsr-xr-x root/root" here
# and the path /opt/Peyv/chrome-sandbox in PEYV_SETUID_ALLOWED.
PEYV_SANDBOX_EXPECTED="-rwxr-xr-x root/root"
PEYV_SETUID_ALLOWED=""
H="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; W="$(mktemp -d)"; mkdir -p "$W/b" "$W/o"
trap 'rm -rf "$W"' EXIT
ERRORS=0
good() { echo "✓ $*"; }
bad() { echo "ERROR: $*"; ERRORS=$((ERRORS+1)); }

mcopy -n -i "$B@@1M" ::live/filesystem.squashfs "$W/b.squashfs"
mcopy -n -i "$O@@1M" ::live/filesystem.squashfs "$W/o.squashfs"
mcopy -n -i "$B@@1M" ::live/filesystem.packages "$W/b.packages"
mcopy -n -i "$O@@1M" ::live/filesystem.packages "$W/o.packages"
mcopy -n -i "$B@@1M" ::EFI/debian/grub.cfg "$W/grub.cfg"

CORE=(etc/ferm etc/tor etc/onion-grater.d etc/apparmor.d etc/sudoers.d etc/NetworkManager etc/sysctl.d
  etc/udev/rules.d etc/tor-browser etc/resolv.conf etc/memlockd.cfg etc/default/htpdate.pools etc/gdm3/PostLogin
  etc/dbus-1/system.d usr/local/lib/tails-shell-library usr/local/lib/tails-spoof-mac usr/local/lib/tails-unblock-network
  usr/local/lib/onion-grater usr/local/lib/tca-portal usr/local/lib/tails-create-netns usr/local/lib/initramfs-restore
  usr/local/lib/tpsd usr/local/bin/tor-browser usr/local/bin/tca usr/local/sbin/htpdate usr/local/lib/unsafe-browser
  usr/lib/python3/dist-packages/tps usr/lib/python3/dist-packages/tca usr/local/lib/tor-browser
  usr/lib/systemd/system/tor@default.service.d usr/lib/systemd/system/htpdate.service usr/sbin/ferm usr/bin/tor)
CONTENT=(etc/os-release etc/systemd/user usr/share/tails/greeter/supported_locales usr/share/applications
  usr/share/locale/ku/LC_MESSAGES/tails.mo usr/lib/libreoffice/program/resource/kmr-Latn usr/share/hunspell
  etc/tekili opt/tekili/bin usr/local/bin/tekili-besop etc/apt/sources.list.d etc/apt/sources.list
  usr/share/besop usr/local/share/perl usr/local/bin/tails-upgrade-frontend-wrapper usr/local/bin/tails-upgrade-frontend
  usr/local/bin/tails-iuk-get-upgrade-description-file usr/lib/systemd/user/tails-upgrade-frontend.service
  usr/share/X11/xkb/rules/evdev.xml usr/lib/python3/dist-packages/tailsgreeter/settings usr/share/doc/besop var/lib/dpkg/status
  usr/local/bin/peyv-besop usr/share/mime/packages/org.hevpar.peyv.xml opt/Peyv/LICENSE opt/Peyv/version
  opt/Peyv/resources/app/LICENSE)
# shellcheck disable=SC2068
unsquashfs -q -n -no-xattrs -ignore-errors -d "$W/b/r" "$W/b.squashfs" ${CORE[@]} ${CONTENT[@]} >/dev/null 2>&1 || true
# shellcheck disable=SC2068
unsquashfs -q -n -no-xattrs -ignore-errors -d "$W/o/r" "$W/o.squashfs" ${CORE[@]} >/dev/null 2>&1 || true
# File lists of both images with permissions and owners (list only, nothing extracted), for setuid and /opt/Peyv
unsquashfs -lls -n -d "" "$W/b.squashfs" > "$W/b.list"
unsquashfs -lls -n -d "" "$W/o.squashfs" > "$W/o.list"
[ "$(wc -l < "$W/b.list")" -gt 100000 ] && [ "$(wc -l < "$W/o.list")" -gt 100000 ] || { echo "File list of the images incomplete."; exit 2; }
# Permissions and owner of one entry in the list, for example "-rwxr-xr-x root/root"
perms() { grep -F " $2" "$W/$1.list" | awk -v p="$2" 'index($0, " -> ")==0 && substr($0, length($0)-length(p)+1)==p && substr($0, length($0)-length(p), 1)==" " {print $1" "$2; exit}' || true; }
# All regular files with the setuid or setgid bit
special_perms() { grep -E '^-(..[sS]|.....[sS])' "$W/$1.list" | sed -nE 's#^-[^ ]+ +[^ ]+ +[0-9]+ +[0-9-]+ +[0-9:]+ +(/.*)$#\1#p' | LC_ALL=C sort || true; }

echo "== 1. Content =="
grep -q "^menuentry 'Bêşop " "$W/grub.cfg" && ! grep -q "^menuentry 'Tails" "$W/grub.cfg" && good "boot menu says Bêşop" || bad "boot menu"
grep -qx 'PRETTY_NAME="Bêşop"' "$W/b/r/etc/os-release" && good "system name Bêşop ($(grep '^VERSION=' "$W/b/r/etc/os-release"))" || bad "os-release"
for u in tails-security-check.service tails-post-greeter-whisperback.service; do
  [ "$(readlink "$W/b/r/etc/systemd/user/$u" 2>/dev/null)" = /dev/null ] && good "service disabled: $u" || bad "service not disabled: $u"
  [ ! -e "$W/b/r/etc/systemd/user/desktop.target.wants/$u" ] || bad "service still linked: $u"
done
# Own update function: update check switched on, only the Bêşop key, only Bêşop addresses
KEYFILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/update-key/besop-update-signing.asc"
u=tails-upgrade-frontend.service
[ ! -e "$W/b/r/etc/systemd/user/$u" ] && [ ! -L "$W/b/r/etc/systemd/user/$u" ] \
  && [ "$(readlink "$W/b/r/etc/systemd/user/desktop.target.wants/$u" 2>/dev/null)" = "/usr/lib/systemd/user/$u" ] \
  && [ -f "$W/b/r/usr/lib/systemd/user/$u" ] \
  && good "update check switched on (not masked): $u" || bad "update check not switched on or masked: $u"
K="$W/b/r/usr/share/besop/besop-update-signing.asc"
[ -f "$K" ] && [ ! -L "$K" ] && [ -f "$KEYFILE" ] && cmp -s "$K" "$KEYFILE" \
  && good "update key in the image, byte-identical with update-key/besop-update-signing.asc" || bad "update key missing or different"
PL=""; for d in "$W/b/r"/usr/local/share/perl/*/Tails; do [ -d "$d" ] && PL="$d"; done
UPG=("$PL/RunningSystem.pm" "$PL/Download/HTTPS.pm" "$PL/IUK/Frontend.pm" "$PL/IUK/UpgradeDescriptionFile/Download.pm"
  "$PL/IUK/TargetFile/Download.pm" "$W/b/r/usr/local/bin/tails-upgrade-frontend-wrapper" "$W/b/r/usr/local/bin/tails-upgrade-frontend"
  "$W/b/r/usr/local/bin/tails-iuk-get-upgrade-description-file")
MISSING=0; for f in "${UPG[@]}"; do [ -n "$PL" ] && [ -f "$f" ] || { bad "upgrader file missing in the image: ${f#"$W/b/r/"}"; MISSING=1; }; done
if [ "$MISSING" -eq 0 ]; then
  grep -q "_build_baseurl () { 'https://hevpar.github.io/besop' }" "$PL/RunningSystem.pm" \
    && grep -q "_build_product_name () { 'Besop' }" "$PL/RunningSystem.pm" \
    && grep -q "'http://hevparu4mqbopmlxe5dme4neyxdvmrsxcgtrt6zteglqv2i7drwwg7id.onion/besop'" "$PL/RunningSystem.pm" \
    && grep -q "path('/usr/share/besop/besop-update-signing.asc')" "$PL/IUK/UpgradeDescriptionFile/Download.pm" \
    && grep -q 'manual_upgrade_url="https://hevpar.github.io/besop.html"' "$W/b/r/usr/local/bin/tails-upgrade-frontend-wrapper" \
    && grep -q 'hevpar.github.io/besop' "$PL/IUK/Frontend.pm" \
    && good "upgrader asks hevpar.github.io/besop (fallback onion), product name Besop, trusts the Bêşop key" \
    || bad "upgrader: Bêşop address, product name or key path missing"
  TN="$(grep -HnE "https?://[^[:space:]\"'}]*tails\.net" "${UPG[@]}" || true)"
  [ -z "$TN" ] && good "no tails.net address to fetch from in the upgrader and the wrapper" || { bad "tails.net address in the upgrader"; echo "$TN" | sed "s#$W/b/r/##; s/^/    /" | head -5; }
  SK="$(grep -Hn 'tails-signing' "${UPG[@]}" || true)"
  [ -z "$SK" ] && good "no tails-signing-minimal and no Tails signing key in the upgrader" || { bad "Tails signing key in the upgrader"; echo "$SK" | sed "s#$W/b/r/##; s/^/    /" | head -5; }
fi
for p in electrum audacity brasero; do
  if grep -qE "^$p[[:space:]]" "$W/b.packages" || [ -e "$W/b/r/usr/share/applications/$p.desktop" ]; then bad "program still present: $p"; else good "program removed: $p"; fi
done
for p in hunspell-kmr libreoffice-l10n-kmr libreoffice-writer tor apparmor ferm; do
  grep -qE "^$p[[:space:]]" "$W/b.packages" && good "package present: $p" || bad "package missing: $p"
done
LANGS="$(cut -d_ -f1 "$W/b/r/usr/share/tails/greeter/supported_locales" | sort -u | tr '\n' ' ')"
[ "$LANGS" = "de en fr ku tr " ] && [ "$(head -1 "$W/b/r/usr/share/tails/greeter/supported_locales")" = ku_TR ] \
  && good "Welcome Screen: languages $LANGS, ku_TR first" || bad "language list: $LANGS"
X="$W/b/r/usr/share/X11/xkb/rules/evdev.xml"
grep -q '<description>Kurdî (Bakur, Latînî Q)</description>' "$X" && ! grep -qE '<description>Kurdish \((Turkey|Iraq|Iran|Syria)' "$X" \
  && grep -q 'besop_kurdistan' "$W/b/r/usr/lib/python3/dist-packages/tailsgreeter/settings/language.py" \
  && good "Kurdish named after Bakur, Başûr, Rojhilat, Rojava" || bad "Kurdish region names missing"
G="$W/b/r/usr/lib/python3/dist-packages/tailsgreeter/settings"
grep -q 'return language if region is None else f"{language} - {region}"' "$G/besop_kurdistan.py" \
  && grep -q 'return language if region is None else f"{region} - {language}"' "$G/besop_kurdistan.py" \
  && grep -q 'besop_kurdistan.format_name(locale_code)' "$G/formats.py" \
  && good "Display \"Kurdî - Bakur\" (language) and \"Bakur - Kurdî\" (formats)" || bad "Order of the Kurdish names wrong"
grep -q 'written offer' "$W/b/r/usr/share/doc/besop/SOURCE-OFFER.txt" 2>/dev/null \
  && good "Written source offer in the image" || bad "Source offer missing"
[ -s "$W/b/r/usr/share/locale/ku/LC_MESSAGES/tails.mo" ] && good "Kurmanji translation in the image" || bad "Kurmanji translation missing"
if [ "$TEK" = with-tekili ]; then
  [ -x "$W/b/r/opt/tekili/bin/tekili" ] && grep -qx '127.0.0.1:9050' "$W/b/r/etc/tekili/system-tor" && grep -qx 'owner=debian-tor' "$W/b/r/etc/tekili/system-tor" \
    && [ -f "$W/b/r/usr/share/applications/tekili-besop.desktop" ] && [ -x "$W/b/r/usr/local/bin/tekili-besop" ] \
    && good "Têkilî in the image, switch set to system Tor (9050, owner debian-tor)" || bad "Têkilî missing or switch wrong"
else
  [ ! -e "$W/b/r/opt/tekili" ] && [ ! -e "$W/b/r/etc/tekili" ] && good "Têkilî not in the image (as intended)" || bad "Têkilî leftovers in the image"
fi
A="$W/b/r/usr/share/applications"
PEYV_MENU="$(grep -l -i -E '^Exec=.*peyv' "$A"/*.desktop 2>/dev/null | xargs -r -n1 basename | LC_ALL=C sort | tr '\n' ' ' || true)"
if [ "$PEY" = with-peyv ]; then
  R="$(perms b /opt/Peyv/peyv)"
  [[ "$R" =~ ^-r.x.-x.-x\ root/root$ ]] && good "Peyv program in the image and executable ($R)" || bad "Peyv program /opt/Peyv/peyv missing or not executable (${R:-missing})"
  S="$W/b/r/usr/local/bin/peyv-besop"
  [ -f "$S" ] && [ -x "$S" ] && [ ! -L "$S" ] && grep -q '^exec /opt/Peyv/peyv' "$S" && ! grep -v '^[[:space:]]*#' "$S" | grep -q -- '--no-sandbox' \
    && good "Peyv launcher in the image (without --no-sandbox)" || bad "Peyv launcher missing, not executable or switches the sandbox off"
  grep -qx 'Exec=/usr/local/bin/peyv-besop %F' "$A/peyv-besop.desktop" 2>/dev/null \
    && good "Peyv menu entry in the image (through the launcher)" || bad "Peyv menu entry missing or does not start through the launcher"
  [ "$PEYV_MENU" = "peyv-besop.desktop " ] && [ ! -e "$A/org.hevpar.peyv.desktop" ] && ! grep -q ' /usr/local/share/applications/org.hevpar.peyv.desktop$' "$W/b.list" \
    && good "Exactly one Peyv menu entry" || bad "Not exactly one Peyv menu entry: ${PEYV_MENU:-none}"
  R="$(perms b /opt/Peyv/chrome-sandbox)"
  [ "$R" = "$PEYV_SANDBOX_EXPECTED" ] && good "Chromium sandbox helper with the intended permissions ($R)" || bad "Chromium sandbox helper: ${R:-missing} instead of $PEYV_SANDBOX_EXPECTED"
  grep -qE '^peyv[[:space:]]' "$W/b.packages" && good "package present: peyv ($(awk '$1=="peyv"{print $2}' "$W/b.packages"))" || bad "package missing: peyv"
  grep -q 'GNU GENERAL PUBLIC LICENSE' "$W/b/r/opt/Peyv/resources/app/LICENSE" 2>/dev/null && [ -s "$W/b/r/opt/Peyv/LICENSE" ] \
    && grep -q '\*\.peyv' "$W/b/r/usr/share/mime/packages/org.hevpar.peyv.xml" 2>/dev/null && grep -q '\*\.hejmar' "$W/b/r/usr/share/mime/packages/org.hevpar.peyv.xml" \
    && good "Peyv: licenses and file types .peyv/.hejmar in the image (Electron $(cat "$W/b/r/opt/Peyv/version" 2>/dev/null))" || bad "Peyv: license or file types missing"
else
  ! grep -qE ' /opt/Peyv(/|$)' "$W/b.list" && [ ! -e "$W/b/r/usr/local/bin/peyv-besop" ] && [ -z "$PEYV_MENU" ] && ! grep -qE '^peyv[[:space:]]' "$W/b.packages" \
    && good "Peyv not in the image (as intended)" || bad "Peyv leftovers in the image"
fi
# setuid and setgid: compared with the original no file may be added, except the one in PEYV_SETUID_ALLOWED (only with Peyv).
ADDED="$(LC_ALL=C comm -13 <(special_perms o) <(special_perms b))"
NOT_ALLOWED=""
while IFS= read -r f; do
  [ -n "$f" ] || continue
  [ "$PEY" = with-peyv ] && [ -n "$PEYV_SETUID_ALLOWED" ] && [ "$f" = "$PEYV_SETUID_ALLOWED" ] && continue
  NOT_ALLOWED="$NOT_ALLOWED $f"
done <<<"$ADDED"
[ "$(special_perms o | wc -l)" -ge 5 ] || bad "setuid list of the original implausibly short"
[ -z "$NOT_ALLOWED" ] && good "No additional setuid or setgid file compared with the original (${ADDED:-none})" || bad "Additional setuid or setgid files:$NOT_ALLOWED"

echo "== 2. Security core in the image against the original =="
# AppArmor profiles of LibreOffice: they come from the Debian package libreoffice-common, not from Tails. When a
# Debian security update brings a newer LibreOffice, the files have other names and new content. Exactly these
# files are therefore checked on their own and then removed from both working copies, so that the general
# comparison of etc/apparmor.d below runs without any exception:
#   - per program exactly one profile (regular file) directly in etc/apparmor.d and one EMPTY file in local/
#   - same package version: profile byte-identical with the original, same name
#   - other package version: the profile is exactly the file from the Debian package (checksum in the dpkg status
#     of the image, conffiles of libreoffice-common), changed only by the unchanged Tails hook 48, which adds the
#     flag attach_disconnected to every profile. In addition the same profile blocks and flags as in the original.
LO_O="$(awk '$1=="libreoffice-common"{print $2}' "$W/o.packages")"; LO_B="$(awk '$1=="libreoffice-common"{print $2}' "$W/b.packages")"
AP="etc/apparmor.d"
lo_file() { local r="$1" p="$2" n; for n in "usr.lib.libreoffice.program.$p" "libreoffice-$p"; do [ -f "$W/$r/r/$AP/$n" ] && [ ! -L "$W/$r/r/$AP/$n" ] && { echo "$W/$r/r/$AP/$n"; return 0; }; done; return 0; }
[ -n "$LO_O" ] && [ -n "$LO_B" ] || bad "package libreoffice-common missing in one of the package lists"
for r in o b; do
  [ "$(find "$W/$r/r/$AP" -maxdepth 1 -type f \( -name 'usr.lib.libreoffice.program.*' -o -name 'libreoffice-*' \) | wc -l)" -eq 4 ] || bad "AppArmor ($r): not exactly four LibreOffice profiles (regular files)"
done
for p in oosplash senddoc soffice.bin xpdfimport; do
  FO="$(lo_file o "$p")"; FB="$(lo_file b "$p")"
  if [ -z "$FO" ] || [ -z "$FB" ]; then bad "AppArmor: LibreOffice profile missing: $p"; continue; fi
  for r in o b; do
    if [ "$r" = o ]; then L="$W/o/r/$AP/local/$(basename "$FO")"; else L="$W/b/r/$AP/local/$(basename "$FB")"; fi
    if [ -f "$L" ] && [ ! -L "$L" ] && [ ! -s "$L" ]; then rm -f -- "$L"; else bad "AppArmor ($r): local file for the LibreOffice profile $p is missing or not empty"; fi
  done
  if [ "$LO_O" = "$LO_B" ]; then
    [ "$(basename "$FO")" = "$(basename "$FB")" ] && cmp -s "$FO" "$FB" || bad "AppArmor: LibreOffice profile $p differs although the package version is the same"
  else
    # Undo Tails hook 48 (it only adds the flag attach_disconnected); after that the file must have exactly the
    # checksum that the Debian package records for it in the image. Any other difference is an error.
    SOLL="$(awk -v f="/$AP/$(basename "$FB")" '$1=="Package:"{pk=$2} pk=="libreoffice-common" && $1==f {print $2}' "$W/b/r/var/lib/dpkg/status")"
    IST="$(perl -pe 's/flags=[(]complain,attach_disconnected[)] [{]/flags=(complain) {/; s/([a-z]+\s+)flags=[(]attach_disconnected[)] [{]/$1\{/' "$FB" | md5sum | cut -d' ' -f1)"
    [[ "$SOLL" =~ ^[0-9a-f]{32}$ ]] && [ "$IST" = "$SOLL" ] || bad "AppArmor: LibreOffice profile $p is not the file from the Debian package plus Tails hook 48 (checksum does not match the dpkg status)"
    # The dpkg status is inside the image under test. So a list outside the image counts in addition:
    # the file (as it is in the image) must be pinned for exactly this package version.
    IST256="$(sha256sum "$FB" | cut -d' ' -f1)"
    PIN="$(awk -v v="$LO_B" -v n="$(basename "$FB")" '$1!~/^#/ && $2==v && $3==n {print $1}' "$H/pinned-image.sha256" 2>/dev/null || true)"
    [ -n "$PIN" ] && [ "$PIN" = "$IST256" ] || bad "AppArmor: LibreOffice profile $p is not pinned for package version $LO_B or differs. After review against the Debian package add to pinned-image.sha256: $IST256  $LO_B  $(basename "$FB")"
    SO="$(grep -E '^[[:space:]]*profile[[:space:]]' "$FO" | sed -E 's/^[[:space:]]*profile[[:space:]]+([^[:space:]]+).*(flags=\([^)]*\)).*/\1 \2/')"
    SB="$(grep -E '^[[:space:]]*profile[[:space:]]' "$FB" | sed -E 's/^[[:space:]]*profile[[:space:]]+([^[:space:]]+).*(flags=\([^)]*\)).*/\1 \2/')"
    [ -n "$SB" ] && [ "$SO" = "$SB" ] && ! grep -qvE 'flags=\(' <<<"$SB" || bad "AppArmor: LibreOffice profile $p has other profile blocks or flags than the original"
  fi
  rm -f -- "$FO" "$FB"
done
[ "$LO_O" = "$LO_B" ] || echo "  Note: LibreOffice comes from a newer Debian security update ($LO_O -> $LO_B); its four AppArmor profiles are the files of that package (checksum as in the dpkg status, only Tails hook 48 applied), profile blocks and flags as in the original."
N=0
for k in "${CORE[@]}"; do
  if [ ! -e "$W/o/r/$k" ]; then echo "  (not present in the original, skipped: $k)"; continue; fi
  N=$((N+1))
  # Tor Browser: Tails links every installed spelling dictionary into the folder "dictionaries".
  # The Kurdish dictionary (hunspell-kmr) adds links there. The folder is therefore checked separately:
  # only ADDITIONAL links to /usr/share/hunspell/ are allowed, nothing may be missing or different.
  # The Tor Browser start page names the system. This text lives in the archive omni.ja, which is therefore
  # checked separately (see below): only the text file of the start page may differ, and only in two lines.
  EXCL=(); [ "$k" = usr/local/lib/tor-browser ] && EXCL=(-x dictionaries -x omni.ja)
  if diff -r --no-dereference -q "${EXCL[@]}" "$W/o/r/$k" "$W/b/r/$k" >/dev/null 2>&1; then :; else
    bad "core differs: $k"; { diff -r --no-dereference -q "${EXCL[@]}" "$W/o/r/$k" "$W/b/r/$k" 2>&1 || true; } | sed -n '1,5s/^/    /p'
  fi
done
D="usr/local/lib/tor-browser/dictionaries"
EXTRA=0
while IFS= read -r z; do
  case "$z" in
    "Only in $W/b/r/$D: "*)
      f="${z##*: }"; t="$(readlink "$W/b/r/$D/$f" 2>/dev/null || true)"
      case "$t" in /usr/share/hunspell/*) EXTRA=$((EXTRA+1));; *) bad "Tor Browser: unexpected file in the dictionary folder: $f";; esac;;
    "") ;;
    *) bad "Tor Browser: dictionary folder differs: $z";;
  esac
done < <(LC_ALL=C diff -r --no-dereference -q "$W/o/r/$D" "$W/b/r/$D" 2>&1 || true)
echo "  Note: $EXTRA additional dictionary links in Tor Browser (Kurdish spell checking), otherwise identical."
# omni.ja of Tor Browser: the archive in the subfolder browser/ must be identical; in the main archive only the text
# of the start page may differ (two lines: system name instead of "Tails 7.17", no link to Tails news).
TB="usr/local/lib/tor-browser"
# There must be exactly two entries with this name, both regular files (the comparison above skips the name).
for r in o b; do
  [ "$(cd "$W/$r/r/$TB" && find . -name omni.ja | LC_ALL=C sort | tr '\n' ' ')" = "./browser/omni.ja ./omni.ja " ] || bad "Tor Browser ($r): unexpected entries called omni.ja"
  for j in omni.ja browser/omni.ja; do [ -f "$W/$r/r/$TB/$j" ] && [ ! -L "$W/$r/r/$TB/$j" ] || bad "Tor Browser ($r): $j is not a regular file"; done
done
cmp -s "$W/o/r/$TB/browser/omni.ja" "$W/b/r/$TB/browser/omni.ja" || bad "Tor Browser: browser/omni.ja differs"
if ! cmp -s "$W/o/r/$TB/omni.ja" "$W/b/r/$TB/omni.ja"; then
  mkdir -p "$W/oj" "$W/bj"
  unzip -q -o "$W/o/r/$TB/omni.ja" -d "$W/oj" >/dev/null 2>&1 || bad "Tor Browser: omni.ja (original) could not be extracted without errors"
  unzip -q -o "$W/b/r/$TB/omni.ja" -d "$W/bj" >/dev/null 2>&1 || bad "Tor Browser: omni.ja (Bêşop) could not be extracted without errors"
  # Same list of names in both archives, no name twice, none leads out of the folder
  unzip -Z1 "$W/o/r/$TB/omni.ja" 2>/dev/null | LC_ALL=C sort > "$W/oj.list"; unzip -Z1 "$W/b/r/$TB/omni.ja" 2>/dev/null | LC_ALL=C sort > "$W/bj.list"
  cmp -s "$W/oj.list" "$W/bj.list" || bad "Tor Browser: omni.ja contains other file names than the original"
  [ -z "$(uniq -d "$W/bj.list")" ] || bad "Tor Browser: omni.ja contains duplicate file names"
  if grep -q -e '^/' -e '\.\./' "$W/bj.list"; then bad "Tor Browser: omni.ja contains names that lead out of the folder"; fi
  [ "$(find "$W/bj" -type f | wc -l)" -gt 1000 ] || bad "Tor Browser: omni.ja (Bêşop) could not be extracted"
  FTL="localization/en-US/toolkit/global/tor-browser.ftl"
  [ "$(find "$W/oj" -type f | wc -l)" -gt 1000 ] || bad "Tor Browser: omni.ja could not be extracted"
  DIFFS="$(LC_ALL=C diff -r --no-dereference -q "$W/oj" "$W/bj" 2>&1 || true)"
  [ "$DIFFS" = "Files $W/oj/$FTL and $W/bj/$FTL differ" ] || { bad "Tor Browser: omni.ja differs at an unexpected place"; echo "$DIFFS" | head -5 | sed 's/^/    /'; }
  OLD="$(LC_ALL=C diff "$W/oj/$FTL" "$W/bj/$FTL" | grep '^< ' || true)"; NEW="$(LC_ALL=C diff "$W/oj/$FTL" "$W/bj/$FTL" | grep '^> ' || true)"
  EXPECTED_NEW='> tails-release-notes = You are running Bêşop.
> tails-newsletter = Get the latest <a data-l10n-name="news-link">Tor news</a> straight to your inbox.'
  [ "$NEW" = "$EXPECTED_NEW" ] && [ "$(echo "$OLD" | wc -l)" -eq 2 ] && echo "$OLD" | grep -q '^< tails-release-notes = ' && echo "$OLD" | grep -q '^< tails-newsletter = ' \
    && echo "  Note: the Tor Browser start page names Bêşop (two text lines), otherwise omni.ja is identical." \
    || bad "Tor Browser: text of the start page differs other than expected"
fi
[ "$N" -ge 25 ] || bad "too few core paths checked ($N)"
[ "$ERRORS" -eq 0 ] && good "$N core paths in the image identical to the original ($(find "$W/o/r" -type f | wc -l) files compared)"
echo
if [ "$ERRORS" -gt 0 ]; then echo "RESULT: $ERRORS error(s)."; exit 1; fi
echo "RESULT: everything in order."
