#!/usr/bin/env bash
# sync-merge.yaml: merge this sync/* pull request now that check passed on it. Only the commit
# check ran on (--match-head-commit): a newer push gets its own run.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/config.sh"
pr="${CI_COMMIT_PULL_REQUEST:?not a pull request pipeline}"

# GitHub computes mergeability lazily: UNKNOWN for a few seconds after a push.
for _ in 1 2 3 4 5 6; do
  read -r state mergeable < <(gh pr view "$pr" --repo "$FORK_REPO" --json state,mergeable \
    --jq '.state + " " + .mergeable')
  [ "$mergeable" = UNKNOWN ] || break
  sleep 5
done

if [ "$state" != OPEN ] || [ "$mergeable" != MERGEABLE ]; then
  echo "sync-merge: #$pr is $state/$mergeable; left for a person (resolve it on its branch)"
  exit 0
fi
gh pr merge "$pr" --repo "$FORK_REPO" --merge --match-head-commit "$CI_COMMIT_SHA"
echo "sync-merge: merged #$pr"
