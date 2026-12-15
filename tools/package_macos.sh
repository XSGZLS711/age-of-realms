#!/bin/bash
# Build an ad hoc signed universal Mac playtest. Never re-sign the input engine.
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
RUNTIME="$DEST/Helpers/Godot.app"
if [ -L "$RUNTIME" ] || [ "$GODOT_APP" -ef "$RUNTIME" ]; then
    echo "Choose a separate build directory for the runtime copy." >&2
    exit 1
fi
ditto "$GODOT_APP" "$RUNTIME"
cmp "$G" "$RUNTIME/Contents/MacOS/Godot"
mkdir -p "$DEST/Resources/docs/screens"
cp CREDITS.md README.md PROGRESS.md GAME_DESIGN.md ROADMAP.md "$DEST/Resources/"
cp docs/RESEARCH-0.6.md docs/RESEARCH-0.7.md docs/RESEARCH-0.8.md "$DEST/Resources/docs/"
cp docs/screens/*.jpg "$DEST/Resources/docs/screens/"

# Sign the copied helper first so the parent can seal all nested resources.
codesign --force --sign - --timestamp=none "$RUNTIME"
codesign --force --sign - --timestamp=none "$OUT/AgeOfRealms.app"
codesign --verify --deep --strict "$OUT/AgeOfRealms.app"
