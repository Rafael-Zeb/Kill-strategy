#!/bin/bash
# Run from any directory. The Xcode output is regenerated; do not keep edits there.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}"
mkdir -p .build builds/iPad
touch .build/.gdignore builds/.gdignore
for os in macos ios; do
    if [[ ! -f .build/$os.zip ]]; then
        cp "$HOME/Library/Application Support/Godot/export_templates/4.8.stable/$os.zip" ".build/$os.zip"
    fi
done
"$GODOT" --headless --editor --import
"$GODOT" --headless --export-release Mac "builds/Street Wars.app"
"$GODOT" --headless --export-release iPad builds/iPad/StreetWars.ipa
# Only a local project is exported. Godot requires a nonempty placeholder
# team during export; leave the account choice to Xcode.
python3 - <<'PY'
from pathlib import Path
import plistlib
root=Path("builds/iPad")
proj=root/"StreetWars.xcodeproj/project.pbxproj"
proj.write_text(proj.read_text().replace('DEVELOPMENT_TEAM = LOCALBUILD;', 'DEVELOPMENT_TEAM = "";'))
proj.write_text(proj.read_text().replace('DevelopmentTeam = LOCALBUILD;', ''))
options=root/"StreetWars/export_options.plist"
options.write_text(options.read_text().replace('LOCALBUILD', ''))
info=root/"StreetWars/StreetWars-Info.plist"
data=plistlib.loads(info.read_bytes())
for key in ["NSPhotoLibraryUsageDescription","NSCameraUsageDescription","NSMicrophoneUsageDescription"]:
    if not data.get(key): data.pop(key,None)
info.write_bytes(plistlib.dumps(data))
PY
codesign --verify --deep --strict "builds/Street Wars.app"
