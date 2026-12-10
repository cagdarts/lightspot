#!/bin/zsh
# Takes the README screenshots in docs/ with demo data: --demo uses stock Apple apps and no usage
# history, --backdrop puts a stock wallpaper behind the panel (it briefly covers the screen).
# Needs Screen Recording permission for the terminal running it.
set -euo pipefail
cd "$(dirname "$0")/.."

WALLPAPER="${WALLPAPER:-/System/Library/Desktop Pictures/Sonoma.heic}"
MARGIN=8   # plus the panel's own 40 pt transparent margin
BIN=build/LightSpot.app/Contents/MacOS/LightSpot
mkdir -p build docs

[[ -x "$BIN" ]] || ./scripts/make-app.sh
cat > build/winrect.swift <<'SWIFT'
import CoreGraphics
// Bounds of LightSpot's panel (window layer 8 = modal panel), in CG screen coordinates.
let l = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as! [[String: Any]]
for w in l where (w[kCGWindowOwnerName as String] as? String) == "LightSpot"
    && (w[kCGWindowLayer as String] as? Int) == 8 {
    let b = w[kCGWindowBounds as String] as! [String: Double]
    print(Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!)); break
}
SWIFT
swiftc -O build/winrect.swift -o build/winrect 2>/dev/null

shot() {  # $1 = output name, $2 = query
    "$BIN" --demo --backdrop "$WALLPAPER" --show --query "$2" -AppleLocale en_US -AppleLanguages "(en)" >/dev/null 2>&1 &
    local pid=$!
    sleep 1.5
    local r; r=$(build/winrect)
    if [[ -z "$r" ]]; then kill $pid; echo "panel not visible for $1" >&2; return 1; fi
    read X Y W H <<< "$r"
    screencapture -x -R"$((X - MARGIN)),$((Y - MARGIN)),$((W + 2 * MARGIN)),$((H + 2 * MARGIN))" "docs/$1.png"
    kill $pid; wait $pid 2>/dev/null || true
    echo "docs/$1.png"
}

shot apps "s"
shot settings "dark"
shot calculator "1280*0.18+42/3"
shot empty ""
