#!/usr/bin/env bash
# OO1 round 3 whole-request Callgrind: every lane at once (Ir doesn't depend on contention), one app copy per lane.
# Ruby 4.0.10 (one build with YJIT and ZJIT) no JIT, YJIT and ZJIT with glibc's default allocator; master 0d399335b7
# ZJIT with fastbins off (GLIBC_TUNABLES=glibc.malloc.mxfast=0), since its processes otherwise land in two modes about
# 15% apart on malloc_consolidate (allocator/).
#   run.sh OUT
out=$1
[ -e "$out/done" ] && exec sleep infinity # a service restart after the run must not rerun it
cd /home/user/workspace/repo
lane=bench/upstream/oo1/v3/lane.sh
declare -A W=(
  [writebook]="GET book,GET leaf,GET books,POST search"
  [blog]="GET article,GET articles,GET article.json"
  [campfire]="POST bot message (201)"
  [redprints-cfp]="GET proposals,GET proposal"
)
mkdir -p "$out"
for app in writebook blog campfire redprints-cfp; do
  bash $lane "$out" census-oo1r "$app" 4.0.10-zjit interp "${W[$app]}" >> "$out/runs.log" 2>&1 &
  bash $lane "$out" census-oo1ry "$app" 4.0.10-zjit yjit "${W[$app]}" >> "$out/runs.log" 2>&1 &
  bash $lane "$out" census-oo1rz "$app" 4.0.10-zjit zjit "${W[$app]}" >> "$out/runs.log" 2>&1 &
  GLIBC_TUNABLES=glibc.malloc.mxfast=0 bash $lane "$out" census-oo1rm "$app" master-0d399335b7 zjit "${W[$app]}" >> "$out/runs.log" 2>&1 &
done
wait
echo RUNDONE >> "$out/runs.log"; touch "$out/done"
exec sleep infinity
