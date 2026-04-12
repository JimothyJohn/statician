#!/usr/bin/env bash
set -euo pipefail

# Installs the statician Claude Code skill into ~/.claude/skills/statician/
# Re-run any time you pull updates to re-sync.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${SCRIPT_DIR}/.claude/skills/statician"
DEST="${HOME}/.claude/skills/statician"

if [ ! -d "$SRC" ]; then
  echo "Error: $SRC not found. Run this from the statician repo root."
  exit 1
fi

mkdir -p "$(dirname "$DEST")"

if [ -e "$DEST" ] || [ -L "$DEST" ]; then
  echo "Removing existing $DEST"
  rm -rf "$DEST"
fi

cp -R "$SRC" "$DEST"
chmod +x "$DEST/assets/scripts/deploy.sh" 2>/dev/null || true

echo "Installed statician skill to $DEST"
echo "Open Claude Code and invoke it by name: 'statician, build me a ...'"
