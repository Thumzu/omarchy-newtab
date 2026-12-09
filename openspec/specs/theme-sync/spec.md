# theme-sync Specification

## Purpose

Keeps the new tab page's colors in step with the active Omarchy theme: how the palette reaches the extension, when it updates, and what happens when no theme is available.

## Requirements

### Requirement: Colors come from the active Omarchy palette
The page's colors SHALL come from the active Omarchy theme's palette. The extension SHALL NOT hardcode any theme's colors other than its fallback palette.

#### Scenario: Page matches the active theme
- **WHEN** an Omarchy theme is active and a new tab opens
- **THEN** the page's background is the theme's `background` color, its main text is the theme's `foreground` color, and its accents use the theme's `accent` color

#### Scenario: Light themes
- **WHEN** the active theme's mode is light
- **THEN** the page uses that theme's colors and tells the browser it is a light page, so browser-drawn parts such as scrollbars are light too

### Requirement: Updates on theme switch
After the user switches Omarchy theme, every new tab opened once the switch has finished SHALL use the new theme's colors, without reloading or reinstalling the extension.

#### Scenario: New tab after a switch
- **WHEN** the user switches to another Omarchy theme and then opens a new tab
- **THEN** the new tab uses the new theme's colors

#### Scenario: Repeated switches
- **WHEN** the user switches theme several times in a row
- **THEN** a new tab opened after the last switch has finished uses the last theme's colors

#### Scenario: Tabs already open
- **WHEN** new tabs are already open during a theme switch
- **THEN** they keep their colors until they are reloaded, and show the new theme after reloading

### Requirement: Fallback colors without a theme
When no theme stylesheet has been delivered to the extension, the page SHALL use a built-in dark fallback palette that is readable and never white.

#### Scenario: Extension loaded before any theme sync
- **WHEN** the extension is loaded and no theme stylesheet has been delivered yet
- **THEN** the page renders with the fallback palette, the time and date are readable, and the background is not white

### Requirement: Theme sync never breaks a theme switch
The part that delivers the theme to the extension SHALL NOT make an Omarchy theme switch fail or stall. If delivery is impossible, the extension SHALL keep its last delivered colors.

#### Scenario: Rendered stylesheet missing
- **WHEN** a theme switch finishes but the theme's rendered page stylesheet does not exist
- **THEN** the theme switch still succeeds, and the extension keeps its previous colors

#### Scenario: Extension folder missing
- **WHEN** a theme switch finishes but the extension's folder has been moved or deleted
- **THEN** the theme switch still succeeds and no files are created in its place

#### Scenario: No partially written stylesheet
- **WHEN** a new tab opens while a theme is being delivered
- **THEN** the page uses either the complete previous colors or the complete new colors, never a mix or an empty stylesheet

### Requirement: Install and uninstall
The project SHALL provide one command that sets up theme sync for the current user and applies the current theme immediately, and one command that removes everything it set up. Both SHALL be safe to run more than once.

#### Scenario: Install applies the current theme
- **WHEN** the user runs the install command on Omarchy
- **THEN** the palette template and the theme-set hook are in place, and the extension already has the current theme's colors without a theme switch

#### Scenario: Install twice
- **WHEN** the user runs the install command a second time
- **THEN** it succeeds and leaves one template and one hook, not duplicates

#### Scenario: Install outside Omarchy
- **WHEN** the user runs the install command on a system without Omarchy
- **THEN** it stops with a message saying Omarchy is required and changes nothing

#### Scenario: Uninstall
- **WHEN** the user runs the uninstall command
- **THEN** the template and the hook are removed, other Omarchy configuration is untouched, and the page falls back to the fallback palette
