#!/usr/bin/env bash
# tag.yaml: after check passes on main, tag the commit as a release when it changes what goes into
# the images (IMAGE_PATHS). The tag is v<upstream base>-<SUFFIX>.<n>:
#   - upstream base: the newest upstream release merged into main;
#   - n: one more than the last fork tag on that base, or 1 when the base is new (after a sync).
# Pushing the tag starts release.yaml, and Renovate proposes the images on the server.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

setup_git
base="$(upstream_latest HEAD)"
[ -n "$base" ] || { echo "tag: no upstream release is merged into HEAD" >&2; exit 1; }

if git tag --points-at HEAD | grep -qE -- "-${SUFFIX}\.[0-9]+\$"; then
  echo "tag: HEAD is already released as $(git tag --points-at HEAD | tr '\n' ' ')"
  exit 0
fi

last="$(git tag -l "${base}-${SUFFIX}.*" | grep -E "^${base//./\\.}-${SUFFIX}\.[0-9]+\$" | sort -V | tail -n 1 || true)"
if [ -z "$last" ]; then
  n=1
elif git diff --quiet "$last" HEAD -- "${IMAGE_PATHS[@]}"; then
  echo "tag: nothing that goes into the images changed since $last"
  exit 0
else
  n=$(( ${last##*.} + 1 ))
fi

new="${base}-${SUFFIX}.${n}"
git tag -a "$new" -m "Release $new: upstream $base plus this fork's changes" HEAD
git push -q origin "refs/tags/$new"
echo "tag: released $new${last:+ (previous: $last)}"
