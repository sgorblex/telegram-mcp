#!/usr/bin/env bash
# Step 2 of follow-upstream.yaml, in the uv image: regenerate uv.lock after a clean merge, so the
# fork's own dependency changes and upstream's agree (`uv sync --locked` in check fails otherwise).
# The uv release matches check.yaml's: a newer uv rewrites the lockfile format and every later
# upstream merge would conflict on it.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/config.sh"

[ "$(cat .git/fork-sync/state)" = clean ] || exit 0
for d in "${UV_LOCK_DIRS[@]}"; do
  (cd "$d" && uv lock)
done
