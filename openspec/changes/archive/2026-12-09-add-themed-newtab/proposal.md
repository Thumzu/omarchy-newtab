# Proposal

## Why

Chrome's default new tab page is cluttered: a large Google search box, shortcut tiles and other extras that can't all be switched off. Replacing it with another new tab extension loses the Omarchy theme, because those extensions use their own colors and Omarchy gives the browser only a single color through policy. Omarchy users want a new tab page that is minimal and matches the rest of their desktop, and updates when they switch themes.

## What Changes

- New Manifest V3 browser extension that replaces the new tab page, loaded unpacked in Chrome for v1.
- The page shows only a large clock and the date. It has no search box, because the address bar is focused on a new tab and already searches.
- The page takes its colors from the live Omarchy palette through a user template, `newtab.css.tpl`, that Omarchy renders on every theme switch.
- A `theme-set` hook copies the rendered stylesheet into the extension folder so the next new tab uses the new theme.
- The page uses the Omarchy font through the fontconfig `monospace` alias, so `omarchy font set` changes it without any extra hook.
- The page must not flash white or show unthemed colors before the theme loads.
- An install script puts the template and hook in place.
- Automated tests (a shell test for the hook, a browser test of the page) run in GitHub Actions on every push.

Out of scope for this change: showing the desktop wallpaper, bookmarks or shortcuts, a native messaging host, packed or store-distributed builds, and Firefox/Zen support. These are planned as later changes; v1 avoids decisions that would block them.

## Capabilities

### New Capabilities
- `newtab-page`: what the replacement new tab page shows and how it behaves when it opens (clock, date, minimal layout, focus, no white flash, font).
- `theme-sync`: how the page's colors follow the active Omarchy theme (the palette template, the theme-set hook, installation, and fallback when no theme stylesheet is present).

### Modified Capabilities
None. This is the first change in the project.

## Impact

- New repository contents: the extension (`manifest.json`, new tab HTML/CSS/JS), the `newtab.css.tpl` template, the theme-set hook, an install script, tests, and a GitHub Actions workflow.
- Touches the user's Omarchy config only through the install script: adds `~/.config/omarchy/themed/newtab.css.tpl` and a hook in `~/.config/omarchy/hooks/theme-set.d/`.
- The extension requests no permissions.
- Dev-only dependencies: Node with Playwright and its bundled Chromium, for the browser test. Nothing is added at runtime.
