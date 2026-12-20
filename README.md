# Fullscreen Notification Island

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge)](LICENSE)
[![DMS Version](https://img.shields.io/badge/DMS-%3E%3D2.2.0-teal?style=for-the-badge)](https://github.com/duxlabs-dev/dux-plugin-registry)
[![Wayland Layer-Shell](https://img.shields.io/badge/Wayland-Overlay%20Layer-0284c7?style=for-the-badge)](https://wayland.freedesktop.org/)

![Fullscreen Notification Island Preview](assets/screenshot.png)

**Fullscreen Notification Island** is a daemon plugin for **Dux Modular Shell (DMS)** that renders an iPhone Dynamic Island-style notification pill directly above fullscreen games, videos, and apps—without putting your entire bar or satellites on the `overlay` layer.

---

## Features (`v0.3.0`)

- **Fullscreen-Only Overlay:** Completely inactive on the normal desktop so your regular DankIsland/DMS notifications behave untouched. When a fullscreen window is focused, a lightweight `WlrLayer.Overlay` surface appears **only while an active notification exists** and unmaps automatically once dismissed or expired.
- **Hover-to-Expand & Timer Pause:** Starts as a sleek centered pill (matching your active DankIsland thickness, top gap, and hover delays). Hovering or left-clicking pauses auto-dismiss and smoothly morphs into an expanded notification card with icon, app name, timestamp, summary, body, close (`×`), `Dismiss`, and primary action button. Moving away collapses it back and resumes the timer.
- **Smart App Icon Resolution:** Uses DMS's native `NotificationService.notificationAppIcon`, `AppIconRenderer`, and `IconThemeService` pipeline with a cached `DesktopEntries` fallback by `desktopEntry` and `appName` (so apps that send missing/generic icons like `dialog-ok` still show their real app icon). Displays an iOS-style corner app badge when showing a contact avatar or preview thumbnail.
- **Multi-Notification Handling:**
  - Compact pill displays a `+N` badge for concurrent active notifications.
  - Scroll the mouse wheel (compact or expanded) or use the `< 1/N >` buttons in the expanded card to browse active alerts.
  - Includes a **Clear all (N)** button during bursts.
  - Keeps your currently viewed notification steady if new ones arrive while you are hovering/reading; jumps to newest when idle.
- **Optional Card Stack Mode:** Switch between **Dynamic Island** (`island`, default) and **Detailed cards** (`card`) in plugin settings.
- **Privacy & Click-Through:** Respects `SettingsData.notificationPopupPrivacyMode`, and tight Wayland input masking lets clicks anywhere outside the pill/card pass straight through to the fullscreen app.

---

## Controls & Gestures

| Action | Gesture | Behavior |
| :--- | :--- | :--- |
| **Expand pill** | **Hover** or **Left-Click** (island mode) | Pauses timeout and morphs into the expanded notification card. |
| **Open app / action** | Click action button (or Left-Click in card mode) | Invokes the notification's `default`/primary action, or hides the popup if none is provided. |
| **Switch notifications** | **Scroll wheel** or `<` / `>` buttons | Cycles through active notifications when multiple arrive at once. |
| **Dismiss one** | **Right-Click** pill/card or click `×` / `Dismiss` | Dismisses the current notification immediately. |
| **Dismiss burst** | Click **Clear all (N)** | Dismisses all currently active popups. |

---

## Installation

### From the DMS Plugin Browser
Once listed in [`duxlabs-dev/dux-plugin-registry`](https://github.com/duxlabs-dev/dux-plugin-registry), install **Fullscreen Notification Island** directly from **DMS Settings → Plugins → Browse plugins**.

### Manual Git Clone
```bash
mkdir -p ~/.config/dms/plugins
git clone https://github.com/MoemenKarmaoui/fullscreen-notification-island.git ~/.config/dms/plugins/FullscreenNotificationIsland
dms ipc call plugin-scan scan
dms ipc call plugins enable fullscreenNotificationIsland
```

*(If your DMS config directory is `~/.config/DankMaterialShell`, `~/.config/dms` typically symlinks to it—either path works.)*

---

## Configuration

Available under **DMS Settings → Plugins → Fullscreen Notification Island**:

| Setting | Default | Description |
| :--- | :---: | :--- |
| **Notification style** (`displayMode`) | `"island"` | **Dynamic Island** (`island`) or **Detailed cards** (`card`). |
| **Enable overlay** (`overlayEnabled`) | `true` | Globally enable/disable the overlay. |
| **Only during fullscreen** (`onlyWhenFullscreen`) | `true` | Hide over normal windows so DankIsland handles normal notifications. |
| **Focused screen only** (`focusedScreenOnly`) | `true` | Show only on the active display. |
| **Expand on hover** (`hoverExpand`) | `true` | Hovering pauses auto-dismiss and expands the card. |
| **Expand by default** (`expandByDefault`) | `false` | Open notifications already expanded. |
| **Animate notifications** (`animationsEnabled`) | `true` | Smooth fade, slide, and pill-to-card morph transitions. |
| **Show queued notification badge** (`showCount`) | `true` | Show `+N` badge on the compact pill during bursts. |
| **Match DankIsland size & top gap** (`followIslandGeometry`) | `true` | Automatically match active DankIsland pill thickness and top margin. |
| **Maximum compact pill width** (`islandWidth`) | `420px` | Upper bound for compact pill width (220–640px). |
| **Expanded card width** (`expandedWidth`) | `460px` | Width of the expanded card (320–640px). |
| **Top margin** (`topMargin`) | `8px` | Used when not matching DankIsland geometry or in card mode. |

---

## Important Setup Notes

### Compositor Blur / Shadow Exclusion (MangoWM)
If your MangoWM config enables global layer blur (`blur_layer = 1`) or layer shadows (`layer_shadows = 1`), the compositor may draw a faint blurred halo around the transparent overlay surface. Add this rule **after** `source=~/.config/mango/dms/layout.conf` in `~/.config/mango/config.conf` (so DMS's `^dms:.*` rule doesn't override it):

```ini
layer_rule = no_animation:1, no_blur:1, no_shadow:1, layer_name:^dms:plugins:fullscreen-notification-island$
```

Then reload MangoWM:
```bash
mmsg dispatch reload_config
```

### Other Notes
- **DMS Overlay Settings:** Leave DankIsland's global *"Use overlay layer"* toggle **off** so only notifications appear above fullscreen windows (not the entire bar).
- **Requirements:** DMS **>= 2.2.0** (uses `qs.DCommon.Widgets`, `qs.DCommon.Common`, `NotificationService.visibleNotifications`, and `CompositorService.fullscreenToplevelOnScreen()`).

---

## Testing

Open any fullscreen app (`F11` / compositor fullscreen) and run:
```bash
notify-send -t 5000 -a "KDE Connect" -i dialog-ok -h string:desktop-entry:org.kde.kdeconnect.daemon "Phone Connected" "Battery 94% · Charging"
```

---

## Disclosure

Parts of this plugin's QML code were developed with AI assistance and tested live on MangoWM + DMS `v2.2.1`.

## License

[MIT License](LICENSE) © 2026 MoemenBenMohamed (MoemenKarmaoui).
