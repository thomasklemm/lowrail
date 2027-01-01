#!/usr/bin/env bash
# slot_ab.sh OUT APP N MODE OPS  Group N of an app's operations (comma-separated), in slot sN: main, 8.1.4.1, main, 8.1.4.1.
# Groups can run at once. Results are OUT/parts/APP.N/APP/ARM/APP-MODE.json, as join_parts.rb reads them; an existing one is
# kept. MAIN and OLD take any script/census Rails spec. Bundle a new spec with slot.sh first, one slot at a time.
set -u
here=$(cd "$(dirname "$0")" && pwd); out=$1 app=$2 n=$3 mode=$4 ops=$5; export SLOT=s$3
main=${MAIN:-e0ab9a5c5961f05cf576670078cf138cebaa9cbb} old=${OLD:-3f290b759c8e2ffe7c257951b1255740751355e4}
bash "$here/slot.sh" "$SLOT" "$app"
for arm in m old m2 old2; do
  spec=$main; if [[ $arm == old* ]]; then spec=$old; fi
  bash "$here/slot_run.sh" "$out/parts/$app.$n/$app" "$app" "$mode" "$spec" "c$arm" "$ops" || echo "FAILED $app.$n $mode $arm"
done
