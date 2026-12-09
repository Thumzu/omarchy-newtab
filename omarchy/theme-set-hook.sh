#!/bin/bash
# omarchy-newtab theme-set hook: copies the rendered newtab.css into the
# extension folder as theme.css, so the next new tab uses the new theme.
# Installed by install.sh, which replaces the DEFAULT_EXTENSION_DIR line with
# this checkout's extension/ path.
# $1 holds the theme name (unused).
#
# It never fails a theme switch: when it can't deliver, it exits 0 and leaves
# the previous theme.css in place. It never creates the extension folder.

set -u

SOURCE=${NEWTAB_THEME_SOURCE:-$HOME/.local/state/omarchy/current/theme/newtab.css}
DEFAULT_EXTENSION_DIR=@EXTENSION_DIR@
EXTENSION_DIR=${NEWTAB_EXTENSION_DIR:-$DEFAULT_EXTENSION_DIR}

[[ -f $SOURCE ]] || exit 0
[[ -d $EXTENSION_DIR && -f $EXTENSION_DIR/manifest.json ]] || exit 0

# Write to a temporary file in the same folder, then rename it over theme.css.
# The rename is atomic, so a tab opening meanwhile sees the old file or the new
# one, never a partial one.
tmp=$(mktemp "$EXTENSION_DIR/.theme.css.XXXXXX" 2>/dev/null) || exit 0
trap 'rm -f "$tmp"' EXIT

cp -- "$SOURCE" "$tmp" && chmod 644 "$tmp" && mv -f -- "$tmp" "$EXTENSION_DIR/theme.css"
exit 0
