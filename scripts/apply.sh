#!/bin/bash
# Applies the Bêşop changes to a clean Tails source tree (tag 7.17) as branch besop-7.17.
#   apply.sh <tails-source-tree> [tekili_<version>_amd64.deb] [peyv_<version>_amd64.deb]
# Both packages are optional and may be given in any order; they are recognised by their file names.
# Steps: verify the tag (signature) → branch from the tag → apply the patch series from patches/
#        → optionally add the Têkilî package and the Peyv package, each as its own commit → check the security core against the tag.
# Each package must have exactly the checksum recorded in scripts/tekili-package.sha256 or scripts/peyv-package.sha256.
# Stops on every error. An existing branch besop-7.17 is never overwritten.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; R="$(cd "$H/.." && pwd)"
Q="${1:?tails source tree missing}"; shift
TEKILI_DEB=""; PEYV_DEB=""
[ "$#" -le 2 ] || { echo "At most two packages (Têkilî and Peyv)."; exit 1; }
for d in "$@"; do
  case "$(basename -- "$d")" in
    tekili_*) [ -z "$TEKILI_DEB" ] || { echo "Têkilî package given twice."; exit 1; }; TEKILI_DEB="$d";;
    peyv_*)   [ -z "$PEYV_DEB" ] || { echo "Peyv package given twice."; exit 1; }; PEYV_DEB="$d";;
    *) echo "Unknown package $d (expected tekili_<version>_amd64.deb or peyv_<version>_amd64.deb)."; exit 1;;
  esac
done
# Record the paths before changing into the source tree (relative paths stay valid)
for v in TEKILI_DEB PEYV_DEB; do
  if [ -n "${!v}" ]; then [ -f "${!v}" ] || { echo "${!v} is missing"; exit 1; }; printf -v "$v" '%s' "$(realpath -- "${!v}")"; fi
done
TAG=7.17; BRANCH=besop-7.17
# Identity for the commits created locally in the Tails tree (only used on this machine)
GIT_ID=(-c user.name="${BESOP_GIT_NAME:-Hevpar}" -c user.email="${BESOP_GIT_EMAIL:-366860586+hevpar@users.noreply.github.com}")
cd "$Q"
[ -z "$(git status --porcelain)" ] || { echo "The source tree has uncommitted changes."; exit 1; }
# The tag must be signed by the Tails signing key (full fingerprint, not just any key in the keyring)
TAILS_FPR=A490D0F4D311A4153E2BB7CADBB802B258ACD84F
git verify-tag --raw "refs/tags/$TAG" 2>&1 | grep -Eq "^\[GNUPG:\] VALIDSIG .* $TAILS_FPR\$" \
  || { echo "Tag $TAG has no valid signature by the Tails key $TAILS_FPR."; exit 1; }
# The tag must really be called 7.17 inside and point to the recorded commit (no older tag passed off as 7.17)
[ "$(git cat-file tag "refs/tags/$TAG" | sed -n 's/^tag //p' | head -1)" = "$TAG" ] || { echo "The tag does not call itself $TAG inside."; exit 1; }
EXPECTED_COMMIT="$(grep -v '^#' "$H/tag-$TAG.sha1" | head -1)"
[ -n "$EXPECTED_COMMIT" ] && [ "$(git rev-parse "refs/tags/$TAG^{commit}")" = "$EXPECTED_COMMIT" ] || { echo "Tag $TAG does not point to the recorded commit."; exit 1; }
git rev-parse -q --verify "refs/heads/$BRANCH" >/dev/null && { echo "Branch $BRANCH already exists. Nothing overwritten."; exit 1; }
git checkout -q -b "$BRANCH" "refs/tags/$TAG^{commit}"
git "${GIT_ID[@]}" am -q --keep-cr --committer-date-is-author-date "$R"/patches/*.patch
# Only the two known packages are allowed (a package called tor or ferm would replace the core), and only with
# the checksum recorded in scripts/<name>-package.sha256.
#   add_package <package file> <package name> <display name>
add_package() {
  local deb="$1" name="$2" display="$3" expected
  [ "$(dpkg-deb -f "$deb" Package)" = "$name" ] || { echo "The package is not called $name."; exit 1; }
  [[ "$(basename -- "$deb")" =~ ^${name}_[0-9A-Za-z.+~-]+_amd64\.deb$ ]] || { echo "File name must be ${name}_<version>_amd64.deb."; exit 1; }
  expected="$(awk '{print $1}' "$H/$name-package.sha256")"
  [ -n "$expected" ] && [ "$(sha256sum -- "$deb" | cut -d' ' -f1)" = "$expected" ] || { echo "Checksum of the $display package does not match scripts/$name-package.sha256."; exit 1; }
  mkdir -p config/chroot_local-packages
  cp -- "$deb" config/chroot_local-packages/
  git add -f -- config/chroot_local-packages/"$(basename -- "$deb")"
  git "${GIT_ID[@]}" commit -q -m "Bêşop: add the $display package ($(basename -- "$deb"))"
}
[ -z "$TEKILI_DEB" ] || add_package "$TEKILI_DEB" tekili "Têkilî"
[ -z "$PEYV_DEB" ] || add_package "$PEYV_DEB" peyv "Peyv"
"$H/check-core-unchanged.sh" "$Q" "$TAG" HEAD
echo "Branch $BRANCH is ready: $(git log --oneline "$TAG"..HEAD | wc -l) commits on top of $TAG."
