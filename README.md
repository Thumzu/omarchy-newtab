# omarchy-newtab

[![Tests](https://github.com/Thumzu/omarchy-newtab/actions/workflows/test.yml/badge.svg)](https://github.com/Thumzu/omarchy-newtab/actions/workflows/test.yml)

A minimal new tab page for Chrome that follows your live [Omarchy](https://omarchy.org) theme.

It shows a large clock and the date, nothing else. There's no search box: the address bar has focus on a new tab, so you can type straight away. Its colors come from the active Omarchy palette and change every time you switch themes. The font follows `omarchy font set`. The extension requests no permissions and makes no network requests.

| Themed | Before theme sync (fallback) |
| --- | --- |
| ![New tab with a theme](docs/newtab-themed.png) | ![New tab with the fallback palette](docs/newtab-fallback.png) |

**Status:** in development (v1: Chrome, loaded unpacked).

## Install

Requires Omarchy and Chrome (or another Chromium browser).

```sh
git clone https://github.com/Thumzu/omarchy-newtab.git
cd omarchy-newtab
./install.sh
```

`install.sh` puts a palette template in `~/.config/omarchy/themed/` and a hook in `~/.config/omarchy/hooks/theme-set.d/`. It then re-applies the current theme once (your terminals and bar briefly retint) so the extension gets its colors straight away.

Then load the extension:

1. Open `chrome://extensions`.
2. Turn on **Developer mode** (top right).
3. Click **Load unpacked** and choose the `extension/` folder of this checkout.
4. Open a new tab. If Chrome asks whether to keep the changed new tab page, choose **Keep it**.

## How it works

On every theme switch, Omarchy renders `newtab.css.tpl` with the new palette. The theme-set hook then copies the result into `extension/theme.css`, which the page loads before its first paint. New tabs use the new theme; tabs that are already open change after a reload.

## Moving the checkout

The hook knows where `extension/` is. If you move or rename the checkout, theme switches keep working but the page stops updating. Run `./install.sh` again from the new location, then remove the old entry from `chrome://extensions` and load `extension/` from the new location.

## Uninstall

```sh
./uninstall.sh
```

This removes the template, the hook and `extension/theme.css`, and leaves the rest of your Omarchy config alone. Then remove the extension from `chrome://extensions`.

## Known limitations

- **"Failed to load resource: theme.css" on `chrome://extensions`.** You get this if the extension is loaded before `install.sh` has run, or after `uninstall.sh`. The page uses its dark fallback colors in the meantime. Running `./install.sh` fixes it; then click **Clear all** on the extension's errors page.
- **Font changes need a Chrome restart.** Chrome reads the system font list only when it starts, so after `omarchy font set`, quit Chrome completely (`pkill chrome`) and reopen it.

## Development

```sh
npm install
npx playwright install chromium
npm test            # shell tests + browser tests
npm run test:shell  # hook and template tests only
npm run test:browser
```

The browser tests use Playwright's own Chromium, because branded Chrome 137 and later can't load extensions from the command line. They also regenerate the screenshots in `docs/`.

## License

MIT
