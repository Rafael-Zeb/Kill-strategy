#!/bin/bash
# Needs ffmpeg and a C++17 compiler. Geometry approximations, not screenshots.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/assault
"${GODOT:-godot}" --headless --quit-after 2000 -s tests/crowd.gd -- --dump-geometry
c++ -O3 -std=c++17 tools/inspect_scene.cpp -o .build/assault/project
cd .build/assault
for name in shops signs surfaces crew lot neko; do
    ffmpeg -y -v error -i "../../assets/$name.png" -frames:v 1 -pix_fmt rgb24 -f rawvideo "$name.rgb"
done
for shot in {echo,bastion}_{overview,reporter,street,cracks,breach}; do
    ./project "$shot"
    ffmpeg -y -v error -i "$shot.ppm" -frames:v 1 "${shot}_software.png"
done
