#!/usr/bin/env bash
# lane.sh with VALGRIND_PREFIX taken from the environment. census14z/lane.sh with ORDER (space-separated mode:twin, e.g. "zjit:a zjit:b") to run a subset.
# One measuring lane for census 14z (docs/upstream/zjit-census-14.md): interpreter, YJIT and ZJIT on one Ruby master
# build, two fresh processes per mode (the twins a and b are the A/A), each from the database snapshot (db.sh).
#   lane.sh wall OUT CPU APP FIRST_ROUND LAST_ROUND   wall time, pinned to CPU, order I Y Z Z Y I (odd) / Z Y I I Y Z (even)
#   lane.sh cg   OUT -   APP                          Callgrind Ir, one round, order I Y Z Z Y I
# Output: OUT/APP/rNN-MODE-T.json (wall) or OUT/APP/census/c14cg-T/APP-MODE.json with its dumps (cg).
set -uo pipefail
kind=$1 out=$2 cpu=$3 app=$4 first=${5:-1} last=${6:-1}
root=/home/user/workspace/repo
ruby=$HOME/rubies/${MASTER:-master-0d399335b7}
Z="--zjit-exec-mem-size=512 --zjit-mem-size=1024"
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
export RUBY_GC_HEAP_INIT_BYTES=33554432
export CENSUS_WALL_WARM=${CENSUS_WALL_WARM:-80} CENSUS_WALL_WINDOWS=${CENSUS_WALL_WINDOWS:-20} CENSUS_WALL_CYCLES=${CENSUS_WALL_CYCLES:-5}
# Writebook's "POST page" adds a page per cycle, and every later request renders a longer book (zjit-gap-census-3).
[ "$kind" = wall ] && [ "$app" = writebook ] && export CENSUS_WALL_SKIP="POST page (turbo_stream)"
if [ "$kind" = cg ]; then
  export CGEXT=$HOME/w/cgext-${MASTER:-master-0d399335b7} VALGRIND_PREFIX=${VALGRIND_PREFIX:-$HOME/w/vg319brk}
  export CENSUS_WARMUP=${CENSUS_WARMUP:-60} CENSUS_CG_CYCLES=2 CENSUS_CG_MIN_WINDOWS=15 CENSUS_CG_MAX_WINDOWS=15 CENSUS_CG_ATTEMPTS=1
fi
mkdir -p "$out/$app"

one() { # NAME MODE TWIN
  local name=$1 mode=$2 twin=$3 s rc
  local json=$out/$app/$name.json
  [ -f "$json" ] && { echo "skip $app $name"; return; }
  s=$(date +%s)
  "$root/bench/upstream/census14z/db.sh" restore "$app"
  local pin=(); [ "$cpu" != - ] && pin=(taskset -c "$cpu")
  local label=$name; [ "$kind" = cg ] && label=c14cg-$twin
  local opt="--wall=$Z"; [ "$kind" = cg ] && opt="--callgrind=$Z"
  # The interpreter has no JIT counters, so the harness skips the 15 warm windows of 2 cycles: give it 90 warmup
  # cycles, so every mode measures cycles 91-92 against the same database size.
  local warm=${CENSUS_WARMUP:-}; [ "$kind" = cg ] && [ "$mode" = interp ] && warm=$(( CENSUS_WARMUP + 30 ))
  (cd "$root" && { [ -n "$warm" ] && export CENSUS_WARMUP=$warm; true; } && PATH=$base:$PATH "${pin[@]}" script/census run --label "$label" --corpus censusz14 --ruby "$ruby/bin" \
    --modes "$mode" --apps "$app" "$opt" --out "$out/$app/census" > "$out/$app/$name.log" 2>&1)
  rc=$?
  local m=$mode; [ "$mode" = interp ] && m=interpreter
  [ -f "$out/$app/census/$label/$app-$m.json" ] && cp "$out/$app/census/$label/$app-$m.json" "$json"
  echo "$(date +%T) $app $name exit $rc $(( $(date +%s) - s ))s $(grep -o '"gate": "[a-z/]*"' "$json" 2>/dev/null | head -1)"
}

for r in $(seq "$first" "$last"); do
  n=$(printf %02d "$r")
  if (( r % 2 )); then order=(interp:a yjit:a zjit:a zjit:b yjit:b interp:b); else order=(zjit:a yjit:a interp:a interp:b yjit:b zjit:b); fi
  [ -n "${ORDER:-}" ] && read -ra order <<< "$ORDER"
  for p in "${order[@]}"; do
    one "r$n-${p%%:*}-${p##*:}" "${p%%:*}" "${p##*:}"
  done
done
echo "$app $kind done $(date +%T)"
