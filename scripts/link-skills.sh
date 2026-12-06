#!/usr/bin/env bash
set -euo pipefail

# Dev-only script for maintainers of this repo, not a supported installer.
#
# Links every skill in the repository into ~/.claude/skills. Each entry is a
# symlink into the checkout the script runs from, so a `git pull` is all that's
# needed to keep installed skills up to date. Running it from a worktree points
# the links at that worktree; run it from the main checkout to point them back.
#
# It also makes sure ~/.agents/skills is a symlink to the main checkout (the
# repo itself, for Codex and other Agent Skills-compatible harnesses), creating
# it when missing.

REPO="$(cd "$(dirname "$0")/.." && pwd)"
DESTS=("$HOME/.claude/skills")
AGENTS_LINK="$HOME/.agents/skills"

# The main checkout, even when this runs from a worktree.
MAIN="$(dirname "$(git -C "$REPO" rev-parse --path-format=absolute --git-common-dir)")"

if [ -L "$AGENTS_LINK" ]; then
  resolved="$(readlink -f "$AGENTS_LINK")"
  if [ "$resolved" = "$MAIN" ]; then
    echo "ok $AGENTS_LINK -> $MAIN"
  else
    echo "warning: $AGENTS_LINK points to $resolved, not $MAIN; leaving it." >&2
  fi
elif [ -e "$AGENTS_LINK" ]; then
  echo "warning: $AGENTS_LINK exists and is not a symlink; leaving it." >&2
else
  mkdir -p "$(dirname "$AGENTS_LINK")"
  ln -s "$MAIN" "$AGENTS_LINK"
  echo "linked $AGENTS_LINK -> $MAIN"
fi

# Collect the repo's skills once, link into every destination. `deprecated/`
# is retired, so it is skipped. `in-progress/` and `misc/` are linked.
names=()
srcs=()
while IFS= read -r -d '' skill_md; do
  src="$(dirname "$skill_md")"
  names+=("$(basename "$src")")
  srcs+=("$src")
done < <(find "$REPO/skills" -name SKILL.md -not -path '*/node_modules/*' -not -path '*/deprecated/*' -print0)

for DEST in "${DESTS[@]}"; do
  # If $DEST is a symlink that resolves into this repo, we'd end up writing the
  # per-skill symlinks back into the repo's own skills/ tree. Detect and bail
  # out instead of polluting the working copy.
  if [ -L "$DEST" ]; then
    resolved="$(readlink -f "$DEST")"
    case "$resolved" in
      "$REPO"|"$REPO"/*)
        echo "error: $DEST is a symlink into this repo ($resolved)." >&2
        echo "Remove it (rm \"$DEST\") and re-run; the script will recreate it as a real dir." >&2
        exit 1
        ;;
    esac
  fi

  mkdir -p "$DEST"

  for i in "${!names[@]}"; do
    name="${names[$i]}"
    src="${srcs[$i]}"
    target="$DEST/$name"

    if [ -e "$target" ] && [ ! -L "$target" ]; then
      rm -rf "$target"
    fi

    ln -sfn "$src" "$target"
    echo "linked $name -> $src ($DEST)"
  done
done
