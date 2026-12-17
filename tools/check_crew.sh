#!/bin/bash
# Godot version pinned by project.godot. Use --images to emit software
# geometry projections with the real camera and skeletal poses, not GPU captures.
set -euo pipefail
cd "$(dirname "$0")/.."
G="${GODOT:-godot}"
"$G" --headless --editor --import
if [[ ${1:-} != --images ]]; then exec "$G" --headless -s tests/rigged_crew.gd; fi
out=.build/assault
mkdir -p "$out"
"$G" --headless -s tests/rigged_crew.gd -- --dump-geometry
c++ -O3 -std=c++17 tools/inspect_scene.cpp -o "$out/project"
for atlas in shops signs surfaces crew lot neko; do ffmpeg -y -v error -i "assets/$atlas.png" -frames:v 1 -pix_fmt rgb24 -f rawvideo "$out/$atlas.rgb"; done
cd "$out"
for name in cast{0,1}_{game,street}; do ./project "$name"; ffmpeg -y -v error -i "$name.ppm" -frames:v 1 "${name}_software.png"; done
