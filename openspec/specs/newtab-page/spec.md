# newtab-page Specification

## Purpose

Defines the replacement new tab page: what it shows, what it deliberately leaves out, and how it behaves from the moment a new tab opens.

## Requirements

### Requirement: Replaces the browser's new tab page
When the extension is installed, opening a new tab SHALL show the extension's page in place of the browser's default new tab page.

#### Scenario: New tab opens the extension page
- **WHEN** the extension is installed and enabled and the user opens a new tab
- **THEN** the tab shows the extension's page, not the browser's default new tab page

#### Scenario: Tab title
- **WHEN** the extension's new tab page is open
- **THEN** the tab's title is "New Tab"

### Requirement: Shows the current time
The page SHALL show the current time in hours and minutes as its largest element, formatted for the browser's locale, and SHALL keep it current while the tab stays open.

#### Scenario: Time on open
- **WHEN** a new tab opens
- **THEN** the page shows the current hours and minutes in the browser locale's format

#### Scenario: Time stays current
- **WHEN** the tab stays open as the minute changes
- **THEN** the shown time changes to the new minute within one second

### Requirement: Shows the current date
The page SHALL show the current date, including the weekday, day and month, below the time, and SHALL keep it current if the day changes while the tab is open.

#### Scenario: Date on open
- **WHEN** a new tab opens
- **THEN** the page shows today's weekday, day and month in the browser locale's format

#### Scenario: Date changes at midnight
- **WHEN** the tab stays open past midnight
- **THEN** the shown date changes to the new day

### Requirement: Minimal content
The page SHALL contain only the time and the date. It SHALL NOT show a search box, shortcut tiles, a logo, news, or any other content.

#### Scenario: Nothing beyond time and date
- **WHEN** a new tab opens
- **THEN** the only visible content is the time and the date

### Requirement: Address bar keeps focus
The page SHALL NOT take keyboard focus, so the browser's address bar keeps focus and the user can start typing a search or address straight away.

#### Scenario: Typing goes to the address bar
- **WHEN** a new tab opens and the user starts typing
- **THEN** the text goes into the browser's address bar

#### Scenario: Nothing on the page is focusable
- **WHEN** the page has loaded
- **THEN** the page contains no input fields or other focusable elements

### Requirement: No flash of unthemed colors
The page's first rendered frame SHALL already use the theme's colors, or the fallback colors when no theme is available. The page SHALL NOT show a white or otherwise unthemed background before its colors apply, and applying colors SHALL NOT depend on a script running.

#### Scenario: First frame is themed
- **WHEN** a new tab opens
- **THEN** the first frame the page draws uses the theme's background color, with no white frame before it

#### Scenario: Colors without scripts
- **WHEN** the page loads with scripts not yet run or failing
- **THEN** the background and text colors are still the theme's (or the fallback) colors

### Requirement: Uses the system monospace font
The page SHALL draw its text in the system's monospace font, so the font Omarchy sets for the desktop also applies to the page without further configuration. Browsers read the system font list at startup, so a font change shows after the browser restarts.

#### Scenario: Font follows the desktop
- **WHEN** the desktop's monospace font is changed with Omarchy, the browser is restarted, and a new tab is opened
- **THEN** the page's text is drawn in the new monospace font

### Requirement: Requests no permissions
The extension SHALL request no browser permissions and no host permissions, and SHALL make no network requests.

#### Scenario: Installing shows no permission warning
- **WHEN** the user installs the extension
- **THEN** the browser lists no permissions for it

#### Scenario: No network traffic
- **WHEN** a new tab opens
- **THEN** the page loads only files bundled in the extension and makes no network requests
