# KDE Store listing — WhatsGlass

Live page: https://store.kde.org/p/2383422/

Ready-to-paste material for **store.kde.org** (Plasma 6). Upload the file built by `./package.sh` (`dist/whatsglass-<version>.plasmoid`).

## Placement
| Field | Value |
|---|---|
| Category | **Plasma 6 Extensions → Plasma 6 Applets** (widgets) |
| Name | WhatsGlass |
| License | GPL-3.0-or-later |
| Version | from `plasmoid/metadata.json` (currently 1.1.1) |
| Homepage / source | https://github.com/elblasy33/whatsglass |
| `metadata.json` Category | `Online Services` (shown in *Add Widgets*) |

## Logo
Upload `docs/logo/whatsglass-512.png` (512×512, transparent background) as the product logo.
Smaller renders (`-256`, `-128`) are alongside; the source is `assets/whatsglass.svg`
(re-render with headless Chrome — ImageMagick drops the SVG gradients).

## Tags
Use these (the store takes free-form tags; first ones matter most):

```
whatsapp, whatsapp-web, messenger, chat, plasma6, plasmoid, widget, kde, glass, frosted-glass, notifications, privacy, arabic, rtl, qtwebengine
```

GitHub repository topics are set to the same list (minus spaces/duplicates).

## Screenshots (upload in this order)
1. `docs/screenshots/store-1-panel-glass.png` — panel popup, frosted glass, two-pane layout, full header
2. `docs/screenshots/store-2-desktop-compact.png` — on the desktop, narrow single-column (mobile-like) layout

Both are 1920×1080 (16:9) with chats blurred by Privacy Blur. Cropped versions for the README live next to them.

## Summary (short description)
**EN:** Frosted-glass WhatsApp Web widget for KDE Plasma 6 — panel or desktop, mobile-like single column, native notifications with quick reply, privacy blur.

**AR:** ويدجت واتساب زجاجي لبلازما 6 — في اللوحة أو على سطح المكتب، عمود واحد كالموبايل، إشعارات أصلية مع رد سريع، وتغبيش الخصوصية.

## Description
WhatsGlass brings the official WhatsApp Web into a polished Plasma 6 widget that lives in your panel or right on the desktop.

- **Frosted glass** that reaches WhatsApp's own panels and bubbles, with a live **content-transparency** slider
- **Mobile-like single column** when the widget is narrow: chat list ↔ conversation with a back button (RTL-aware), Esc / mouse-back, full-width contact info
- **Native KDE notifications** — click to jump to the chat, or **reply inline** (sent only when the opened chat matches the sender)
- **Privacy Blur** for names, previews and messages (hover to reveal)
- **Pop-out floating window** without reloading the session
- **Unread badge** on the panel icon, Arabic & English UI, global shortcut support
- Self-healing: offline card with auto-retry, recovery from WhatsApp's "unsupported browser" page

Requires Qt6 WebEngine (`qml6-module-qtwebengine` on Debian/Ubuntu, `qt6-webengine` on Arch, `qt6-qtwebengine` on Fedora). The widget shows these instructions itself if it is missing.

*Not affiliated with WhatsApp or Meta. WhatsApp is a trademark of WhatsApp LLC.*

## Changelog — 1.1.1
- Glass now stays translucent when the panel popup opens over other apps (Plasma's Adaptive panel opacity used to make it opaque while a window was maximized)
- No more doubled tint/frame inside the panel popup
- Loading screen no longer shows two overlapping splash screens

**Upgrade:** Get New Widgets → Updates, then log out/in (or `systemctl --user restart plasma-plasmashell`). Keep KWin's Blur effect enabled for the frosted look.

## Changelog — 1.1.0
- Glass theme rebuilt for WhatsApp's new design system + adjustable content transparency
- Single-column (mobile) mode: robust chat detection, RTL back button, full-width drawers, no sideways scrolling, tidy chat header
- QR login page fits narrow widgets (was clipped)
- Native notifications with click-to-open and quick reply
- Privacy Blur covers header names, list previews and all message rows
- Breeze icons, responsive header with overflow menu, no double frame, offline card
