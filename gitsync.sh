#!/usr/bin/env bash
set -euo pipefail

HOSTNAME="$(hostname)"
TIDSSTEMPEL="$(date '+%Y-%m-%d %H:%M:%S')"
echo "=== Starter gitsync på $HOSTNAME [$TIDSSTEMPEL] ==="

REPOS=(
  "$HOME/GitHub/<owner>/Wils-Linux-Legacy"
  "$HOME/GitHub/<owner>/Warlord-Logs-Public"
  "$HOME/GitHub/<owner>/Warlord-Logs-Private"
)

for REPO_DIR in "${REPOS[@]}"; do
  echo "--------------------------------------------------"
  if [[ ! -d "$REPO_DIR" ]]; then
    echo "HOPPER OVER: $REPO_DIR"
    continue
  fi

  echo "Behandler repositorium: $(basename "$REPO_DIR")"
  if ! git -C "$REPO_DIR" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    echo "FEIL: Ikke et git-repo!"
    continue
  fi

  BRANCH="$(git -C "$REPO_DIR" branch --show-current)"
  [[ -z "$BRANCH" ]] && BRANCH="main"

  echo "Henter siste endringer (git fetch --prune)..."
  git -C "$REPO_DIR" fetch --prune origin

  HAD_LOCAL=0
  if [[ -n "$(git -C "$REPO_DIR" status --porcelain)" ]]; then
    git -C "$REPO_DIR" add -A
    COMMIT_MSG="Auto-sync [$HOSTNAME] - $TIDSSTEMPEL"
    echo "Oppretter commit: '$COMMIT_MSG'"
    git -C "$REPO_DIR" commit -m "$COMMIT_MSG"
    HAD_LOCAL=1
  else
    echo "Ingen lokale endringer før rebase."
  fi

  echo "Synkroniserer mot origin/$BRANCH (git pull --rebase --autostash)..."
  git -C "$REPO_DIR" pull --rebase --autostash origin "$BRANCH"

  if [[ "$HAD_LOCAL" -eq 1 ]] || git -C "$REPO_DIR" rev-list --count "origin/$BRANCH..HEAD" > /dev/null 2>&1 && [[ "$(git -C "$REPO_DIR" rev-list --count "origin/$BRANCH..HEAD")" -gt 0 ]]; then
    echo "Pusher til GitHub..."
    git -C "$REPO_DIR" push origin "$BRANCH"
  else
    echo "Ingen endringer å pushe."
  fi
  echo "Siste commit: $(git -C "$REPO_DIR" rev-parse --short HEAD)"
done

echo "--------------------------------------------------"
echo "=== Fullført for $HOSTNAME! ==="
