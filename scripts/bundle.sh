#!/bin/zsh
# Builds a release LightSpot.app for this Mac, installs it to ~/Applications and starts it.
# On first run from an Applications folder the app adds itself to Login Items.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/LightSpot.app"
DEST="$HOME/Applications"

./scripts/make-app.sh

pkill -x LightSpot 2>/dev/null || true
mkdir -p "$DEST"
rm -rf "$DEST/LightSpot.app"
cp -R "$APP" "$DEST/"
# Drop the staging copy so LightSpot lists only the installed app.
rm -rf "$APP"
touch "$DEST/LightSpot.app"   # refresh Finder / Login Items icon cache
open "$DEST/LightSpot.app"
echo "Installed: $DEST/LightSpot.app (press ⌘Space)"
