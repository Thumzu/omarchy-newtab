# Tasks

## 1. Project setup

- [x] 1.1 Create the folders from design.md (`extension/`, `omarchy/`, `tests/`, `.github/workflows/`) and a `.gitignore` that ignores `extension/theme.css`, `node_modules/` and Playwright output; verify `git status` does not list a test `extension/theme.css`
- [x] 1.2 Add `package.json` with Playwright as a dev dependency and `test` scripts for the shell and browser tests; verify `npm install` and `npx playwright install chromium` succeed
- [x] 1.3 Add a README stub (what it is, status: in development) and a license file; verify both exist

## 2. New tab page

- [x] 2.1 Write `extension/manifest.json` (MV3, `chrome_url_overrides.newtab`, no `permissions` or `host_permissions`); verify Chrome's "Load unpacked" accepts it with no errors or warnings
- [x] 2.2 Write `extension/newtab.html` with title "New Tab", `base.css` then `theme.css` linked in `<head>`, a time element and a date element, and no focusable elements; verify a new tab shows the page
- [x] 2.3 Write `extension/base.css`: the `--nt-*` variables with a dark fallback palette, `font-family: monospace, monospace`, and a centered layout with the time as the largest element; verify the page is readable and not white with no `theme.css`
- [x] 2.4 Write `extension/newtab.js`: time and date with `Intl.DateTimeFormat` in the browser locale, rescheduled for the start of each minute, using no `chrome.*` or `browser.*` APIs; verify the time changes within a second of the minute changing
- [x] 2.5 Add a fixture `theme.css` and `tests/newtab.spec.ts` (Playwright, bundled Chromium, extension loaded). Cover the cases below and save screenshots to `docs/`; verify `npm run test:browser` passes:
  - the background equals the fixture's `--nt-bg`
  - the time and date are present
  - the clock advances (with a mocked clock)
  - no focusable elements
  - no requests outside the extension
  - fallback colors without `theme.css`

## 3. Palette template

- [x] 3.1 Write `omarchy/newtab.css.tpl`, mapping `background`, `foreground`, `muted` and `accent` to `--nt-*` variables on `:root`, plus `color-scheme: {{ mode }}`; verify that copying it to `~/.config/omarchy/themed/` and running `omarchy-theme-refresh` produces `~/.local/state/omarchy/current/theme/newtab.css` with real colors
- [x] 3.2 Add a fixture `colors.toml` (one dark and one light) and `tests/template.test.sh`, which renders the template with a `sed` stand-in and fails on any leftover `{{` or a missing `--nt-*` variable; verify it passes, and fails after misspelling a key in a scratch copy

## 4. Theme-set hook

- [x] 4.1 Write `omarchy/theme-set-hook.sh`:
  - copies the rendered `newtab.css` to `<extension>/theme.css` through a temporary file and a rename
  - path overrides `NEWTAB_THEME_SOURCE` and `NEWTAB_EXTENSION_DIR`, and a placeholder for the extension path that the install script fills in
  - exits 0 without changes when the source or the extension folder is missing, and never creates the extension folder

  Verify by running it by hand against temporary folders.
- [x] 4.2 Write `tests/hook.test.sh` (plain bash) with four cases: it delivers, it overwrites, it handles a missing source, and it handles a missing extension folder. Each also checks that no temporary file is left behind. Verify it passes.

## 5. Install and uninstall

- [x] 5.1 Write `install.sh`. Verify it on this machine: the template and `hooks/theme-set.d/50-omarchy-newtab` exist, `extension/theme.css` matches the current theme, and a second run leaves exactly one hook. The script:
  1. stops with a message if Omarchy is missing
  2. copies the template
  3. generates the hook with this checkout's `extension/` path
  4. installs it with `omarchy hook install theme-set` as `50-omarchy-newtab`
  5. warns that the theme will be re-applied, then runs `omarchy-theme-refresh`
  6. prints the Load unpacked steps
- [x] 5.2 Write `uninstall.sh`, which removes the template, the hook and `extension/theme.css` and leaves other Omarchy config alone; verify a run (and a second run) succeeds and a new tab shows the fallback palette
- [x] 5.3 Document install, uninstall, moving the checkout (re-run `install.sh`), and the expected missing-`theme.css` error in the README; verify each documented command runs as written

## 6. Continuous integration

- [x] 6.1 Add `.github/workflows/test.yml`, which on every push and pull request installs dependencies and Playwright Chromium and then runs the hook, template and browser tests; verify the workflow passes on GitHub after the first push
- [x] 6.2 Add the workflow's status badge and the Playwright screenshots to the README; verify the badge shows "passing" on the GitHub page

## 7. End-to-end checks on Omarchy

- [x] 7.1 With the extension loaded in Chrome, switch between at least three themes (including a light one), opening a new tab after each; verify each tab matches the theme and that already-open tabs update only after reloading
- [x] 7.2 Open new tabs repeatedly and watch for a white or unthemed frame; verify there is none from the page itself (record any frame drawn by Chrome itself as a known limitation in the README)
- [x] 7.3 Open a new tab and type at once; verify the text goes into the address bar
- [x] 7.4 Change the font with `omarchy font set` and open a new tab; verify the page uses the new font
- [x] 7.5 Check `chrome://extensions` for the extension; verify it lists no permissions and shows no errors once `theme.css` has been delivered

## Workflow follow-up

- Run `openspec validate add-themed-newtab --strict` before implementing.
- After all tasks are done, archive the change with `/openspec-archive-change` so `openspec/specs/` holds the `newtab-page` and `theme-sync` specs.
