# WhatsGlass — Frosted-Glass WhatsApp Widget for KDE Plasma 6

A sleek frosted-glass **KDE Plasma 6 Plasmoid** for WhatsApp Web — designed to sit cleanly on your desktop or live in your panel/dock with an unread badge, smart single-column compact mode, one-click privacy blur, and pop-out floating window support.

> **واتس جلاس** — ويدجت واتساب زجاجي أصلي لسطح المكتب واللوحة في **KDE Plasma 6**، يتيح جميع إمكانيات واتساب ويب مع وضع العمود الواحد، وتغبيش الخصوصية، ونافذة عائمة بضغطة واحدة.

## Features
- **Desktop & Panel Ready**: Place directly on your desktop (drag, resize, edit in Plasma Edit Mode) or pin to your panel/dock with a live unread message badge.
- **Frosted Glass Theme (`✦`)**: Translucent dark glass styling matching KDE Plasma's frosted aesthetic, with adjustable tint opacity and instant fallback to WhatsApp Classic theme.
- **Smart Single-Column Compact Mode (`◫`)**: Automatically switches to a mobile-like single-column chat list with a floating Back button when the widget is narrow, and expands to full two-pane view when widened.
- **One-Click Privacy Blur (`👁`)**: Instantly blurs contact names, avatars, and message bubbles (reveals gently on hover).
- **Pop-Out Floating Window (`⬆`)**: Detach the live WhatsApp session into a floating window above all apps without reloading, then dock it back into the widget anytime.
- **Full Official WhatsApp Web**: Persistent login (scan QR once), voice notes (mic permission), file uploads/downloads, stickers, channels, statuses, and zero ban risk.
- **Arabic & English UI**: Auto-detects locale or selectable in **Configure WhatsGlass → Behavior**.
- **Global Shortcut**: Assign any shortcut (such as `Meta+W`) natively via **Right-click Widget → Configure WhatsGlass → Keyboard Shortcuts**.

## Requirements
Requires Qt6 WebEngine QML module:
- **Ubuntu / Kubuntu / KDE Neon / Debian**: `sudo apt install qml6-module-qtwebengine`
- **Arch Linux / Manjaro / CachyOS**: `sudo pacman -S qt6-webengine`
- **Fedora**: `sudo dnf install qt6-qtwebengine`

*(If `QtWebEngine` is not installed yet, the widget displays friendly installation instructions instead of crashing.)*

## Install Locally / Package for KDE Store
```bash
./package.sh
```
This installs `com.github.elblasy33.whatsglass` locally and creates `dist/whatsglass-1.0.0.plasmoid`, ready to upload to **store.kde.org** under *Plasma 6 Applets*.

## Note for Hybrid Intel + NVIDIA Wayland Systems
If you experience GPU texture artifacts in Qt6 WebEngine inside `plasmashell` on Intel Mesa + Wayland, you can add `QTWEBENGINE_CHROMIUM_FLAGS="--disable-gpu --disable-gpu-compositing"` to `~/.config/environment.d/qtwebengine.conf` and re-login (or use the included standalone `whatsglass` Layer-Shell companion app in `src/` which applies this automatically).

## License
GPL-3.0-or-later
