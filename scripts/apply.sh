#!/bin/bash
# Applies the Bêşop changes to a clean Tails source tree (tag 7.17) as branch besop-7.17.
#   apply.sh <tails-source-tree> [tekili_<version>_amd64.deb]
# Steps: verify the tag (signature) → branch from the tag → apply the patch series from patches/
#        → optionally add the Têkilî package as its own commit → check the security core against the tag.
# Stops on every error. An existing branch besop-7.17 is never overwritten.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; R="$(cd "$H/.." && pwd)"
Q="${1:?tails source tree missing}"; DEB="${2:-}"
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
if [ -n "$DEB" ]; then
  [ -f "$DEB" ] || { echo "$DEB is missing"; exit 1; }
  # Only the Têkilî package is allowed (a package called tor or ferm would replace the core), and only with
  # the checksum recorded in scripts/tekili-package.sha256.
  [ "$(dpkg-deb -f "$DEB" Package)" = tekili ] || { echo "The package is not called tekili."; exit 1; }
  [[ "$(basename -- "$DEB")" =~ ^tekili_[0-9A-Za-z.+~-]+_amd64\.deb$ ]] || { echo "File name must be tekili_<version>_amd64.deb."; exit 1; }
  EXPECTED="$(awk '{print $1}' "$H/tekili-package.sha256")"
  [ -n "$EXPECTED" ] && [ "$(sha256sum -- "$DEB" | cut -d' ' -f1)" = "$EXPECTED" ] || { echo "Checksum of the Têkilî package does not match scripts/tekili-package.sha256."; exit 1; }
  mkdir -p config/chroot_local-packages
  cp -- "$DEB" config/chroot_local-packages/
  git add -f -- config/chroot_local-packages/"$(basename -- "$DEB")"
  git "${GIT_ID[@]}" commit -q -m "Bêşop: add the Têkilî package ($(basename "$DEB"))"
fi
"$H/check-core-unchanged.sh" "$Q" "$TAG" HEAD
echo "Branch $BRANCH is ready: $(git log --oneline "$TAG"..HEAD | wc -l) commits on top of $TAG."
