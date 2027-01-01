#!/usr/bin/env bash
# run.sh OUT APP PHASE...  One app, arms interleaved: main, 8.1.4.1, main, 8.1.4.1. An arm with a result is kept.
# PHASE: interp, yjit (instructions, cpu_harness.rb) or alloc-interp, alloc-yjit (objects, script/census).
# MAIN and OLD take any script/census Rails spec; ONLY names workloads.
set -u
if [[ ! ${R82_CLEAN:-} ]]; then
  exec env -i HOME="$HOME" PATH="$HOME/.local/bin:$PATH" USER="$USER" LANG=C.UTF-8 R82_CLEAN=1 MAIN="${MAIN:-}" OLD="${OLD:-}" ONLY="${ONLY:-}" \
    bash "$0" "$@"
fi
here=$(cd "$(dirname "$0")" && pwd); out=$1 app=$2; shift 2
. "$here/../census16/heap.sh"
cd "$here/../../.."
main=${MAIN:-e0ab9a5c5961f05cf576670078cf138cebaa9cbb} old=${OLD:-3f290b759c8e2ffe7c257951b1255740751355e4}
failed=0
for phase in "$@"; do
  if [[ $phase == interp ]]; then export CENSUS_WARMUP=40; else unset CENSUS_WARMUP; fi # the interpreter has no code to warm
  mode=${phase#*-} tool=("$here/cpu_census.rb") prefix=c
  if [[ $phase == alloc-* ]]; then tool=(script/census) prefix=a; fi
  for arm in m old m2 old2; do
    sha=$main; if [[ $arm == old* ]]; then sha=$old; fi
    json=$out/$app/$prefix$arm/$app-${mode/%interp/interpreter}.json
    if [[ -e $json ]]; then continue; fi
    mise exec ruby@4.0.7 -- ruby "${tool[@]}" run --out "$out/$app" --ruby 4.1.0 --apps "$app" --modes "$mode" --rails "$sha" --label "$prefix$arm" \
      ${ONLY:+--only "$ONLY"}
    [[ -e $json ]] || { echo "FAILED $app $phase $arm"; failed=1; }
  done
  echo "$(date -u +%T) $app $phase done"
done
exit $failed
