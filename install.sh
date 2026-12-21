#!/usr/bin/env bash
# Links this repo's Claude Code config into ~/.claude.
# Safe to re-run. Anything already there is backed up first.
#   ./install.sh            install / update links
#   ./install.sh --remove   remove the links (backups are kept)
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
SRC="$REPO/claude"
DEST="$HOME/.claude"
BACKUP="$DEST/backup-$(date +%Y%m%d-%H%M%S)"

# Each item is linked as a whole, except skills, which are linked one by one so
# skills you add yourself in ~/.claude/skills are left alone.
ITEMS=(CLAUDE.md settings.json hooks/protect-files.sh output-styles/terse.md)

link() {  # link <path relative to claude/>
  local rel="$1" src="$SRC/$1" dst="$DEST/$1"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "  ok      $rel"; return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dst" "$BACKUP/$rel"
    echo "  backup  $rel  ->  $BACKUP/$rel"
  fi
  ln -s "$src" "$dst"
  echo "  linked  $rel"
}

unlink_item() {
  local rel="$1" dst="$DEST/$1"
  if [ -L "$dst" ] && [[ "$(readlink "$dst")" == "$SRC/"* ]]; then
    rm "$dst"; echo "  removed $rel"
  fi
}

skills=()
for d in "$SRC"/skills/*/; do skills+=("skills/$(basename "$d")"); done

if [ "${1:-}" = "--remove" ]; then
  echo "Removing links from $DEST"
  for i in "${ITEMS[@]}" "${skills[@]}"; do unlink_item "$i"; done
  echo "Done. Your backups (if any) are in $DEST/backup-*"
  exit 0
fi

command -v claude >/dev/null || echo "Note: Claude Code isn't installed yet. These files will be used once it is."

echo "Linking into $DEST"
chmod +x "$SRC/hooks/protect-files.sh"
for i in "${ITEMS[@]}" "${skills[@]}"; do link "$i"; done

echo
echo "Done. Start a new Claude Code session to pick up the changes."
echo "Update later with: git -C \"$REPO\" pull"
