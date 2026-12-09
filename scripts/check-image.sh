#!/bin/bash
# Checks a finished Bêşop image from the outside, without starting or modifying it.
#   check-image.sh <besop.img> <original-tails.img> [with-tekili|without-tekili]
# 1. Content: name, languages, disabled services, removed programs, Kurmanji packages, Têkilî.
# 2. Security core in the image: the runtime files of the core (firewall, Tor, AppArmor, sudo rules,
#    Tor Browser, MAC address anonymization, storage encryption) are extracted from both images and compared.
# Needs mtools and squashfs-tools, no root. Works in a temporary folder that is removed at the end.
set -euo pipefail
B="${1:?Bêşop image missing}"; O="${2:?original image missing}"; TEK="${3:-with-tekili}"
[ -f "$B" ] && [ -f "$O" ] || { echo "Image missing."; exit 2; }
case "$TEK" in with-tekili|without-tekili) ;; *) echo "with-tekili or without-tekili"; exit 2;; esac
W="$(mktemp -d)"; mkdir -p "$W/b" "$W/o"
trap 'rm -rf "$W"' EXIT
ERRORS=0
good() { echo "✓ $*"; }
bad() { echo "ERROR: $*"; ERRORS=$((ERRORS+1)); }

mcopy -n -i "$B@@1M" ::live/filesystem.squashfs "$W/b.squashfs"
mcopy -n -i "$O@@1M" ::live/filesystem.squashfs "$W/o.squashfs"
mcopy -n -i "$B@@1M" ::live/filesystem.packages "$W/b.packages"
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
  etc/tekili opt/tekili/bin usr/local/bin/tekili-besop etc/apt/sources.list.d etc/apt/sources.list)
# shellcheck disable=SC2068
unsquashfs -q -n -no-xattrs -ignore-errors -d "$W/b/r" "$W/b.squashfs" ${CORE[@]} ${CONTENT[@]} >/dev/null 2>&1 || true
# shellcheck disable=SC2068
unsquashfs -q -n -no-xattrs -ignore-errors -d "$W/o/r" "$W/o.squashfs" ${CORE[@]} >/dev/null 2>&1 || true

echo "== 1. Content =="
grep -q "^menuentry 'Bêşop " "$W/grub.cfg" && ! grep -q "^menuentry 'Tails" "$W/grub.cfg" && good "boot menu says Bêşop" || bad "boot menu"
grep -qx 'PRETTY_NAME="Bêşop"' "$W/b/r/etc/os-release" && good "system name Bêşop ($(grep '^VERSION=' "$W/b/r/etc/os-release"))" || bad "os-release"
for u in tails-upgrade-frontend.service tails-security-check.service tails-post-greeter-whisperback.service; do
  [ "$(readlink "$W/b/r/etc/systemd/user/$u" 2>/dev/null)" = /dev/null ] && good "service disabled: $u" || bad "service not disabled: $u"
  [ ! -e "$W/b/r/etc/systemd/user/desktop.target.wants/$u" ] || bad "service still linked: $u"
done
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
[ -s "$W/b/r/usr/share/locale/ku/LC_MESSAGES/tails.mo" ] && good "Kurmanji translation in the image" || bad "Kurmanji translation missing"
if [ "$TEK" = with-tekili ]; then
  [ -x "$W/b/r/opt/tekili/bin/tekili" ] && grep -qx '127.0.0.1:9050' "$W/b/r/etc/tekili/system-tor" && grep -qx 'owner=debian-tor' "$W/b/r/etc/tekili/system-tor" \
    && [ -f "$W/b/r/usr/share/applications/tekili-besop.desktop" ] && [ -x "$W/b/r/usr/local/bin/tekili-besop" ] \
    && good "Têkilî in the image, switch set to system Tor (9050, owner debian-tor)" || bad "Têkilî missing or switch wrong"
else
  [ ! -e "$W/b/r/opt/tekili" ] && [ ! -e "$W/b/r/etc/tekili" ] && good "Têkilî not in the image (as intended)" || bad "Têkilî leftovers in the image"
fi

echo "== 2. Security core in the image against the original =="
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
    bad "core differs: $k"; diff -r --no-dereference -q "${EXCL[@]}" "$W/o/r/$k" "$W/b/r/$k" 2>&1 | head -5 | sed 's/^/    /'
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
