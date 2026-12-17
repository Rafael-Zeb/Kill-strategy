#!/bin/bash
# Fixed, disjoint medium-difficulty blocks. IDs 0..149 are only for pilots.
# Run from the project root: GODOT=godot bash tests/final_league.sh [parallelism]
set -euo pipefail
cd "$(dirname "$0")/.."
N=${1:-8}
out=.build/final
mkdir -p "$out"
sets=()
for start in 150 450 750 1050; do
    end=$((start + 300))
    if [[ $start == 1050 ]]; then end=1200; fi
    name="final$start"
    echo "Medium: [$start, $end)"
    bash tests/league.sh "$name" "$end" "$N" 130 50 "$start" 1
    python3 tests/report.py ".build/$name/results.csv" > ".build/$name/report.txt"
    head -5 ".build/$name/report.txt"
    sets+=(".build/$name")
done
for tag in results endings tactics; do
    files=()
    for dir in "${sets[@]}"; do files+=("$dir/$tag.csv"); done
    if [[ "$tag" == results ]]; then cat "${files[@]}"; else awk 'FNR==1 && NR>1{next} 1' "${files[@]}"; fi > "$out/$tag.csv"
done
awk -F, '$1!=NR+149{bad=1} END{exit bad || NR!=1050}' "$out/results.csv"
python3 tests/report.py "$out/results.csv" | tee "$out/report.txt"
for spec in easy:0 hard:2; do
    name=${spec%:*}
    bash tests/league.sh "$name" 1216 "$N" 130 50 1200 "${spec#*:}"
    python3 tests/report.py ".build/$name/results.csv" > ".build/$name/report.txt"
    head -5 ".build/$name/report.txt"
done
