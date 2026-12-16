#!/usr/bin/env bash
set -euo pipefail

# Dev-only script for maintainers of this repo, not a supported installer.
#
# Links the repository's skills into every agent config directory in $HOME.
# Two kinds of target exist, each handled in its own way:
#
#   Claude Code (`.claude*`, e.g. .claude, .claude_work)
#     Per-skill symlinks into <dir>/skills, so a config dir can mix linked
#     repo skills with skills it syncs itself. The config dir's own `synced/`
#     subfolder is never created, modified or removed. Pre-existing real
#     directories in <dir>/skills are never deleted; they are skipped with a
#     warning.
#
#   Agent Skills compatible harnesses (`.agents*`, e.g. .agents)
#     <dir>/skills is a single symlink to the MAIN checkout's skills/ tree
#     (always the main checkout, never a worktree).
#
# Per-skill symlinks for .claude* dirs point at the checkout this script runs
# from: running it from a worktree points the links at that worktree; run it
# from the main checkout to point them back.
#
# The repo's own gitignored synced/ bundle (org-provisioned skills kept
# machine-locally) is linked like any other skill; names are flattened into
# <dir>/skills/<name>, last write wins.
# By default every `.claude*` and `.agents*` directory in $HOME is a target.
# Pass `--sync=.claude,.claude_work` to sync only specific ones (names are
# taken relative to $HOME; absolute paths also work). Named targets must
# already exist; unknown or missing targets are a hard error, never created.
# If neither kind of directory exists, ~/.claude and ~/.agents are created.
#
# --hook also installs scripts/hooks/link-agent-skills.sh into every targeted
# .claude* dir as <dir>/hooks/link-agent-skills.sh and registers it as a
# SessionStart hook in <dir>/settings.json (created if missing; other
# settings and hooks are kept). At each session start that hook re-links
# ~/.agents/skills into the config dir, so links point at the main checkout
# again even after this script ran from a worktree. Needs jq.

HERE="$(cd "$(dirname "$0")/.." && pwd)"
if ! COMMON_DIR="$(git -C "$HERE" rev-parse --path-format=absolute --git-common-dir)"; then
  echo "error: $HERE is not inside a git repository" >&2
  exit 1
fi
# The main checkout, even when this runs from a worktree.
MAIN="$(cd "$(dirname "$COMMON_DIR")" && pwd -P)"
HERE="$(cd "$HERE" && pwd -P)"

[ -d "$HERE/skills" ] || { echo "error: $HERE/skills not found" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: link-skills.sh [--sync=DIR[,DIR...]] [--hook]

  --sync   Comma-separated config dirs to sync (e.g. --sync=.claude,.claude_work,.agents).
           Relative names are taken under $HOME; absolute paths work too.
           Names must start with .claude or .agents.
           Default: every .claude* and .agents* directory in $HOME.
  --hook   Also install the link-agent-skills SessionStart hook into each
           targeted .claude* dir (hooks/ and settings.json). Needs jq.
  -h, --help  Show this help.
EOF
}

SYNC_SPEC=""
SYNC_GIVEN=0
INSTALL_HOOK=0
while [ $# -gt 0 ]; do
  case "$1" in
    --sync=*) SYNC_SPEC="${1#--sync=}"; SYNC_GIVEN=1; shift ;;
    --sync)   [ $# -ge 2 ] || { echo "error: --sync requires a value, e.g. --sync=.claude,.claude_work" >&2; exit 2; }
              SYNC_SPEC="$2"; SYNC_GIVEN=1; shift 2 ;;
    --hook)   INSTALL_HOOK=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown argument: $1 (see --help)" >&2; exit 2 ;;
  esac
done

CLAUDE_DESTS=()
AGENTS_DIRS=()
add_target() {
  local path="$1" name
  if [ ! -d "$path" ]; then
    echo "error: --sync target '$path' does not exist or is not a directory" >&2
    exit 2
  fi
  path="$(cd "$path" && pwd -P)"
  name="$(basename "$path")"
  case "$name" in
    .claude*) CLAUDE_DESTS+=("$path/skills") ;;
    .agents*) AGENTS_DIRS+=("$path") ;;
    *) echo "error: '$path' is neither a .claude* nor a .agents* directory" >&2; exit 2 ;;
  esac
}

