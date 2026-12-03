# WhatsGlass — Frosted-Glass WhatsApp Widget for KDE Plasma 6

A sleek frosted-glass **KDE Plasma 6 Plasmoid** for WhatsApp Web — designed to sit cleanly on your desktop or live in your panel/dock with an unread badge, smart single-column compact mode, one-click privacy blur, and pop-out floating window support.

<p align="center">
  <a href="https://store.kde.org/p/2383422/"><img alt="KDE Store" src="https://img.shields.io/badge/KDE%20Store-WhatsGlass-1d99f3?logo=kde&logoColor=white"></a>
  <a href="https://github.com/elblasy33/whatsglass/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/elblasy33/whatsglass"></a>
  <img alt="Plasma 6" src="https://img.shields.io/badge/Plasma-6-1d99f3">
  <img alt="License GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-green">
</p>

<p align="center"><img src="docs/screenshots/hero.png" alt="WhatsGlass in the panel (left) and on the desktop in single-column mode (right)" width="800"></p>

> **واتس جلاس** — ويدجت واتساب زجاجي أصلي لسطح المكتب واللوحة في **KDE Plasma 6**، يتيح جميع إمكانيات واتساب ويب مع وضع العمود الواحد، وتغبيش الخصوصية، ونافذة عائمة بضغطة واحدة.

## Features
- **Desktop & Panel Ready**: Place directly on your desktop (drag, resize, edit in Plasma Edit Mode) or pin to your panel/dock with a live unread message badge.
- **Frosted Glass Theme (`✦`)**: Translucent dark glass styling matching KDE Plasma's frosted aesthetic, with adjustable tint opacity and instant fallback to WhatsApp Classic theme.
- **Smart Single-Column Compact Mode (`◫`)**: Automatically switches to a mobile-like single-column chat list with a floating Back button when the widget is narrow, and expands to full two-pane view when widened.
- **One-Click Privacy Blur (`👁`)**: Instantly blurs contact names, avatars, and message bubbles (reveals gently on hover).
- **Pop-Out Floating Window (`⬆`)**: Detach the live WhatsApp session into a floating window above all apps without reloading, then dock it back into the widget anytime.
- **Native KDE Notifications with Quick Reply**: WhatsApp messages appear as Plasma notifications; click to jump straight to the chat, or reply inline from the notification (only sent when the opened chat matches the sender, otherwise the chat opens instead).
- **Mobile-like Narrow Layout**: QR login page and chats fit any width without clipping or sideways scrolling; RTL-aware back button, Esc / mouse-back to return to the list, contact-info panels take the full column.
- **Full Official WhatsApp Web**: Persistent login (scan QR once), voice notes (mic permission), file uploads/downloads, stickers, channels, statuses, and zero ban risk.
- **Arabic & English UI**: Auto-detects locale or selectable in **Configure WhatsGlass → Behavior**.
- **Global Shortcut**: Assign any shortcut (such as `Meta+W`) natively via **Right-click Widget → Configure WhatsGlass → Keyboard Shortcuts**.

## Development
`qml/whatsapp_inject.js` is the single source of the WhatsApp Web enhancement script. The plasmoid embeds a generated copy (`plasmoid/contents/code/inject.js`); `package.sh` regenerates it, or run `tools/gen_plasmoid_inject.py` (`--check` to verify it is in sync).

## Screenshots
| Panel popup — frosted glass, two panes | Desktop — single-column (mobile-like) |
|---|---|
| <img src="docs/screenshots/panel-glass.png" width="380"> | <img src="docs/screenshots/desktop-compact.png" width="380"> |

*Chats are blurred with the built-in Privacy Blur.*

## Requirements
Requires Qt6 WebEngine QML module:
- **Ubuntu / Kubuntu / KDE Neon / Debian**: `sudo apt install qml6-module-qtwebengine`
- **Arch Linux / Manjaro / CachyOS**: `sudo pacman -S qt6-webengine`
- **Fedora**: `sudo dnf install qt6-qtwebengine`

*(If `QtWebEngine` is not installed yet, the widget displays friendly installation instructions instead of crashing.)*

## Install
**From Plasma (recommended):** right-click the desktop → **Add Widgets…** → **Get New Widgets…** → **Download New Plasma Widgets…** → search **WhatsGlass** → **Install**.
Or from the [KDE Store page](https://store.kde.org/p/2383422/).

**From a file:** download `whatsglass-<version>.plasmoid` from [Releases](https://github.com/elblasy33/whatsglass/releases/latest), then
`kpackagetool6 -t Plasma/Applet -i whatsglass-<version>.plasmoid` (use `-u` to upgrade).

**Upgrading:** Add Widgets… → Get New Widgets… → Download New Plasma Widgets… → **Updates** tab, or `kpackagetool6 -t Plasma/Applet -u whatsglass-<version>.plasmoid`, then log out and back in (or `systemctl --user restart plasma-plasmashell`) so Plasma loads the new version.

**التحديث:** من نفس نافذة تحميل الويدجتات ← تبويب التحديثات، وبعدين اعمل تسجيل خروج ودخول (أو `systemctl --user restart plasma-plasmashell`).

**التثبيت من سطح المكتب:** كليك يمين ← إضافة ويدجتات ← تحميل ويدجتات جديدة ← ابحث عن WhatsGlass ← تثبيت.

## Glass over other apps
With the panel's **Adaptive** opacity, Plasma turns every panel popup opaque while a window is maximized. Since 1.1.1 WhatsGlass keeps its popup translucent anyway when Frosted Glass is on. The blur behind it comes from KWin: keep *System Settings → Desktop Effects → Blur* enabled. How see-through WhatsApp's own panels are is set with the 💧 button (content transparency).

## Build from Source / Package for KDE Store
```bash
./package.sh
```
This installs `com.github.elblasy33.whatsglass` locally and creates `dist/whatsglass-<version>.plasmoid`, ready to upload to **store.kde.org** under *Plasma 6 Applets*.

## Note for Hybrid Intel + NVIDIA Wayland Systems
If you experience GPU texture artifacts in Qt6 WebEngine inside `plasmashell` on Intel Mesa + Wayland, you can add `QTWEBENGINE_CHROMIUM_FLAGS="--disable-gpu --disable-gpu-compositing"` to `~/.config/environment.d/qtwebengine.conf` and re-login (or use the included standalone `whatsglass` Layer-Shell companion app in `src/` which applies this automatically).

## License
GPL-3.0-or-later
