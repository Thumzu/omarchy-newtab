#!/bin/bash
# Sets up omarchy-newtab theme sync for the current user. Safe to run again,
# for example after moving this checkout.

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
EXTENSION_DIR=$ROOT/extension
OMARCHY_CONFIG=$HOME/.config/omarchy
HOOK_NAME=50-omarchy-newtab

if ! command -v omarchy-hook-install >/dev/null || [[ ! -d $OMARCHY_CONFIG ]]; then
  echo "omarchy-newtab requires Omarchy (https://omarchy.org). Nothing was changed." >&2
  exit 1
fi

# 1. The palette template, rendered by Omarchy on every theme switch.
mkdir -p "$OMARCHY_CONFIG/themed"
cp -- "$ROOT/omarchy/newtab.css.tpl" "$OMARCHY_CONFIG/themed/newtab.css.tpl"
echo "Installed template: $OMARCHY_CONFIG/themed/newtab.css.tpl"

# 2. The hook, with this checkout's extension path written in. A fixed name
#    means a second run replaces it instead of adding another.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
while IFS= read -r line; do
  if [[ $line == "DEFAULT_EXTENSION_DIR=@EXTENSION_DIR@" ]]; then
    printf 'DEFAULT_EXTENSION_DIR=%q\n' "$EXTENSION_DIR"
  else
    printf '%s\n' "$line"
  fi
done <"$ROOT/omarchy/theme-set-hook.sh" >"$tmp/$HOOK_NAME"
omarchy-hook-install theme-set "$tmp/$HOOK_NAME"

# 3. Render the template and deliver theme.css now, without a theme switch.
echo
echo "Re-applying the current theme so the new tab gets its colors."
echo "Your terminals and bar will briefly retint."
omarchy-theme-refresh >/dev/null

if [[ ! -f $EXTENSION_DIR/theme.css ]]; then
  echo "Warning: extension/theme.css was not delivered. Check the hook in" >&2
  echo "$OMARCHY_CONFIG/hooks/theme-set.d/$HOOK_NAME" >&2
fi

cat <<MSG

Done. Now load the extension in Chrome:
  1. Open chrome://extensions
  2. Turn on "Developer mode" (top right)
  3. Click "Load unpacked" and choose:
     $EXTENSION_DIR
  4. Open a new tab. If Chrome asks whether to keep the changed new tab page, choose "Keep it".
MSG
