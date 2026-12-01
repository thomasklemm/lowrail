#!/usr/bin/env bash
# run.sh again for writebook and campfire, each lane on its own Redis database emptied before every process (the
# copies' production.rb passes REDIS_URL to the cache store, which otherwise always uses db 0): in
# run.sh their lanes shared Redis db 0, where their fragment and cache entries outlived the process and the database
# snapshot, so whether a request hit its cache depended on the other lanes (writebook GET book objects 5.7k-10k).
#   run2.sh OUT
out=$1
[ -e "$out/done" ] && exec sleep infinity
cd /home/user/workspace/repo
lane=bench/upstream/oo1/v3/lane.sh
declare -A W=([writebook]="GET book,GET leaf,GET books,POST search" [campfire]="POST bot message (201)")
declare -A DB=([writebook]=8 [campfire]=12)
mkdir -p "$out"
for app in writebook campfire; do
  db=${DB[$app]}
  OO1_REDIS_DB=$db bash $lane "$out" census-oo1s "$app" 4.0.10-zjit interp "${W[$app]}" >> "$out/runs.log" 2>&1 &
  OO1_REDIS_DB=$((db + 1)) bash $lane "$out" census-oo1sy "$app" 4.0.10-zjit yjit "${W[$app]}" >> "$out/runs.log" 2>&1 &
  OO1_REDIS_DB=$((db + 2)) bash $lane "$out" census-oo1sz "$app" 4.0.10-zjit zjit "${W[$app]}" >> "$out/runs.log" 2>&1 &
  OO1_REDIS_DB=$((db + 3)) GLIBC_TUNABLES=glibc.malloc.mxfast=0 bash $lane "$out" census-oo1sm "$app" master-0d399335b7 zjit "${W[$app]}" >> "$out/runs.log" 2>&1 &
done
wait
echo RUNDONE >> "$out/runs.log"; touch "$out/done"
exec sleep infinity
