#!/usr/bin/env bash
# Layout control for OO1 round 3: the same lane with the head replaced by base plus one unused private method
# (ceb68fe09e, local only: `private def _oo1_sham = nil` after `protected :_get`). It changes nothing a request does,
# so any whole-request Ir it moves comes from the build (boot heap layout and the like), not request work.
#   sham.sh OUT APP 'WORKLOADS' CORPUS MODE [REDIS_DB]
out=$1 app=$2 only=$3 corpus=$4 mode=$5 db=${6:-}
[ -e "$out/$app-$mode.done" ] && exec sleep infinity
cd /home/user/workspace/repo
OO1_REDIS_DB=$db OO1_HEAD=ceb68fe09edfb29b2b065d7ef60cc5c2a45af5fd bash bench/upstream/oo1/v3/lane.sh "$out" "$corpus" "$app" 4.0.10-zjit "$mode" "$only" >> "$out/runs.log" 2>&1
touch "$out/$app-$mode.done"
exec sleep infinity
