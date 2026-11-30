#!/usr/bin/env bash
# Step 1 of follow-upstream.yaml: prepare branch sync/<tag> merging upstream's newest release into
# main. Leaves its verdict in .git/fork-sync/ for the next steps:
#   state   skip | clean | conflict
#   version the upstream tag, e.g. v0.8.0
#   files   (conflict only) the files git could not merge
# Lockfile conflicts (uv.lock in UV_LOCK_DIRS) are not real conflicts: upstream's copy is taken and
# the relock step regenerates it. Any other conflict leaves the branch at upstream's tag, so the
# pull request shows the conflict and is resolved there.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

setup_git
out="$(git rev-parse --git-dir)/fork-sync"
mkdir -p "$out"
verdict() { echo "$1" > "$out/state"; echo "follow-upstream: $2"; }

up="$(upstream_latest)"
[ -n "$up" ] || { echo "follow-upstream: no release tags found at $UPSTREAM_URL" >&2; exit 1; }
echo "$up" > "$out/version"

if git merge-base --is-ancestor "refs/upstream/tags/$up" origin/main; then
  verdict skip "main already contains upstream $up"
  exit 0
fi
if git ls-remote --exit-code --heads origin "sync/$up" > /dev/null; then
  verdict skip "sync/$up already exists: its pull request is still open"
  exit 0
fi

git checkout -q -B "sync/$up" origin/main
if git merge -q --no-ff --no-edit -m "Merge upstream $up" "refs/upstream/tags/$up"; then
  verdict clean "merged upstream $up cleanly"
  exit 0
fi

mapfile -t conflicts < <(git diff --name-only --diff-filter=U)
lockfiles=" "
for d in "${UV_LOCK_DIRS[@]}"; do
  if [ "$d" = . ]; then lockfiles+="uv.lock "; else lockfiles+="${d%/}/uv.lock "; fi
done
only_locks=1
for f in "${conflicts[@]}"; do
  case "$lockfiles" in *" $f "*) ;; *) only_locks=0 ;; esac
done

if [ "$only_locks" = 1 ]; then
  git checkout -q --theirs -- "${conflicts[@]}"
  git add -- "${conflicts[@]}"
  git commit -q --no-edit
  verdict clean "merged upstream $up; took upstream's ${conflicts[*]} for relocking"
  exit 0
fi

git merge --abort
git checkout -q -B "sync/$up" "refs/upstream/tags/$up^{commit}"
printf '%s\n' "${conflicts[@]}" > "$out/files"
verdict conflict "upstream $up conflicts with main in: ${conflicts[*]}"
