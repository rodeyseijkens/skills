#!/usr/bin/env bash
set -euo pipefail

# Dev-only script for maintainers of this repo, not a supported installer.
#
# Links the repository's skills into every agent config directory in $HOME.
# Two kinds exist, each handled in its own way:
#
#   Claude Code (`.claude*`, e.g. .claude, .claude_work)
#     Per-skill symlinks into <dir>/skills, so a config dir can mix linked
#     repo skills with skills it syncs itself (its `synced/` subfolder is
#     never touched). A `git pull` is all that's needed to stay up to date.
#
#   Agent Skills compatible harnesses (`.agents*`, e.g. .agents)
#     <dir>/skills is a single symlink to the repo's skills/ tree.
#
# By default every `.claude*` and `.agents*` directory in $HOME is a target.
# Pass `--sync=.claude,.claude_work` to sync only specific ones (names are
# taken relative to $HOME; absolute paths also work).
#
# Running from a worktree points the links at that worktree; run it from the
# main checkout to point them back.

REPO="$(cd "$(dirname "$0")/.." && pwd)"
# The main checkout, even when this runs from a worktree.
MAIN="$(dirname "$(git -C "$REPO" rev-parse --path-format=absolute --git-common-dir)")"

usage() {
  cat <<'EOF'
Usage: link-skills.sh [--sync=DIR[,DIR...]]

  --sync   Comma-separated config dirs to sync (e.g. --sync=.claude,.claude_work,.agents).
           Relative names are taken under $HOME; absolute paths work too.
           Names must start with .claude or .agents.
           Default: every .claude* and .agents* directory in $HOME.
  -h, --help  Show this help.
EOF
}

SYNC_SPEC=""
while [ $# -gt 0 ]; do
  case "$1" in
    --sync=*) SYNC_SPEC="${1#--sync=}"; shift ;;
    --sync)   [ $# -ge 2 ] || { echo "error: --sync requires a value, e.g. --sync=.claude,.claude_work" >&2; exit 2; }
              SYNC_SPEC="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown argument: $1 (see --help)" >&2; exit 2 ;;
  esac
done

CLAUDE_DESTS=()
AGENTS_DIRS=()
add_target() {
  local path="$1" name
  name="$(basename "$path")"
  case "$name" in
    .claude*) CLAUDE_DESTS+=("$path/skills") ;;
    .agents*) AGENTS_DIRS+=("$path") ;;
    *) echo "error: '$path' is neither a .claude* nor a .agents* directory" >&2; exit 2 ;;
  esac
}

if [ -n "$SYNC_SPEC" ]; then
  IFS=',' read -ra parts <<< "$SYNC_SPEC"
  for p in "${parts[@]}"; do
    p="$(printf '%s' "$p" | tr -d '[:space:]')"
    [ -z "$p" ] && continue
    case "$p" in
      /*) add_target "$p" ;;
      *)  add_target "$HOME/$p" ;;
    esac
  done
  if [ ${#CLAUDE_DESTS[@]} -eq 0 ] && [ ${#AGENTS_DIRS[@]} -eq 0 ]; then
    echo "error: --sync given but no usable entries in '$SYNC_SPEC'" >&2
    exit 2
  fi
else
  # Auto-detect: every .claude* and .agents* directory in $HOME.
  # Files (e.g. the ~/.claude.json login file) are skipped by -d.
  for d in "$HOME"/.claude* "$HOME"/.agents*; do
    [ -d "$d" ] || continue
    add_target "$d"
  done
  # Nothing detected: keep the historic defaults.
  [ ${#CLAUDE_DESTS[@]} -eq 0 ] && CLAUDE_DESTS=("$HOME/.claude/skills")
  [ ${#AGENTS_DIRS[@]} -eq 0 ] && AGENTS_DIRS=("$HOME/.agents")
fi

# --- .agents* dirs: point <dir>/skills at the repo's skills/ tree ----------
if [ ${#AGENTS_DIRS[@]} -gt 0 ]; then
for dir in "${AGENTS_DIRS[@]}"; do
  link="$dir/skills"
  if [ -L "$link" ]; then
    resolved="$(readlink -f "$link")"
    if [ "$resolved" = "$MAIN/skills" ]; then
      echo "ok $link -> $MAIN/skills"
    else
      echo "warning: $link points to $resolved, not $MAIN/skills; leaving it." >&2
    fi
  elif [ -e "$link" ]; then
    echo "warning: $link exists and is not a symlink; leaving it." >&2
  else
    mkdir -p "$dir"
    ln -s "$MAIN/skills" "$link"
    echo "linked $link -> $MAIN/skills"
  fi
done
fi

# --- .claude* dirs: per-skill symlinks into <dir>/skills --------------------
# Collect the repo's skills once, link into every destination. `deprecated/`
# is retired, so it is skipped. `in-progress/` and `misc/` are linked.
names=()
srcs=()
while IFS= read -r -d '' skill_md; do
  src="$(dirname "$skill_md")"
  names+=("$(basename "$src")")
  srcs+=("$src")
done < <(find "$REPO/skills" -name SKILL.md -not -path '*/node_modules/*' -not -path '*/deprecated/*' -print0)

if [ ${#CLAUDE_DESTS[@]} -gt 0 ]; then
for DEST in "${CLAUDE_DESTS[@]}"; do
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
fi
