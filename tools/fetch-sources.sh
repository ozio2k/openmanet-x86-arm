#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Clone the OpenMANET x86-ARM forks at the commits pinned in omu.lock and
# write fork/firmware/feeds.conf. Safe to re-run: existing clones are fetched
# and checked out at the pinned commit; local changes make it stop.
#
# Usage: tools/fetch-sources.sh
#   OMU_GIT_BASE  where the forks live (default: https://github.com/$OMU_GITHUB_OWNER)
#   OMU_GITHUB_OWNER  GitHub user or organisation that hosts the forks (default: ozio2k)
#   OMU_FIRMWARE_REPO name of the firmware fork's repository (default: openmanet-x86-arm)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOCK="$ROOT/omu.lock"
if [ -z "${OMU_GIT_BASE:-}" ]; then
  OMU_GITHUB_OWNER="${OMU_GITHUB_OWNER:-ozio2k}"
  OMU_GIT_BASE="https://github.com/$OMU_GITHUB_OWNER"
fi
mkdir -p "$ROOT/fork"

grep -vE '^\s*(#|$|OMU_VERSION=)' "$LOCK" | while read -r name commit up_url up_base up_ref; do
  [[ "$name" =~ ^[a-z0-9_-]+$ && "$commit" =~ ^[0-9a-f]{40}$ && "$up_base" =~ ^[0-9a-f]{40}$ ]] \
    || { echo "omu.lock: malformed line for '$name'" >&2; exit 1; }
  dir="$ROOT/fork/$name"
  if [ -d "$dir/.git" ]; then
    if ! git -C "$dir" diff --quiet || ! git -C "$dir" diff --cached --quiet; then
      echo "$dir has local changes; not touching it." >&2; exit 1
    fi
    git -C "$dir" fetch --quiet origin
  else
    # The firmware fork shares its GitHub repository with this project
    # (branch omu/project), so it is named after the project.
    repo="$name"; [ "$name" = firmware ] && repo="${OMU_FIRMWARE_REPO:-openmanet-x86-arm}"
    git clone --quiet "$OMU_GIT_BASE/$repo.git" "$dir"
  fi
  git -C "$dir" remote get-url upstream >/dev/null 2>&1 || git -C "$dir" remote add upstream "$up_url"
  git -C "$dir" fetch --quiet upstream "$up_ref"
  git -C "$dir" checkout --quiet --detach "$commit"
  git -C "$dir" merge-base --is-ancestor "$up_base" "$commit" \
    || { echo "$name: $commit is not based on upstream $up_base" >&2; exit 1; }
  echo "$name: $(git -C "$dir" log --format='%h %s' -1)"
done

# feeds.conf: upstream feeds, with the openmanet feed replaced by the local
# packages fork at its pinned commit.
PKG_COMMIT=$(awk '$1=="packages"{print $2}' "$LOCK")
{
  echo "src-git openmanet file:///work/fork/packages^$PKG_COMMIT"
  grep -v '^src-git openmanet ' "$ROOT/fork/firmware/feeds.conf.default"
} > "$ROOT/fork/firmware/feeds.conf"
echo "feeds.conf written (openmanet feed -> packages $PKG_COMMIT)"
