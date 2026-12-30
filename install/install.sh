#!/usr/bin/env sh
# Install the isolated-skill-assessment Coda skill into the user skill directory.
# Usage: ./install/install.sh [--dest DIR]
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SRC="$REPO_ROOT/.coda/skills/isolated-skill-assessment"

DEST="${HOME}/.coda/skills/isolated-skill-assessment"
if [ "${1:-}" = "--dest" ]; then
  DEST="${2:?--dest requires a directory}"
fi

if [ ! -f "$SRC/SKILL.md" ]; then
  echo "error: skill source missing: $SRC/SKILL.md" >&2
  exit 1
fi

mkdir -p "$DEST"
# Portable recursive copy without clobbering unrelated files via rsync-only flags.
if command -v rsync >/dev/null 2>&1; then
  rsync -a --delete "$SRC/" "$DEST/"
else
  mkdir -p "$DEST"
  # shellcheck disable=SC2046
  (cd "$SRC" && tar cf - .) | (cd "$DEST" && tar xf -)
fi

echo "Installed skill to: $DEST"
echo "In Coda, run: /skills refresh"
echo "Then invoke: /isolated-skill-assessment"
