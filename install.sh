#!/usr/bin/env bash
# Usage: ./install.sh [--remove]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BEGIN="<!-- bstack:begin -->"
END="<!-- bstack:end -->"
RULE_FILES=("$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md" "$HOME/.gemini/AGENTS.md")
SKILL_DIRS=("$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.gemini/config/skills")
MODE="${1:-install}"

case "$MODE" in
  install | --remove) ;;
  *) printf 'usage: install.sh [--remove]\n' >&2; exit 2 ;;
esac
[[ -f "$ROOT/rules.md" ]] || { printf 'missing %s\n' "$ROOT/rules.md" >&2; exit 1; }

for file in "${RULE_FILES[@]}"; do
  [[ "$MODE" == --remove && ! -e "$file" ]] && continue
  tmp="$(mktemp)"
  if [[ -f "$file" ]] && ! awk -v b="$BEGIN" -v e="$END" '
      $0==b {skip=1; next}
      $0==e {skip=0; next}
      skip {next}
      /^[[:space:]]*$/ {blank=blank $0 "\n"; next}
      {printf "%s%s\n", blank, $0; blank=""}
      END {if (skip) exit 3}
    ' "$file" >"$tmp"; then
    rm -f "$tmp"
    printf '%s has "%s" without "%s"; fix it by hand, nothing changed\n' "$file" "$BEGIN" "$END" >&2
    exit 1
  fi
  if [[ "$MODE" == install ]]; then
    {
      if [[ -s "$tmp" ]]; then printf '\n'; fi
      printf '%s\n' "$BEGIN"
      cat "$ROOT/rules.md"
      printf '%s\n' "$END"
    } >>"$tmp"
  fi
  if [[ -s "$tmp" ]]; then
    mkdir -p "$(dirname "$file")"
    cat "$tmp" >"$file"
    [[ "$MODE" == install ]] && printf 'rules -> %s\n' "$file"
  else
    rm -f "$file"
  fi
  rm -f "$tmp"
done

for dir in "${SKILL_DIRS[@]}"; do
  if [[ -d "$dir" ]]; then
    for link in "$dir"/*; do
      if [[ -L "$link" && "$(readlink "$link")" == "$ROOT/skills/"* ]]; then
        rm "$link"
      fi
    done
  fi
  [[ "$MODE" == --remove ]] && continue
  mkdir -p "$dir"
  for skill in "$ROOT"/skills/*/; do
    link="$dir/$(basename "$skill")"
    if [[ -e "$link" || -L "$link" ]]; then
      printf 'skip %s: already exists and is not ours\n' "$link"
      continue
    fi
    ln -s "${skill%/}" "$link"
    printf 'skill -> %s\n' "$link"
  done
done

if [[ "$MODE" == --remove ]]; then printf 'bstack removed\n'; else printf 'bstack installed\n'; fi
