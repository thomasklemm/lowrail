#!/usr/bin/env bash
# cpu_parts.sh OUT WORKERS PHASE APP...  run.sh for apps too large for one process (casa reaches 4 GB under YJIT): four
# operations per process, each group in OUT/APP.N/APP. Never runs one app copy twice at once. join_parts.rb merges the groups.
here=$(cd "$(dirname "$0")" && pwd); out=$1 workers=$2 phase=$3; shift 3
printf '%s\n' "$@" | xargs -P "$workers" -I{} bash -c '
  here=$0 out=$1 phase=$2 app=$3
  n=0
  jq -r "[.workloads[].workload] | _nwise(4) | join(\",\")" "$out/$app/am/$app-interpreter.json" | while IFS= read -r only; do
    n=$((n + 1)); mkdir -p "$out/parts/$app.$n"
    ONLY="$only" bash "$here/run.sh" "$out/parts/$app.$n" "$app" "$phase" < /dev/null > "/tmp/cpu-$app.$n-$phase.log" 2>&1
  done' "$here" "$out" "$phase" {}
echo "PARTS DONE $phase"
