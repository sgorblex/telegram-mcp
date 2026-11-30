#!/usr/bin/env bash
# Step 3 of follow-upstream.yaml: commit the relocked lockfiles, push sync/<tag> and open its pull
# request. A clean one is merged by sync-merge.yaml once check passes; a conflicting one waits.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

out="$(git rev-parse --git-dir)/fork-sync"
state="$(cat "$out/state")"
[ "$state" != skip ] || exit 0
up="$(cat "$out/version")"

if [ "$state" = clean ]; then
  for d in "${UV_LOCK_DIRS[@]}"; do git add -- "$d/uv.lock"; done
  if ! git diff --cached --quiet; then
    git commit -q -m "chore: relock after merging upstream $up"
  fi
  body="Merges upstream release [$up](${UPSTREAM_URL%.git}/releases/tag/$up) into \`main\`.

It merges by itself once the \`check\` pipeline passes (\`.woodpecker/sync-merge.yaml\`); the merge
is then tagged and released (\`.woodpecker/tag.yaml\`). If \`check\` fails, fix it on this branch."
else
  # shellcheck disable=SC2016  # literal backticks: Markdown code spans
  files="$(sed 's/^/- `/; s/$/`/' "$out/files")"
  body="Upstream release [$up](${UPSTREAM_URL%.git}/releases/tag/$up) conflicts with \`main\` in:

$files

This branch is upstream's tag itself. Resolve the conflicts here (GitHub's *Resolve conflicts*, or
merge \`main\` into this branch locally); once \`check\` passes, it merges by itself.
See \`.woodpecker/fork/README.md\`."
fi

git push -q origin "sync/$up"
gh pr create --repo "$FORK_REPO" --base main --head "sync/$up" \
  --title "Merge upstream $up" --body "$body"
