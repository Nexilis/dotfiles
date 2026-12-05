#!/usr/bin/env bash
# Symlink dotfiles into place. Idempotent and cross-platform (macOS + Linux).
#
# The repo is the source of truth. Live config points at the repo via symlinks,
# so editing a live file edits the repo file and changes are tracked directly.
#
# Maps:
#   config/<name>  ->  ~/.config/<name>
#   home/<name>    ->  ~/<name>
#   home/.claude/themes -> ~/.claude/themes  (nested: ~/.claude holds session
#                                          state, so only the themes subdir is
#                                          linked, never the whole dir. .claude
#                                          is therefore skipped by the home pass)
#   omp/config.yml -> ~/.omp/agent/config.yml (nested file: ~/.omp/agent also
#                                          holds the auth store and sessions, so
#                                          only single files are linked)
#   nchat/{ui,key,color}.conf -> ~/.config/nchat/ (macOS only; nested files:
#                                          the dir also holds sessions and history)
#   herdr-core/config.toml -> ~/.config/herdr-core/config.toml (macOS only;
#                                          nested file: the dir also holds the
#                                          hc templates link from the synced
#                                          Claude folder)
#   herdr-app/{settings,keys}.json -> ~/.config/herdr-app/ (macOS only;
#                                          nested files: the dir also holds the
#                                          app's state, socket and mods)
#   gh/config.yml  ->  ~/.config/gh/config.yml (nested file: hosts.yml next to
#                                          it holds the auth token)
#   config/nushell/config.nu -> ~/Library/Application Support/nushell/config.nu
#                                          (macOS only: nushell's config dir there
#                                          also holds history and data, so only
#                                          the file is linked)
#
# Usage: _link.sh [--dry-run] [--force]
#   --dry-run  print what would happen, change nothing
#   --force    replace live dirs/files that differ from the repo
#
# Default is safe. It links targets that are absent or already identical to the
# repo and repoints stale symlinks. It SKIPS real dirs/files whose content
# differs from the repo, so machine-local state (history, plugins, app
# caches) and diverged config are never clobbered without --force. Replaced
# targets are backed up to <target>.bak.<timestamp>.

set -euo pipefail
shopt -s dotglob nullglob

DRY=0
FORCE=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    --force)   FORCE=1 ;;
    *) echo "unknown arg: $a" >&2; exit 2 ;;
  esac
done

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$SCRIPT_DIR/.." && pwd)
STAMP=$(date +%Y%m%d-%H%M%S)

# same_content SRC DST -> 0 if identical content (dir tree or file), else 1.
same_content() {
  local src=$1 dst=$2
  if [ -d "$src" ] && [ -d "$dst" ]; then
    diff -rq "$src" "$dst" >/dev/null 2>&1
  elif [ -f "$src" ] && [ -f "$dst" ]; then
    cmp -s "$src" "$dst"
  else
    return 1
  fi
}

# link_one SRC DST: create DST as a symlink to SRC, per the safety rules above.
link_one() {
  local src=$1 dst=$2

  if [ -L "$dst" ]; then
    if [ "$(readlink "$dst")" = "$src" ]; then
      echo "ok    $dst -> repo"
      return
    fi
    echo "fix   $dst (stale symlink -> $(readlink "$dst"))"
    [ "$DRY" = 1 ] || { rm "$dst"; ln -s "$src" "$dst"; }
    return
  fi

  if [ -e "$dst" ]; then
    if same_content "$src" "$dst"; then
      echo "link  $dst (identical to repo; backup + symlink)"
    elif [ "$FORCE" = 1 ]; then
      echo "force $dst (differs from repo; backup + symlink)"
    else
      echo "SKIP  $dst (differs from repo; reconcile then rerun, or --force)"
      return
    fi
    [ "$DRY" = 1 ] || { mv "$dst" "$dst.bak.$STAMP"; ln -s "$src" "$dst"; }
    return
  fi

  echo "link  $dst (absent; symlink)"
  [ "$DRY" = 1 ] || ln -s "$src" "$dst"
}

[ "$DRY" = 1 ] && echo "(dry-run; no changes)"
echo "repo: $REPO"

mkdir -p "$HOME/.config"
for src in "$REPO"/config/*/; do
  src=${src%/}
  link_one "$src" "$HOME/.config/$(basename "$src")"
done

# Entries under home/ that must NOT be symlinked wholesale, because the live
# directory also holds machine-local state. Only the named subdirs get linked,
# by the nested pass below.
NESTED_ONLY=".claude"

for src in "$REPO"/home/*; do
  name=$(basename "$src")
  case " $NESTED_ONLY " in
    *" $name "*) continue ;;
  esac
  link_one "$src" "$HOME/$name"
done

# Nested links: a specific subdir under a parent we must not symlink wholesale.
# ~/.claude holds session state (projects, history, todos), so link only themes/.
if [ -d "$REPO/home/.claude/themes" ]; then
  mkdir -p "$HOME/.claude"
  link_one "$REPO/home/.claude/themes" "$HOME/.claude/themes"
fi

# omp keeps its config files next to the auth store (agent.db) and sessions in
# ~/.omp/agent, so link only these files and never the dir, to keep credentials
# and local state out of this public repo. models.yml can reference API keys for
# custom providers; keep it to routing/overrides only (no secrets) here.
for f in config.yml models.yml extensions/keep-awake.ts; do
  if [ -f "$REPO/omp/$f" ]; then
    mkdir -p "$(dirname "$HOME/.omp/agent/$f")"
    link_one "$REPO/omp/$f" "$HOME/.omp/agent/$f"
  fi
done

# nchat keeps account sessions (profiles/) and the message cache (history/) in
# ~/.config/nchat, so link only the settings files. app.conf stays local: it
# holds proxy credentials and per-machine paths.
if [ "$(uname)" = Darwin ]; then
  for f in ui.conf key.conf color.conf; do
    if [ -f "$REPO/nchat/$f" ]; then
      mkdir -p "$HOME/.config/nchat"
      link_one "$REPO/nchat/$f" "$HOME/.config/nchat/$f"
    fi
  done
fi

# ~/.config/herdr-core also holds the hc templates link that
# claude-sync-links.sh makes, so link only the config file.
if [ "$(uname)" = Darwin ] && [ -f "$REPO/herdr-core/config.toml" ]; then
  mkdir -p "$HOME/.config/herdr-core"
  link_one "$REPO/herdr-core/config.toml" "$HOME/.config/herdr-core/config.toml"
fi

# Herdr.app keeps its state, socket and installed mods in ~/.config/herdr-app,
# so link only the settings and key bindings.
if [ "$(uname)" = Darwin ]; then
  for f in settings.json keys.json; do
    if [ -f "$REPO/herdr-app/$f" ]; then
      mkdir -p "$HOME/.config/herdr-app"
      link_one "$REPO/herdr-app/$f" "$HOME/.config/herdr-app/$f"
    fi
  done
fi

# gh keeps the auth token in hosts.yml next to config.yml, so link only the
# config file.
if [ -f "$REPO/gh/config.yml" ]; then
  mkdir -p "$HOME/.config/gh"
  link_one "$REPO/gh/config.yml" "$HOME/.config/gh/config.yml"
fi

# On macOS nushell reads ~/Library/Application Support/nushell, not ~/.config.
if [ "$(uname)" = Darwin ] && [ -f "$REPO/config/nushell/config.nu" ]; then
  nu_dir="$HOME/Library/Application Support/nushell"
  mkdir -p "$nu_dir"
  link_one "$REPO/config/nushell/config.nu" "$nu_dir/config.nu"
fi
