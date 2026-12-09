#!/bin/bash
# Removes what install.sh set up. Safe to run again. Remove the extension
# itself from chrome://extensions.

set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OMARCHY_CONFIG=$HOME/.config/omarchy

rm -f -- \
  "$OMARCHY_CONFIG/themed/newtab.css.tpl" \
  "$OMARCHY_CONFIG/hooks/theme-set.d/50-omarchy-newtab" \
  "$HOME/.local/state/omarchy/current/theme/newtab.css" \
  "$ROOT/extension/theme.css"

echo "Removed the omarchy-newtab template, hook and theme.css."
echo "New tabs now use the fallback palette. To remove the extension, open chrome://extensions."
