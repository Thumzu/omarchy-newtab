#!/bin/bash
# Renders omarchy/newtab.css.tpl with a sed stand-in for Omarchy's renderer
# (omarchy-theme-set-templates), so a misspelled key fails CI without Omarchy.
# Usage: tests/template.test.sh [template]

set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TEMPLATE=${1:-$ROOT/omarchy/newtab.css.tpl}
FIXTURES=$ROOT/tests/fixtures
VARIABLES=(--nt-bg --nt-fg --nt-muted --nt-accent)
failures=0

fail() {
  echo "FAIL: $*"
  failures=$((failures + 1))
}

# Turn each `key = "value"` line into a sed substitution for `{{ key }}`.
render() {
  local colors=$1 script
  script=$(sed -nE 's/^([a-z_]+)[[:space:]]*=[[:space:]]*"([^"]*)".*/s|\\{\\{ \1 \\}\\}|\2|g/p' "$colors")
  sed -E "$script" "$TEMPLATE"
}

for colors in "$FIXTURES"/colors-*.toml; do
  name=$(basename "$colors")
  out=$(render "$colors")

  if grep -q '{{' <<<"$out"; then
    fail "$name: unrendered placeholders: $(grep -o '{{[^}]*}}' <<<"$out" | tr '\n' ' ')"
  fi

  for var in "${VARIABLES[@]}"; do
    grep -qE "^[[:space:]]*$var:[[:space:]]*#[0-9a-fA-F]{6};" <<<"$out" || fail "$name: $var is not set to a color"
  done

  mode=$(sed -nE 's/^mode[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/p' "$colors")
  grep -q "color-scheme: $mode;" <<<"$out" || fail "$name: color-scheme is not $mode"
done

if (( failures )); then
  echo "template test: $failures failure(s)"
  exit 1
fi
echo "template test: ok"
