#!/bin/bash
# bash tests/league.sh name exclusive_end_id parallelism [start_cash [worker_price [first_id [difficulty [fixed_condition]]]]]
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ${1:-} =~ ^[a-zA-Z0-9_-]+$ && ${2:-} =~ ^[1-9][0-9]*$ && ${3:-} =~ ^[1-9][0-9]*$ ]] || exit 2
D=".build/$1"
mkdir -p "$D"
runner="${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$runner" ]]; then runner="${GODOT:-godot}"; fi
cmd=("$runner" --headless --quit-after 1)
if [[ ${PACKED_LEAGUE:-0} == 1 ]]; then
    pack="${runner%.*}.pck"
    for src in game/{battle,brain,perimeter,rules}.gd tests/league.gd; do
        if [[ ! -f "$pack" || "$src" -nt "$pack" ]]; then
            echo "Stale simulation package: regenerate it with tests/package_league.gd" >&2
            exit 2
        fi
    done
else
    cmd+=(--path . -s tests/league.gd)
fi
jobs_to_wait=()
logs=()
for ((i=0;i<$3;i++)); do
    logs+=("$D/g$i.txt")
    # Simulations finish in _initialize. Quit on the first frame if a script aborts.
    "${cmd[@]}" --log-file "$PWD/$D/g$i.log" -- "$i" "$3" "$2" "${@:4}" > "$D/g$i.txt" 2>&1 &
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
echo 'id,condition,difficulty,seed,p_route,s_route,p_changes,s_changes,p_captains,s_captains,p_calls,s_calls,breaches,first_break_from_tier3,rebuilds,first_rebuild_time,turning,first_break_from_hit' > "$D/tactics.csv"
grep -h '^DETAIL ' "${logs[@]}" | cut -d' ' -f2 | sort -t, -k1n >> "$D/tactics.csv"
awk -F, -v start="${6:-0}" -v total="$2" 'NR>1 && (NF!=18 || $1!=start+NR-2) {bad=1} END {exit bad || NR!=total-start+1}' "$D/tactics.csv"
wc -l "$D/results.csv"
