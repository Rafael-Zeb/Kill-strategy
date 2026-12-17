#!/bin/bash
# bash tests/league.sh name count parallelism [start_cash [worker_price [first_id]]]
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ${1:-} =~ ^[a-zA-Z0-9_-]+$ && ${2:-} =~ ^[1-9][0-9]*$ && ${3:-} =~ ^[1-9][0-9]*$ ]] || exit 2
D=".build/$1"
mkdir -p "$D"
runner="${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}"
jobs_to_wait=()
logs=()
for ((i=0;i<$3;i++)); do
    logs+=("$D/g$i.txt")
    # Simulations finish in _initialize. Quit on the first frame if a script aborts.
    "$runner" --headless --quit-after 1 --path . --log-file "$PWD/$D/g$i.log" -s tests/league.gd -- "$i" "$3" "$2" "${@:4}" > "$D/g$i.txt" 2>&1 &
    jobs_to_wait+=("$!")
done
failed=0
for pid in "${jobs_to_wait[@]}"; do wait "$pid" || failed=1; done
if grep -hE 'SCRIPT ERROR|Parse Error|Failed to load script' "${logs[@]}"; then exit 1; fi
[[ $failed == 0 ]]
grep -h '^GAME ' "${logs[@]}" | cut -d' ' -f2 | sort -t, -k1n > "$D/results.csv"
awk -F, -v start="${6:-0}" -v total="$2" 'NF != 25 || $1 != start + NR - 1 {bad=1} END {exit bad || NR != total-start}' "$D/results.csv"
printf 'id,ending\n' > "$D/endings.csv"
grep -h '^END ' "${logs[@]}" | awk '{print $2","$3}' | sort -t, -k1n >> "$D/endings.csv"
awk -F, -v start="${6:-0}" -v total="$2" 'NR>1 && ($1 != start + NR - 2 || $2 !~ /^(control|empty|hq|timeout)$/) {bad=1} END {exit bad || NR != total-start+1}' "$D/endings.csv"
wc -l "$D/results.csv"
