# How this fork follows upstream and releases

This repository is a fork that carries a few changes on top of its upstream (`config.sh` names
it). It is deployed on the `oci` server, where Renovate proposes each new image in the server's
config repository: that pull request is the one review that deploys anything. Everything here
exists so the fork needs no attention otherwise. Dependencies are upstream's: they arrive with
upstream's releases.

The files under `.woodpecker/fork/` are the same in every fork run this way; only `config.sh`
differs. None of them exist upstream, so merging upstream never touches them.

## The flow

1. **Following upstream** (`follow-upstream.yaml`, weekly cron `follow-upstream`). If upstream has
   a release `vX.Y.Z` that `main` does not contain, it opens a pull request `Merge upstream vX.Y.Z`
   from branch `sync/vX.Y.Z`: `main` with that tag merged in, and `uv.lock` regenerated
   (`relock.sh`). A conflict only in `uv.lock` is resolved that way too.
2. **Auto-merge** (`sync-merge.yaml`). When `check` passes on a `sync/*` pull request, it is merged
   as a merge commit.
3. **Releasing** (`tag.yaml`). After `check` passes on `main`, a commit that changes what goes into
   the images (`IMAGE_PATHS`) is tagged `v<upstream base>-<suffix>.<n>`. `n` restarts at 1 when
   the upstream base changes. The tag starts `release.yaml`, which pushes the images; Renovate
   then proposes them on the server.

Your own changes go through a pull request into `main` as usual; merging it releases them (step 3).
Nothing is tagged by hand.

## When something needs a person

- **A conflicting sync pull request.** The branch is upstream's tag itself, and the pull request
  lists the files. Resolve it there (*Resolve conflicts* on GitHub, or merge `main` into the branch
  locally and push). `check` runs again and step 2 merges it. If `uv.lock` was among the files,
  regenerate it with the uv release `check.yaml` uses.
- **A sync pull request whose `check` fails.** Upstream changed something the fork's changes rely
  on. Fix it on the branch; step 2 merges it once `check` passes.
- While a sync pull request is open, the weekly run does nothing. A newer upstream release is
  picked up after it is merged (or closed, with its branch deleted).

GitHub sends no notification for these pull requests, since they are opened with your own token:
check the pull request list now and then.

## Syncing by hand

Merge the upstream tag into `main`; never rebase `main` onto upstream (it rewrites the history the
release tags point at, and the weekly run merges, not rebases):

```bash
git fetch <upstream remote> --tags
git switch main && git merge --no-ff vX.Y.Z    # then push; step 3 tags it
```

## Setup

- Woodpecker secret `gh_fork_token`, for events `push`, `pull_request` and `cron`: a fine-grained
  GitHub token for this repository with *Contents* and *Pull requests* read/write. It pushes the
  `sync/*` branches and the tags and opens and merges the pull requests. When it expires, steps
  1–3 fail until it is replaced.
- Woodpecker cron `follow-upstream` on branch `main`, weekly.
- GitHub setting *Automatically delete head branches*, so merged `sync/*` branches go away.
