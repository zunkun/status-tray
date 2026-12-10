# Status Tray (ZStatusTray fork)

A GNOME Shell extension that brings back the system tray for applications using StatusNotifierItem (AppIndicator/SNI) protocol.

![Status Tray in action](assets/screenshot-panel.png)   

> [!NOTE]
> <img width="200" height="auto" alt="friendly-manifesto-badge" src="https://github.com/user-attachments/assets/cb91210b-0f66-46fe-93a8-a3a67857593c" /> <br>
> This project voluntarily adheres to The Friendly Manifesto. Read more [here](https://friendlymanifesto.org)

## Features

- **Zero Configuration** - Works out of the box, no external daemon required
- **Automatic Discovery** - Finds and displays all tray icons automatically
- **Native Menus** - Full support for application context menus via DBusMenu
- **Dual Icon Modes** - Choose between symbolic (monochrome) or original (colored) icons
- **Adjustable Size & Spacing** - Set the tray icon size and the gap between icons
- **Configurable Click Action** - Show the menu, or open the app on click or double-click
- **Keyboard Shortcut** - Optionally open and focus the tray menu without a pointer
- **Highly Customizable** - Per-app icon overrides, effects, and ordering
- **Drag & Drop Reordering** - Arrange tray icons in your preferred order
- **Panel Overflow** - Optionally collapse extra icons into a menu, or a strip that slides out in the panel
- **Live Updates** - All changes apply instantly without restart

> [!IMPORTANT]
> **This repository is a personal fork of
> [keithvassallomt/status-tray](https://github.com/keithvassallomt/status-tray).**
> The original Status Tray extension (UUID `status-tray@keithvassallo.com`,
> published on [extensions.gnome.org](https://extensions.gnome.org/extension/9164/status-tray/))
> is the upstream project and all credit for it belongs to its author.
>
> This fork is shipped as **ZStatusTray** (UUID `zstatustray@local`) in the
> [`zstatustray/`](zstatustray/) directory. It has its own UUID and settings
> schema, so it can be installed side by side with upstream without clashing.
> The differences are listed below.

## What this fork changes

The core change is a **side flyout menu for overflow mode**, so opening an
app's menu no longer resizes the overflow popup:

- **Side flyout instead of inline submenu** - Hovering or activating an
  overflow row opens its DBusMenu in a flyout *beside* the row rather than
  expanding it inline underneath, so the overflow menu height stays constant
  no matter how large the app menu is.
- **Smart placement** - The flyout opens on the right of the row and flips to
  the left when there is not enough room; its height is clamped to the screen,
  so long menus scroll instead of running off-screen.
- **Hover with a grace period** - Moving the pointer from the row into the
  flyout keeps it open; it closes 400 ms after the pointer leaves both.
- **Keyboard accessible** - Flyouts can be toggled and navigated with the
  keyboard, and report their expanded state to assistive technologies.
- **New settings** - *Submenu style* (`Inline list` / `Side flyout`, default
  `Side flyout`), *Flyout max rows* (default 14), *Flyout max width* (default
  320 px, longer labels are ellipsised) and *Flyout screen offset* (default
  48 px, the minimum gap to the top/bottom screen edge).
- **Smaller menu corners** - 4 px rounding on the overflow popup and flyouts,
  replacing the shell theme's 20 px.
- **Scroll ghosting fix** - Submenus no longer leave a visual residue while
  scrolling.
- **Development logging** - The fork enables verbose `[ZStatusTray]` debug
  logging (`DEBUG = true` in `zstatustray/src/extension.js`).
- **Code style** - The fork's sources are reformatted (2-space indent, double
  quotes), so textual diffs against upstream are noisy even where behaviour is
  identical.

Everything else (SNI/DBusMenu handling, icon modes, effects, reordering, icon
strip overflow) is unchanged upstream behaviour. The fork currently declares
GNOME 46-48 in its metadata.

## Compatibility

| GNOME Version | Status |
|---------------|--------|
| GNOME 46 | Supported |
| GNOME 47 | Supported |
| GNOME 48 | Supported |
| GNOME 49 | Supported |
| GNOME 50 | Supported |
| GNOME 51 | Supported |

> The table above describes upstream Status Tray. This fork declares GNOME
> 46-48 in `zstatustray/src/metadata.json` and is developed and tested on
> GNOME 48.

### Tested Applications

- Nextcloud
- Discord
- Slack
- Bitwarden
- Dropbox
- Telegram
- Steam
- And many more...

## Installation

> This fork is not published on extensions.gnome.org, so it does not appear in
> Extension Manager's search. It can still be installed through Extension
> Manager from a zip file (see below), and it can run alongside the upstream
> extension, which can be installed from EGO (see
> [Upstream Status Tray](#upstream-status-tray)).
>
> The UUID is intentionally `zstatustray@local`. That form is fine for local
> installs (Extension Manager's *Install from file* or `gnome-extensions
> install`), but extensions.gnome.org requires a domain-style UUID such as
> `name@example.com`. Publishing to EGO is not planned; if it ever is, the UUID
> must be changed consistently in `zstatustray/src/metadata.json`,
> `zstatustray/install.sh` and `zstatustray/package.sh`.

### Option A: Extension Manager (from file)

Extension Manager does not install extensions straight from a Git repository;
it needs a packaged zip. Prebuilt ones are attached to every
[release](https://github.com/zunkun/status-tray/releases):

1. Download `zstatustray@local.shell-extension.zip` from the latest release
   (or build it yourself with `./zstatustray/package.sh`).
2. Open Extension Manager, go to the **Installed** tab, open the app menu and
   choose **Install from file**, then pick the zip.
3. Restart GNOME Shell and enable the extension (steps 3-4 below).

The same zip works from the command line:

```bash
gnome-extensions install --force zstatustray@local.shell-extension.zip
```

Extension Manager only auto-updates extensions hosted on
extensions.gnome.org, so after a code change download/install the new zip
again (or use the source install below during development).

### Option B: From source

1. Clone the repository:
   ```bash
   git clone https://github.com/zunkun/status-tray.git
   cd status-tray/zstatustray
   ```

2. Run the fork's installer (add `--symlink` to link back to the working tree
   during development):
   ```bash
   ./install.sh
   ```

3. Restart GNOME Shell:
   - **X11**: Press `Alt+F2`, type `r`, press Enter
   - **Wayland**: Log out and log back in

4. Enable the extension:
   ```bash
   gnome-extensions enable zstatustray@local
   ```

### Upstream Status Tray

The original extension is available on extensions.gnome.org:

[<img alt="Get it on GNOME Extensions" height="100" src="https://raw.githubusercontent.com/keithvassallomt/status-tray/refs/heads/main/assets/get-it-on-ego.svg?sanitize=true">](https://extensions.gnome.org/extension/9164/status-tray/)

It installs with UUID `status-tray@keithvassallo.com`; this fork uses a
different UUID and schema, so both can be enabled at the same time without
sharing settings.

## Usage

Once installed and enabled, Status Tray automatically appears in your GNOME panel whenever an application registers a tray icon. Simply:

1. **Click** on a tray icon to open its menu
2. **Select** menu items to interact with the application

![Tray menu example](assets/screenshot-menu.png)

## Configuration

Access settings through GNOME Extensions app or by running:

```bash
gnome-extensions prefs zstatustray@local
```

Preferences are split into three pages: **Apps** lists your tray apps,
**Appearance** covers how icons look and where they sit, and **Behaviour**
covers clicking, the keyboard shortcut and overflow. About Status Tray is in the
main menu.

![Preferences window](assets/screenshot-prefs.png)

### Icon Mode

Choose how tray icons are displayed:

| Mode | Description |
|------|-------------|
| **Symbolic** | Monochrome icons that match your shell theme (default) |
| **Original** | Full-color icons as provided by applications |

![Icon modes comparison](assets/screenshot-icon-modes.png)

### Icon Size

Set the size of tray icons in the panel with the **Size** slider on the
Appearance page, from 14 to 20 pixels (default 16). Panel icons and the
overflow button resize immediately.

### Padding Between Icons

Adjust the gap between adjacent tray icons with the **Padding between icons**
slider, from 0 to 20 pixels (default 4). The value is the total gap between two
neighbouring icons.

### Icon Interaction

Choose what clicking a tray icon does with **Click action** on the Behaviour page:

| Mode | Behaviour |
|------|-----------|
| **Click for menu** (default) | Left or right click opens the app menu |
| **Left click to open, Right click for menu** | Left click opens the app window; right click opens the menu |
| **Double-click to open, Click for menu** | Double click opens the app window; a single click opens the menu after a brief delay |

In every mode, right click shows the menu and middle click triggers the app's
secondary action. Apps that don't expose a working activate action fall back to
showing the menu.

### App Management

- **Enable/Disable Apps** - Toggle visibility for individual applications
- **Drag & Drop** - Reorder apps by dragging the handle on the left

### Custom Icons

Override any app's icon with a system icon or custom image:

1. Click the icon picker button next to an app to open the picker dialog
2. Search for a system icon or click "Choose File..." for a custom image
3. Optionally toggle **Use as Fallback Only**, **Ignore App Status Icons**, or **Match by App Name** for this app
4. Close the dialog when you're done — changes are saved as you pick them

![Icon picker dialog](assets/screenshot-icon-picker.png)

### Panel Overflow

Tight on panel space? Turn on **Enable overflow** on the Behaviour page to keep
only the first *N* tray icons inline; the rest collapse under a single button
at the right of the tray. What that button does depends on the mode:

- **Icon menu** (default) - Click the button to get a menu that lists each
  collapsed app. Each app's full menu opens in a **side flyout** beside the row
  (this fork's main change) instead of expanding inline, so the menu keeps a
  constant height. Set *Submenu style* to `Inline list` to get the upstream
  expand-under-the-row behaviour.
- **Icon strip** - The button is an arrow. Click it and the collapsed icons
  slide out in the panel beside it, each opening its own menu as usual. Click
  the arrow again to tuck them away. If there are more icons than the strip
  has room for, scroll the mouse wheel over it, or click an icon at its faded
  edge, to bring the rest into view.

The settings:

- **Enable overflow** - Turn the feature on or off (disabled by default)
- **Mode** - Icon menu or Icon strip, as above
- **Button icon** (Icon menu only) - Keep the static tray glyph (default), show
  a dynamic preview of up to 4 hidden icons in colour or in monochrome, or set
  your own custom icon (a theme icon or an image file)
- **Strip width** (Icon strip only) - How many icons the strip shows at once
  (1-20, default 4) before it scrolls. When there are more, half of the next
  icon peeks out, faded, at the edge. On a crowded panel the strip can shrink
  to fewer.
- **Inline icon limit** - Choose how many icons stay directly in the panel
  (0-20, default 0) before the rest overflow. At 0, every tray item goes in the
  overflow menu or strip.
- **Submenu style** (Icon menu only, fork) - `Side flyout` (default) opens an
  app's menu beside its row; `Inline list` expands it under the row like
  upstream Status Tray.
- **Flyout max rows** (fork) - How many rows a flyout shows before it scrolls
  (0-50, default 14; 0 = no limit).
- **Flyout max width** (fork) - Width cap in pixels for a flyout (0-1000,
  default 320; 0 = no limit). Longer labels are ellipsised.
- **Flyout screen offset** (fork) - Minimum gap in pixels between a flyout and
  the top/bottom screen edge (0-300, default 48).

The static glyph honours the global Icon style setting. The dynamic previews
set their own colour treatment (colour or monochrome) independently of it; the
monochrome preview adds a separating outline so overlapping icons stay legible.

### Icon Effects

Fine-tune how icons appear in symbolic mode:

- **Desaturation** - Control grayscale conversion (0% = color, 100% = grayscale)
- **Brightness** - Adjust icon brightness
- **Contrast** - Adjust icon contrast
- **Tint** - Apply a custom color tint

![Icon effects dialog](assets/screenshot-effects.png)

## How It Works

Status Tray implements the StatusNotifierItem (SNI) protocol, the modern replacement for the legacy XEmbed system tray. It provides its own `org.kde.StatusNotifierWatcher` D-Bus service, allowing applications to register tray icons directly with the extension.

### Key Technical Features

- **Self-contained** - No dependency on external daemons like `snixembed` or AppIndicator libraries
- **DBusMenu Integration** - Fetches dynamic menus directly from applications
- **Electron Support** - Handles Electron/Chromium apps that use custom icon paths
- **Flatpak Compatible** - Gracefully handles sandboxed applications

### Design Choices

- **SNI proxy first** - Uses `Gio.DBusProxy` with interface XML, falls back to direct calls for non-standard implementations
- **Name owner resolution** - Resolves well-known bus names to unique owners during registration, with sender fallback
- **Menu refresh** - Calls `AboutToShow` before `GetLayout` and keeps a placeholder until layout succeeds
- **Icon pipeline** - Prefers `IconName`, then `IconThemePath` file lookup, then `IconPixmap`

## Troubleshooting

### Icons not appearing

1. Ensure the extension is enabled:
   ```bash
   gnome-extensions list --enabled | grep zstatustray
   ```

2. Check if the app is disabled in settings

3. Restart the application after enabling the extension

### Menu not opening

Some applications may take a moment to initialize their menus. If clicking has no effect:

1. Wait a few seconds and try again
2. Check application logs for errors

### Icons look wrong

1. Try switching between Symbolic and Original icon modes
2. Use the icon override feature to set a custom icon
3. Adjust icon effects for better visibility

### Viewing Logs

```bash
journalctl -f -o cat /usr/bin/gnome-shell 2>&1 | grep -i zstatustray
```

## Manual Verification

1. Install and reload GNOME Shell (X11: `Alt+F2` → `r`, Wayland: log out/in).
2. Launch a known SNI app (e.g., Dropbox, Slack, Telegram) and confirm the icon appears.
3. Click the icon and verify the menu opens and actions trigger.
4. Toggle Icon Mode in preferences and confirm the icon restyles immediately.
5. Disable the app in preferences and confirm the icon hides, then re-enable.

## Contributing

This is a personal fork, so changes here target `zstatustray/` first; bug reports
and features that are not fork-specific are best sent to
[upstream](https://github.com/keithvassallomt/status-tray). See the
[developer documentation](docs/status-tray.md) for technical details.

### Development Setup

1. Clone and install in development mode (symlink back to the working tree):
   ```bash
   git clone https://github.com/zunkun/status-tray.git
   cd status-tray/zstatustray
   ./install.sh --symlink
   ```

2. Make your changes

3. Restart GNOME Shell to test (X11: `Alt+F2` → `r`; Wayland: log out/in, or
   run a nested shell with `dbus-run-session -- gnome-shell --nested --wayland`)

4. Commit and push to your fork

### Releasing an installable zip

1. Bump `version-name` in `zstatustray/src/metadata.json`.
2. Build the zip locally if you want to check it:
   ```bash
   ./zstatustray/package.sh
   ```
3. Tag and push; the `Release ZStatusTray` workflow rebuilds the zip and
   attaches it to a GitHub release:
   ```bash
   git tag zstatustray-v2.10-flyout.2
   git push origin zstatustray-v2.10-flyout.2
   ```

The zip contains `schemas/gschemas.compiled`, because a local install does not
compile GSettings schemas the way extensions.gnome.org does. It keeps the local
UUID `zstatustray@local`, so it is for local installation only, not for EGO
submission.

## License

This project is licensed under the GNU General Public License v3.0 - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- The GNOME Shell team for the excellent extension API
- The KDE team for the StatusNotifierItem specification
- The AppIndicator project for pioneering modern system tray support

---

<p align="center">
  Made with care for the GNOME community
</p>
