# Design

## Context

See proposal.md for motivation and specs/ for the required behavior. Facts about Omarchy 4.6 that shape the approach:

- **Browser theming today.** Omarchy gives Chromium-based browsers one color, through the `BrowserThemeColor` policy. Firefox and Zen get no theming.
- **The palette.** The full palette is in `~/.local/state/omarchy/current/theme/colors.toml`. An extension cannot read files on disk.
- **Templates.** On every theme switch, `omarchy-theme-set-templates` renders each `~/.config/omarchy/themed/*.tpl` into the theme's state folder, with the `.tpl` suffix dropped. User templates take precedence over built-in ones. Templates support:
  - `{{ key }}`, `{{ key_strip }}` (no `#`) and `{{ key_rgb }}` (`r,g,b`)
  - `{{ mix a b N% }}`, a blend of two palette colors
  - `{{ mode }}` (`dark` or `light`)
- **Order of a theme switch.** `omarchy-theme-set` renders the templates, moves the new theme into `current/theme`, runs the retints, and runs `omarchy-hook theme-set <theme-name>` last. So when a theme-set hook runs, the rendered file is already in place.
- **Hook failures.** `omarchy-hook` runs each hook with `bash` and reports a failing hook without failing the theme switch.
- **Ready-made commands.** `omarchy hook install <type> <file>` installs a hook. `omarchy-theme-refresh` re-applies the current theme, which re-renders templates and runs hooks.
- **Fonts.** The fontconfig alias `monospace` follows `omarchy font set`. It currently resolves to JetBrainsMono Nerd Font. Omarchy's own CSS templates use `font-family: monospace, monospace`.

## Goals / Non-Goals

**Goals:**
- No runtime code beyond a small clock script: colors arrive as a plain stylesheet.
- Follow Omarchy's existing conventions (themed templates, `omarchy hook install`) so the project could later be merged into Omarchy.
- Keep the extension free of Chrome-only APIs so a later Firefox change only adds manifest keys and a delivery path.
- Every behavior in the specs is covered by an automated test or an explicit manual check.

**Non-Goals:**
- Packed or store-distributed builds. Delivery relies on an unpacked folder.
- Live recoloring of tabs that are already open.
- Configuration options. v1 has nothing to configure.
- Running Omarchy's renderer in CI.

## Decisions

### 1. Repository layout

```
extension/            the folder loaded unpacked in the browser
  manifest.json       MV3, chrome_url_overrides.newtab, no permissions
  newtab.html
  base.css            layout + fallback palette (CSS custom properties)
  newtab.js           clock and date only
  theme.css           delivered by the hook; git-ignored, may be absent
omarchy/
  newtab.css.tpl      palette template, installed into ~/.config/omarchy/themed/
  theme-set-hook.sh   hook source; install writes the extension path into it
install.sh / uninstall.sh
tests/                hook + template shell tests, Playwright page test
.github/workflows/test.yml
```

### 2. Colors arrive as CSS custom properties loaded in `<head>`

`newtab.html` links `base.css` and then `theme.css` in `<head>`. Stylesheets linked in `<head>` block the first paint, so the first frame is already themed. No script is involved, which meets "colors without scripts".

`base.css` defines every `--nt-*` variable with fallback values. The fallback is a neutral dark palette, never white. `theme.css` redefines the same variables.

The template maps palette keys to a small set of variables:
- `--nt-bg`: `{{ background }}`
- `--nt-fg`: `{{ foreground }}`
- `--nt-muted`: `{{ muted }}`
- `--nt-accent`: `{{ accent }}`

It also sets `color-scheme: {{ mode }}` on `:root`, so browser-drawn parts such as scrollbars match light themes.

Only these keys are used, because every Omarchy theme's `colors.toml` defines them. Keeping to so few means `theme.css` stays a few lines long and the page can't break when a theme leaves out an optional key.

Alternatives considered:
- **Inject colors with JavaScript at load time.** Rejected: the page would draw before the script runs, which causes the flash the spec forbids.
- **Inline the palette into `newtab.html`.** Rejected: the hook would have to rewrite HTML instead of copying one file.

### 3. The hook copies the stylesheet, with a temporary file and a rename

`theme-set-hook.sh` copies `~/.local/state/omarchy/current/theme/newtab.css` to `<extension>/theme.css`.

