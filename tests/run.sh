#!/usr/bin/env bash
# Usage: tests/run.sh   (needs uv, git, perl; downloads dev tools on first run)
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILED=0

ok() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; FAILED=1; }
check() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else fail "$1"; fi; }

export UV_CACHE_DIR="${UV_CACHE_DIR:-$HOME/.cache/uv}"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
export HOME="$TMP/home"
mkdir -p "$HOME/.claude" "$HOME/.agents/skills/lesson"
printf '# my own rules\nkeep me\n' >"$HOME/.claude/CLAUDE.md"
cp "$HOME/.claude/CLAUDE.md" "$TMP/claude.orig"

"$ROOT/install.sh" >/dev/null
"$ROOT/install.sh" >/dev/null
check "install twice leaves one block" '[ "$(grep -c "bstack:begin" "$HOME/.claude/CLAUDE.md")" = 1 ]'
check "own rules kept" 'grep -q "keep me" "$HOME/.claude/CLAUDE.md"'
check "codex rules written" 'grep -q "smallest change" "$HOME/.codex/AGENTS.md"'
check "claude skill linked" '[ "$(readlink "$HOME/.claude/skills/review")" = "$ROOT/skills/review" ]'
check "codex skill linked" '[ -L "$HOME/.agents/skills/new-project" ]'
check "antigravity rules written" 'grep -q "smallest change" "$HOME/.gemini/AGENTS.md"'
check "antigravity skill linked" '[ -L "$HOME/.gemini/config/skills/lesson" ]'
check "foreign skill folder untouched" '[ -d "$HOME/.agents/skills/lesson" ] && [ ! -L "$HOME/.agents/skills/lesson" ]'

"$ROOT/install.sh" --remove >/dev/null
check "remove restores own rules exactly" 'cmp -s "$HOME/.claude/CLAUDE.md" "$TMP/claude.orig"'
check "remove deletes empty codex file" '[ ! -e "$HOME/.codex/AGENTS.md" ]'
check "remove deletes links" '[ ! -e "$HOME/.claude/skills/review" ]'

check "unknown argument refused" '! "$ROOT/install.sh" --uninstall && [ ! -e "$HOME/.codex/AGENTS.md" ]'

mkdir -p "$TMP/other/review"
ln -s "$TMP/other/review" "$HOME/.claude/skills/review"
ln -s "$ROOT/skills/renamed-old" "$HOME/.claude/skills/renamed-old"
"$ROOT/install.sh" >/dev/null
check "foreign skill link untouched" '[ "$(readlink "$HOME/.claude/skills/review")" = "$TMP/other/review" ]'
check "stale own link removed" '[ ! -L "$HOME/.claude/skills/renamed-old" ]'
"$ROOT/install.sh" --remove >/dev/null
check "remove keeps foreign link" '[ "$(readlink "$HOME/.claude/skills/review")" = "$TMP/other/review" ]'

printf 'mine\n<!-- bstack:begin -->\nold rules\nadded later by user\n' >"$HOME/.codex/AGENTS.md"
cp "$HOME/.codex/AGENTS.md" "$TMP/broken.orig"
check "broken block refused" '! "$ROOT/install.sh"'
check "broken block file untouched" 'cmp -s "$HOME/.codex/AGENTS.md" "$TMP/broken.orig"'

NEW="$ROOT/skills/new-project/new_project.sh"
P="$TMP/My Bot"
check "new project created with green checks" '"$NEW" "$P"'
check "name normalised" 'grep -q "^name = \"my-bot\"" "$P/pyproject.toml" && [ -d "$P/src/my_bot" ]'
check "no placeholders left" '! grep -rq "@@" "$P" --exclude-dir=.venv --exclude-dir=.git'
check "first commit made" 'git -C "$P" log --oneline | grep -q "Start my-bot"'
check "non-empty folder refused" '! "$NEW" "$P"'
check "stdlib name refused" '! "$NEW" "$TMP/calendar" && [ ! -e "$TMP/calendar" ]'
mkdir -p "$TMP/empty-dir"
check "failed run leaves empty folder empty" '! (PATH="$TMP/fakebin:$PATH" && mkdir -p "$TMP/fakebin" && printf "#!/bin/sh\nexit 1\n" >"$TMP/fakebin/git" && chmod +x "$TMP/fakebin/git" && "$NEW" "$TMP/empty-dir" x-proj) && [ -z "$(ls -A "$TMP/empty-dir")" ]'

(cd "$P" && printf 'def half(x):\n    return x / 2\n' >src/my_bot/calc.py)
check "pyright strict rejects untyped code" '! (cd "$P" && uv run pre-commit run --all-files)'
(cd "$P" && printf 'def half(x: float) -> float:\n    return x / 2\n' >src/my_bot/calc.py \
  && printf 'from my_bot.calc import half\n\n\ndef test_half() -> None:\n    assert half(4) == 3\n' >tests/test_calc.py)
check "failing test blocks" '! (cd "$P" && uv run pre-commit run --all-files)'
(cd "$P" && perl -pi -e 's/== 3/== 2/' tests/test_calc.py)
check "fixed code passes" '(cd "$P" && uv run pre-commit run --all-files)'

[ "$FAILED" = 0 ] && printf 'all passed\n' || { printf 'some failed\n'; exit 1; }
