#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"

echo "[1/3] Building WhatsGlass..."
cmake -B "$BUILD_DIR" -S "$PROJECT_DIR" -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD_DIR" -j"$(nproc)"

echo "[2/3] Installing binary, icon, and desktop launcher..."
mkdir -p "$HOME/.local/bin" \
         "$HOME/.local/share/applications" \
         "$HOME/.local/share/icons/hicolor/scalable/apps"

install -m 755 "$BUILD_DIR/whatsglass" "$HOME/.local/bin/whatsglass"
install -m 644 "$PROJECT_DIR/assets/whatsglass.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/whatsglass.svg"

cat > "$HOME/.local/share/applications/whatsglass.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=WhatsGlass
GenericName=WhatsApp Desktop Widget
Comment=Frosted-glass WhatsApp Desktop & Floating Widget for KDE Plasma 6
Exec=$HOME/.local/bin/whatsglass
Icon=whatsglass
Terminal=false
Categories=Network;InstantMessaging;
Keywords=whatsapp;chat;widget;glass;messaging;
StartupNotify=false
EOF

echo "[3/3] Refreshing KDE desktop caches..."
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$HOME/.local/share/applications" || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
command -v kbuildsycoca6 >/dev/null 2>&1 && kbuildsycoca6 --noincremental >/dev/null 2>&1 || true

echo "Done! Launch 'WhatsGlass' from your application launcher or run: $HOME/.local/bin/whatsglass"
