#!/usr/bin/env bash
# Usage: new_project.sh <path> [name]
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${1:?usage: new_project.sh <path> [name]}"
NAME="${2:-$(basename "$DEST")}"
NAME="$(printf '%s' "$NAME" | tr '[:upper:] ' '[:lower:]-')"
MODULE="${NAME//-/_}"

if [[ ! "$NAME" =~ ^[a-z][a-z0-9_-]*$ ]]; then
  printf 'bad name %q: use letters, digits, "-" or "_", starting with a letter\n' "$NAME" >&2
  exit 2
fi
for tool in uv git perl; do
  command -v "$tool" >/dev/null || { printf 'need %s on PATH\n' "$tool" >&2; exit 2; }
done
if ! uv run -q --no-project python -c \
  'import sys, keyword; n = sys.argv[1]; sys.exit(n in sys.stdlib_module_names or keyword.iskeyword(n))' "$MODULE"; then
  printf 'name %s clashes with a Python built-in module or keyword; pick another\n' "$MODULE" >&2
  exit 2
fi
if [[ -e "$DEST" && -n "$(ls -A "$DEST" 2>/dev/null)" ]]; then
  printf '%s exists and is not empty\n' "$DEST" >&2
  exit 2
fi

CREATED_DIR=0
[[ -e "$DEST" ]] || CREATED_DIR=1
DONE=0
cleanup() {
  [[ "$DONE" == 1 ]] && return
  if [[ "$CREATED_DIR" == 1 ]]; then
    rm -rf "$DEST"
  else
    find "$DEST" -mindepth 1 -delete
  fi
  printf 'failed; %s is back to how it was. Fix the error above and run again.\n' "$DEST" >&2
}
mkdir -p "$DEST"
DEST="$(cd "$DEST" && pwd)"
trap cleanup EXIT

cp -R "$HERE/template/." "$DEST/"
cd "$DEST"
mv "src/@@module@@" "src/$MODULE"
grep -rl '@@' . | while IFS= read -r f; do
  NAME="$NAME" MODULE="$MODULE" perl -pi -e 's/\@\@name\@\@/$ENV{NAME}/g; s/\@\@module\@\@/$ENV{MODULE}/g' "$f"
done

git init -q -b main
uv sync -q
uv run pre-commit install || printf 'warning: git hook not installed; CI still runs the checks\n' >&2
git add -A
uv run pre-commit run --all-files
git add -A
DONE=1
if git -c core.hooksPath=/dev/null commit -q -m "Start $NAME"; then
  printf 'created %s, all checks green, first commit made\n' "$DEST"
else
  printf 'created %s, all checks green; first commit failed, see the git error above\n' "$DEST"
fi
