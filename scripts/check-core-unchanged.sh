#!/bin/bash
# Checks that the security core of Tails is unchanged in the Bêşop branch.
#   check-core-unchanged.sh <tails-source-tree> [tag, default 7.17] [branch, default HEAD]
# Three checks, all must pass, otherwise do not build:
#  1. Allow list: EVERY file that differs between tag and branch (changed, new, deleted, renamed,
#     permissions, submodules) must be listed in allowed-changes.txt. Uncommitted files count as findings.
#  2. Core list: no path from core-paths.txt may differ (second safety net in case the allow list grows too wide).
#  3. Pinned files (pinned.sha256): allowed files that contain program code must have exactly the reviewed content.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"
Q="${1:?tails source tree missing}"; TAG="${2:-7.17}"; BRANCH="${3:-HEAD}"
cd "$Q"
M="$(git rev-parse -q --verify "refs/tags/$TAG^{commit}")" || { echo "Tag $TAG is missing."; exit 2; }
Z="$(git rev-parse -q --verify "$BRANCH^{commit}")" || { echo "Branch $BRANCH is missing."; exit 2; }
if [ -f "$H/tag-$TAG.sha1" ]; then
  [ "$M" = "$(grep -v '^#' "$H/tag-$TAG.sha1" | head -1)" ] || { echo "Tag $TAG does not point to the recorded commit."; exit 2; }
else echo "Recorded commit for tag $TAG is missing (scripts/tag-$TAG.sha1)."; exit 2; fi
FINDINGS=0

mapfile -t ALLOWED < <(grep -v -e '^#' -e '^$' "$H/allowed-changes.txt")
[ "${#ALLOWED[@]}" -ge 20 ] || { echo "Allow list is missing or too short."; exit 2; }
allowed() { # exact path, or pattern with * only in the file name (same folder)
  local f="$1" m
  for m in "${ALLOWED[@]}"; do
    if [[ "$m" == *\** ]]; then
      # shellcheck disable=SC2053
      [[ "${f%/*}" == "${m%/*}" && "${f##*/}" == ${m##*/} ]] && return 0
    else
      [ "$f" = "$m" ] && return 0
    fi
  done
  return 1
}

# 1a. committed differences (without rename detection: old and new name both count)
while IFS= read -r -d '' f; do
  allowed "$f" || { echo "FINDING (not allowed, committed): $f"; FINDINGS=$((FINDINGS+1)); }
done < <(git diff --no-renames --name-only -z "$M" "$Z")
# 1b. working tree: changed and new files, including those hidden by .gitignore
while IFS= read -r -d '' f; do
  case "$f" in vagrant/.vagrant/*) continue;; esac   # Vagrant state folder on the build machine, does not go into the image
  echo "FINDING (working tree, not committed): $f"; FINDINGS=$((FINDINGS+1))
done < <(git diff --name-only -z "$Z"; git ls-files -z --others -- config auto vagrant lib bin po data debian Rakefile .gitmodules)

# 2. core list
N=0
while IFS= read -r p; do
  case "$p" in ""|\#*) continue;; esac
  N=$((N+1))
  git cat-file -e "$M:$p" 2>/dev/null || { echo "MISSING in $TAG: $p (check the core list)"; FINDINGS=$((FINDINGS+1)); continue; }
  git diff --quiet "$M" "$Z" -- "$p" || { echo "FINDING (core, committed): $p"; git diff --stat "$M" "$Z" -- "$p" | sed 's/^/    /'; FINDINGS=$((FINDINGS+1)); }
  [ -z "$(git ls-files --others -- "$p" | grep -v '^vagrant/\.vagrant/')" ] || { echo "FINDING (core, new file in working tree): $p"; FINDINGS=$((FINDINGS+1)); }
done < "$H/core-paths.txt"
[ "$N" -ge 80 ] || { echo "Core list is missing or too short ($N paths)."; exit 2; }

# 3. Pinned files: allowed, but with program code inside. Their content in the branch must be exactly the reviewed one.
F=0
while read -r sum p; do
  case "$sum" in ""|\#*) continue;; esac
  F=$((F+1))
  ACTUAL="$(git cat-file blob "$Z:$p" 2>/dev/null | sha256sum | cut -d' ' -f1)"
  [ "$ACTUAL" = "$sum" ] || { echo "FINDING (pinned file has different content): $p"; FINDINGS=$((FINDINGS+1)); }
done < "$H/pinned.sha256"
[ "$F" -ge 15 ] || { echo "List of pinned files is missing or too short ($F)."; exit 2; }

if [ "$FINDINGS" -gt 0 ]; then echo "ERROR: $FINDINGS difference(s). Do not build."; exit 1; fi
echo "✓ Security core unchanged: differences only in the $(git diff --no-renames --name-only "$M" "$Z" | wc -l) allowed files, $N core paths identical to tag $TAG ($(git rev-parse --short "$Z"))."