if [ "$SYNC_GIVEN" -eq 1 ]; then
  # Trim only leading/trailing whitespace per entry; interior spaces are kept.
  entries=()
  parts=()
  IFS=',' read -ra parts <<< "$SYNC_SPEC"
  for p in ${parts[@]+"${parts[@]}"}; do
    p="$(printf '%s' "$p" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [ -n "$p" ] && entries+=("$p")
  done
  if [ ${#entries[@]} -eq 0 ]; then
    echo "error: --sync given but empty (e.g. --sync=.claude,.claude_work)" >&2
    exit 2
  fi
  for p in "${entries[@]}"; do
    case "$p" in
      /*) add_target "$p" ;;
      *)  add_target "$HOME/$p" ;;
    esac
  done
else
  # Auto-detect: every .claude* and .agents* directory in $HOME.
  # Files (e.g. the ~/.claude.json login file) are skipped by -d.
  for d in "$HOME"/.claude* "$HOME"/.agents*; do
    [ -d "$d" ] || continue
    add_target "$d"
  done
  # Nothing detected at all: keep the historic defaults.
  if [ ${#CLAUDE_DESTS[@]} -eq 0 ] && [ ${#AGENTS_DIRS[@]} -eq 0 ]; then
    CLAUDE_DESTS=("$HOME/.claude/skills")
    AGENTS_DIRS=("$HOME/.agents")
  fi
fi

# Validate everything before touching anything: a <dir>/skills symlink that
# resolves into this repo would make the per-skill links point back into the
# repo, polluting the working copy. Covers both the running checkout and the
# main checkout (this script may run from a worktree).
for DEST in "${CLAUDE_DESTS[@]+"${CLAUDE_DESTS[@]}"}"; do
  [ -L "$DEST" ] || continue
  resolved="$(readlink -f "$DEST")"
  case "$resolved" in
    "$HERE"|"$HERE"/*|"$MAIN"|"$MAIN"/*)
      echo "error: $DEST is a symlink into this repo ($resolved)." >&2
      echo "Remove it (rm \"$DEST\") and re-run; the script will recreate it as a real dir." >&2
      exit 1
      ;;
  esac
done

HOOK_NAME="link-agent-skills.sh"
HOOK_SRC="$HERE/scripts/hooks/$HOOK_NAME"
if [ "$INSTALL_HOOK" -eq 1 ]; then
  command -v jq >/dev/null || { echo "error: --hook needs jq" >&2; exit 1; }
  [ -f "$HOOK_SRC" ] || { echo "error: $HOOK_SRC not found" >&2; exit 1; }
  for DEST in "${CLAUDE_DESTS[@]+"${CLAUDE_DESTS[@]}"}"; do
    settings="$(dirname "$DEST")/settings.json"
    # Same shape the update below relies on, so it cannot fail halfway.
    if [ -e "$settings" ] && ! jq -e 'type == "object"
        and (.hooks | . == null or type == "object")
        and (.hooks.SessionStart | . == null or type == "array")' \
        "$settings" >/dev/null 2>&1; then
      echo "error: $settings is empty, not valid JSON, or not an object whose" \
        "hooks.SessionStart is an array; fix it before using --hook" >&2
      exit 1
    fi
  done
  if [ ${#CLAUDE_DESTS[@]} -eq 0 ]; then
    echo "warning: --hook given but no .claude* dir is targeted; no hook installed." >&2
  fi
fi

# --- .agents* dirs: point <dir>/skills at the repo's skills/ tree ----------
if [ ${#AGENTS_DIRS[@]} -gt 0 ]; then
for dir in "${AGENTS_DIRS[@]}"; do
  link="$dir/skills"
  if [ -L "$link" ]; then
    resolved="$(readlink -f "$link")"
    if [ "$resolved" = "$MAIN/skills" ]; then
      echo "ok $link -> $MAIN/skills"
    elif [ "$resolved" = "$MAIN" ]; then
      echo "warning: $link points at the repo root, not $MAIN/skills." >&2
      echo "  fix with: rm \"$link\" && re-run this script" >&2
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
# deprecated/ is retired, so it is skipped. in-progress/ and misc/ are linked.
# -L follows symlinked folders, so a skills folder symlinked into skills/ is linked too.
srcs=()
while IFS= read -r -d '' skill_md; do
  srcs+=("$(dirname "$skill_md")")
done < <(find -L "$HERE/skills" -name SKILL.md -not -path '*/node_modules/*' -not -path '*/deprecated/*' -print0)
if [ ${#srcs[@]} -eq 0 ]; then
  echo "error: no SKILL.md found under $HERE/skills" >&2
  exit 1
fi

if [ ${#CLAUDE_DESTS[@]} -gt 0 ]; then
  for DEST in "${CLAUDE_DESTS[@]}"; do
    mkdir -p "$DEST"

    for src in "${srcs[@]}"; do
      name="$(basename "$src")"
      target="$DEST/$name"

      if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "warning: $target exists and is not a symlink; leaving it." >&2
        continue
      fi

      ln -sfn "$src" "$target"
      echo "linked $name -> $src ($DEST)"
    done
  done
fi

# --- --hook: install the SessionStart hook into each .claude* dir ----------
if [ "$INSTALL_HOOK" -eq 1 ] && [ ${#CLAUDE_DESTS[@]} -gt 0 ]; then
  for DEST in "${CLAUDE_DESTS[@]}"; do
    dir="$(dirname "$DEST")"
    hook="$dir/hooks/$HOOK_NAME"
    settings="$dir/settings.json"

    if [ -f "$hook" ] && cmp -s "$HOOK_SRC" "$hook"; then
      echo "ok $hook"
    else
      [ -e "$hook" ] && verb="replaced differing" || verb="installed"
      mkdir -p "$dir/hooks"
      cp "$HOOK_SRC" "$hook"
      chmod 755 "$hook"
      echo "$verb $hook"
    fi

    # Spell the command with a literal $HOME when the dir is $HOME/<name>
    # (even through a symlinked $HOME or config dir), like a hand-written
    # settings.json would.
    name="$(basename "$dir")"
    if [ "$(cd "$HOME/$name" 2>/dev/null && pwd -P)" = "$(cd "$dir" && pwd -P)" ]; then
      cmd="\"\$HOME/$name/hooks/$HOOK_NAME\""
    else
      cmd="$(printf '%q' "$hook")"
    fi

    [ -e "$settings" ] || echo '{}' > "$settings"
    # Any existing entry that runs this hook counts, however it is spelled.
    if jq -e --arg tail "/hooks/$HOOK_NAME" \
        'any(.hooks.SessionStart[]?.hooks[]?;
             (.command // "") | endswith($tail) or endswith($tail + "\""))' \
        "$settings" >/dev/null; then
      echo "ok SessionStart hook in $settings"
    else
      updated="$(jq --arg cmd "$cmd" \
        '.hooks.SessionStart += [{hooks: [{type: "command", command: $cmd}]}]' \
        "$settings")"
      # Write in place so a symlinked settings.json stays a symlink.
      printf '%s\n' "$updated" > "$settings"
      echo "added SessionStart hook to $settings"
    fi
  done
fi