- **No half-written file.** It writes to a temporary file in the same folder and renames it over `theme.css`. The rename is instant, so a tab opening during the copy sees either the old file or the new one, never a partial one.
- **Exits quietly when it can't deliver.** This covers a missing source file and a missing extension folder. It never creates the extension folder, which meets "never breaks a theme switch".
- **Copies rather than symlinks.** Chrome is expected to refuse files whose real location is outside the extension folder, and a copy also behaves the same in the later Firefox port. That refusal is unverified; copying sidesteps the question.

At install time, the extension path is written into the hook as an absolute path. That way the hook needs no config file, and `omarchy hook install` can install it as-is.

Paths can be overridden with environment variables (`NEWTAB_THEME_SOURCE`, `NEWTAB_EXTENSION_DIR`) so tests can run the hook against temporary folders. Omarchy's own scripts use the same pattern, for example `OMARCHY_BROWSER_POLICY_DIRS`.

Alternative considered: **a background watcher process** (inotify) instead of a hook. Rejected: it adds a process that must keep running, where the hook runs exactly when the theme changes.

### 4. Install and uninstall scripts

`install.sh`:
1. Checks for Omarchy: `omarchy-hook-install` on `PATH` and `~/.config/omarchy` present. If either is missing, it stops before changing anything.
2. Copies the template into `~/.config/omarchy/themed/`.
3. Generates the hook with this checkout's absolute `extension/` path.
4. Installs the hook with `omarchy hook install theme-set` under the fixed name `50-omarchy-newtab`, so a second run replaces it instead of adding another.
5. Runs `omarchy-theme-refresh`, so the template renders and the hook delivers `theme.css` straight away.
6. Prints how to load `extension/` unpacked in Chrome.

`uninstall.sh` removes the template, the hook and `extension/theme.css`. Without `theme.css`, the page falls back to the fallback palette.

### 5. Clock script

`newtab.js` formats the time with `Intl.DateTimeFormat` (hours and minutes) and the date with weekday, day and month, both using the browser's locale.

It schedules each update with `setTimeout` for the start of the next minute, not a fixed interval. That keeps the display within one second of the real minute change and also covers the date changing at midnight.

It uses no `chrome.*` or `browser.*` APIs.

### 6. Tests

- **`tests/hook.test.sh`** (plain bash, no framework). Runs the hook against temporary folders and checks four cases:
  - it delivers the stylesheet
  - it overwrites the previous one
  - it exits successfully with no change when the source is missing
  - it exits successfully without creating anything when the extension folder is missing
- **`tests/template.test.sh`**. Renders `newtab.css.tpl` with a small `sed` stand-in for Omarchy's renderer, using a fixture `colors.toml`. It checks that no `{{` is left and that every `--nt-*` variable is defined. This catches a typo in a key name without needing Omarchy in CI.
- **`tests/newtab.spec.ts`** (Playwright, using its bundled Chromium). It loads `extension/` with a fixture `theme.css` and opens the new tab, then checks:
  - the computed background equals the fixture's `--nt-bg`
  - the time and date are shown
  - no element is focusable
  - no network request leaves the extension
  - with `theme.css` removed, the fallback palette is used and is not white

  It also saves screenshots for the README.
- **Manual checks** for what can't be automated reliably:
  - no white flash on a real switch
  - address bar focus in branded Chrome
  - the font following `omarchy font set`
- **CI.** GitHub Actions runs all three automated tests on every push.

**Playwright uses its own Chromium, not Chrome.** Branded Google Chrome 137 and later no longer accept `--load-extension`. Playwright's bundled Chromium still does, and the page code is the same in both.

## Risks / Trade-offs

- **Chrome may draw a frame before the extension page loads.** It isn't certain this frame matches the theme. → The page itself meets the spec. Check by eye after install. If Chrome's own frame flashes, note it as a browser limitation in the README; v1 doesn't fight it.
- **A missing `theme.css` (before install, or after uninstall) logs a "failed to load resource" error** on the extension's errors page. → Fallback colors still apply. The install script delivers `theme.css` before the user loads the extension. Documented in the README.
- **Moving the checkout breaks the hook's baked-in path.** → The hook exits quietly, so theme switches keep working. Re-running `install.sh` from the new location fixes it. Documented.
- **`omarchy-theme-refresh` during install visibly re-applies the theme** (terminals and the bar retint). → This happens once and only at install. The install script says so before running it.
- **Copying is untested in packed builds.** → Packed builds are a non-goal. The later native messaging change replaces copying for packed and Firefox builds.
- **The template keys depend on Omarchy's palette format.** → Only keys every theme defines are used, and the template test fails if a key name is misspelled.

## Migration Plan

This is the first version, so there is nothing to migrate. To roll back, run `uninstall.sh` and remove the extension from `chrome://extensions`.
