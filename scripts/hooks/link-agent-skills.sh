#!/usr/bin/env bash
# Expose every skill under ~/.agents/skills (any depth) to Claude Code as
# <config dir>/skills/<name> symlinks (CLAUDE_CONFIG_DIR, else ~/.claude). Idempotent; prunes links whose target is gone.
set -euo pipefail
src="$HOME/.agents/skills"
dst="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
mkdir -p "$dst"

# Prune stale links we created earlier.
for link in "$dst"/*; do
  [ -L "$link" ] || continue
  case "$(readlink "$link")" in "$src"/*) [ -e "$link" ] || rm -f "$link" ;; esac
done

[ -d "$src" ] || exit 0
find -L "$src" \( -name .git -o -path "$src/synced" \) -prune -o -name SKILL.md -print | while read -r skill; do
  dir="$(dirname "$skill")"
  name="$(basename "$dir")"
  target="$dst/$name"
  if [ -L "$target" ]; then
    [ "$(readlink "$target")" = "$dir" ] || ln -sfn "$dir" "$target"
  elif [ ! -e "$target" ]; then
    ln -s "$dir" "$target"
  fi  # a real dir/file of the same name wins; leave it alone
done
