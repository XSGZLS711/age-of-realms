#!/bin/bash
# Build a local, unsigned universal Mac playtest using the unmodified standard Godot app.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GODOT_APP:?Set GODOT_APP to the absolute path of Godot.app}"
G="$GODOT_APP/Contents/MacOS/Godot"
OUT="${OUT_DIR:-$PWD/build/Mac}"
DEST="$OUT/AgeOfRealms.app/Contents"
mkdir -p "$DEST"/{MacOS,Resources,Helpers}
mkdir -p build
touch build/.gdignore
"$G" --headless --import
"$G" --headless --export-pack macOS "$DEST/Resources/Realms.pck"
cp tools/Info.plist "$DEST/Info.plist"
cp GODOT-LICENSES.txt "$DEST/Resources/"
"$G" --headless -s tools/app_icon.gd
cp "$PWD/build/Realms.icns" "$DEST/Resources/Realms.icns"
clang -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 tools/launcher.c -o "$DEST/MacOS/Realms"
if [ ! -d "$DEST/Helpers/Godot.app" ]; then
    ditto "$GODOT_APP" "$DEST/Helpers/Godot.app"
fi
mkdir -p "$DEST/Resources/docs/screens"
cp CREDITS.md README.md PROGRESS.md GAME_DESIGN.md ROADMAP.md "$DEST/Resources/"
cp docs/screens/*.jpg "$DEST/Resources/docs/screens/"
