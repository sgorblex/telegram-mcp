# shellcheck shell=bash disable=SC2034  # sourced by the other scripts
# What differs between the forks that follow their upstream this way; the rest of
# .woodpecker/fork/ is the same file everywhere (README.md).
FORK_REPO=sgorblex/telegram-mcp
UPSTREAM_URL=https://github.com/chigwell/telegram-mcp.git
# Fork tags are v<upstream version>-<SUFFIX>.<n>, the form Renovate on the server expects.
SUFFIX=oauth
# What goes into the image (what Containerfile copies). A merge that changes none of it (docs,
# CI, tests) is not released.
IMAGE_PATHS=(
  Containerfile
  pyproject.toml
  uv.lock
  .python-version
  README.md
  ':(glob)*.py'
  telegram_mcp
)
# Directories whose uv.lock is regenerated after an upstream merge.
UV_LOCK_DIRS=(.)
