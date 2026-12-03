#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLASMOID_DIR="$PROJECT_DIR/plasmoid"
DIST_DIR="$PROJECT_DIR/dist"

VERSION="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Version"])' "$PLASMOID_DIR/metadata.json")"
PLUGIN_ID="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$PLASMOID_DIR/metadata.json")"
ARCHIVE="$DIST_DIR/whatsglass-${VERSION}.plasmoid"

mkdir -p "$DIST_DIR"

# Keep the plasmoid's embedded copy of the WhatsApp Web inject script in sync
python3 "$PROJECT_DIR/tools/gen_plasmoid_inject.py"
rm -f "$ARCHIVE"

echo "[1/2] Packaging KDE Store archive: $ARCHIVE"
(cd "$PLASMOID_DIR" && zip -r -q "$ARCHIVE" metadata.json contents)

echo "[2/2] Installing / upgrading Plasmoid locally ($PLUGIN_ID)..."
if kpackagetool6 -t Plasma/Applet --list | grep -q "$PLUGIN_ID"; then
    kpackagetool6 -t Plasma/Applet -u "$PLASMOID_DIR"
else
    kpackagetool6 -t Plasma/Applet -i "$PLASMOID_DIR"
fi

echo ""
echo "Ready!"
echo "  Installed widget : $PLUGIN_ID (Add via Right-Click Desktop -> Add Widgets -> WhatsGlass)"
echo "  KDE Store bundle : $ARCHIVE"
