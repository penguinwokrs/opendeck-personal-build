#!/usr/bin/env bash
set -euo pipefail

ROOT="${OPENDECK_WORKSPACE_ROOT:-/home/owner/projects/github.com/penguinwokrs}"
PUSH=false
for arg in "$@"; do
  case "$arg" in
    --push) PUSH=true ;;
    *) echo "Usage: $0 [--push]" >&2; exit 2 ;;
  esac
done

export GIT_COMMITTER_NAME="penguinwokrs"
export GIT_COMMITTER_EMAIL="6317094+penguinwokrs@users.noreply.github.com"

sync_repo() {
  local name="$1"
  local tip_branch="$2"
  local dir="$ROOT/$name"
  echo "=== [$name] Fetching upstream & rebasing stack ($tip_branch) ==="
  git -C "$dir" config rerere.enabled true
  git -C "$dir" fetch upstream
  git -C "$dir" checkout main
  git -C "$dir" merge --ff-only upstream/main
  git -C "$dir" checkout "$tip_branch"
  git -C "$dir" rebase --update-refs upstream/main
  if $PUSH; then
    echo "=== [$name] Pushing main & updated branches to origin ==="
    git -C "$dir" push origin main
    git -C "$dir" push --force-with-lease origin "$tip_branch"
  fi
}

sync_repo "rust" "feat/binary-batch-and-transparency"
sync_repo "opendeck-akp05" "feat/binary-batch-transport"
sync_repo "OpenDeck" "feat/ideal-compositor"

echo "All repositories synced cleanly!"
