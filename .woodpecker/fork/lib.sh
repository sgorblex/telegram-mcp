# shellcheck shell=bash
# Shared by sync.sh, open-pr.sh and tag.sh; sourced, not run. The same file in every fork that follows its
# upstream this way (README.md here); config.sh holds what differs.
set -euo pipefail

FORK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
. "$FORK_DIR/config.sh"

: "${GH_TOKEN:?the gh_fork_token secret is not available to this pipeline}"

# Each step is a new container, whose user may not own the shared workspace.
git config --global --add safe.directory "$PWD"

# Full history, the fork's tags and upstream's release tags. Upstream's go under
# refs/upstream/tags/ so they never mix with the fork's own tags. The token is needed for the
# fork itself (it may be private) and for every push afterwards; the remote keeps it for the
# later steps of the same pipeline.
setup_git() {
  git config user.name "Alessandro Clerici Lorenzini"
  git config user.email "45131494+sgorblex@users.noreply.github.com"
  # FORK_ORIGIN_URL: only to try the scripts against a local copy of the fork.
  git remote set-url origin \
    "${FORK_ORIGIN_URL:-https://x-access-token:${GH_TOKEN}@github.com/${FORK_REPO}.git}"
  # Woodpecker clones shallow and treeless (--depth=1 --filter=tree:0). Make it a full clone:
  # objects fetched from upstream may build on trees the partial clone lacks, which git then asks
  # the fork for, and the fork does not have upstream-only objects ("did not send all necessary
  # objects").
  local full=(--refetch)
  [ -f "$(git rev-parse --git-dir)/shallow" ] && full+=(--unshallow)
  git config --unset remote.origin.partialclonefilter || true
  git config remote.origin.promisor false
  git fetch -q "${full[@]}" origin
  git fetch -q --tags origin '+refs/heads/main:refs/remotes/origin/main'
  git fetch -q --no-tags "$UPSTREAM_URL" '+refs/tags/v*:refs/upstream/tags/v*'
}

# The newest upstream release (vX.Y.Z, no suffix). With an argument, only among the releases
# already merged into that commit: the version the fork is based on.
upstream_latest() {
  git for-each-ref --format='%(refname:lstrip=3)' ${1:+--merged "$1"} refs/upstream/tags \
    | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1 || true
}
