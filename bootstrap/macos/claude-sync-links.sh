#!/usr/bin/env bash
# Links the synced Claude folder (~/Documents/sync/.claude, carried by
# Syncthing) into ~/.claude, and its hc-templates folder to
# ~/.config/herdr-core/templates. Only named entries are linked: ~/.claude
# itself holds per-machine session state. Safe to rerun. A real file or dir in the way
# (e.g. one written by `rtk init` or Claude Code before this ran) is moved to
# <name>.bak.<timestamp> and replaced by the link, so the synced config wins.
#
# Usage: claude-sync-links.sh [--dry-run]
set -uo pipefail

DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

SRC="$HOME/Documents/sync/.claude"
DST="$HOME/.claude"
STAMP=$(date +%Y%m%d-%H%M%S)
ENTRIES="CLAUDE.md claudette.md codette.md polish.md claudette-hook.md RTK.md settings.json vale agents commands mods"

if [ ! -d "$SRC" ]; then
  echo "$SRC not found; wait for Syncthing to finish, then rerun" >&2
  exit 1
fi

status=0
link() {
  local src=$1 dst=$2
  if [ ! -e "$src" ]; then
    echo "MISS  $src (not synced yet)"; status=1; return
  fi
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "ok    $dst"; return
  fi
  if [ -L "$dst" ]; then
    echo "fix   $dst (stale symlink -> $(readlink "$dst"))"
    [ "$DRY" = 1 ] || { rm "$dst"; ln -s "$src" "$dst"; }
    return
  fi
  if [ -e "$dst" ]; then
    echo "repl  $dst (real file or dir; backed up to $dst.bak.$STAMP)"
    [ "$DRY" = 1 ] || { mv "$dst" "$dst.bak.$STAMP"; ln -s "$src" "$dst"; }
    return
  fi
  echo "link  $dst"
  [ "$DRY" = 1 ] || { mkdir -p "$(dirname "$dst")"; ln -s "$src" "$dst"; }
}

[ "$DRY" = 1 ] || mkdir -p "$DST"
for name in $ENTRIES; do
  link "$SRC/$name" "$DST/$name"
done
link "$SRC/hc-templates" "$HOME/.config/herdr-core/templates"
exit $status
