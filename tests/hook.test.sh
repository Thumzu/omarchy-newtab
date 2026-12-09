#!/bin/bash
# Runs omarchy/theme-set-hook.sh against temporary folders.

set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
HOOK=$ROOT/omarchy/theme-set-hook.sh
failures=0

fail() {
  echo "FAIL [$CASE]: $*"
  failures=$((failures + 1))
}

setup() {
  CASE=$1
  WORK=$(mktemp -d)
  EXT=$WORK/extension
  SRC=$WORK/newtab.css
  mkdir -p "$EXT"
  echo '{}' >"$EXT/manifest.json"
}

run_hook() {
  NEWTAB_THEME_SOURCE=$SRC NEWTAB_EXTENSION_DIR=$EXT bash "$HOOK" test-theme
  status=$?
  (( status == 0 )) || fail "hook exited $status"
}

no_temp_files() {
  local leftovers
  leftovers=$(find "$WORK" -name '.theme.css.*')
  [[ -z $leftovers ]] || fail "temporary files left behind: $leftovers"
}

teardown() {
  rm -rf "$WORK"
}

# 1. Delivers the rendered stylesheet.
setup delivers
echo ':root { --nt-bg: #111111; }' >"$SRC"
run_hook
cmp -s "$SRC" "$EXT/theme.css" || fail "theme.css does not match the source"
no_temp_files
teardown

# 2. Overwrites a previously delivered stylesheet.
setup overwrites
echo ':root { --nt-bg: #111111; }' >"$EXT/theme.css"
echo ':root { --nt-bg: #222222; }' >"$SRC"
run_hook
cmp -s "$SRC" "$EXT/theme.css" || fail "theme.css was not replaced"
no_temp_files
teardown

# 3. Missing source: succeeds and keeps the previous colors.
setup missing-source
echo ':root { --nt-bg: #111111; }' >"$EXT/theme.css"
run_hook
grep -q '#111111' "$EXT/theme.css" || fail "previous theme.css was changed"
no_temp_files
teardown

# 4. Missing extension folder: succeeds and creates nothing.
setup missing-extension
echo ':root { --nt-bg: #111111; }' >"$SRC"
rm -rf "$EXT"
run_hook
[[ ! -e $EXT ]] || fail "extension folder was created"
[[ $(find "$WORK" -mindepth 1 | wc -l) -eq 1 ]] || fail "unexpected files: $(find "$WORK" -mindepth 1)"
no_temp_files
teardown

if (( failures )); then
  echo "hook test: $failures failure(s)"
  exit 1
fi
echo "hook test: ok"
