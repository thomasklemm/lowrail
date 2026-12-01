#!/usr/bin/env bash
# wall-zjit2.sh [OUT] : ZJIT-only rerun of wall.sh with longer warm-ups, after the first cohort's ZJIT processes compiled
# 2 ISEQs within the last six warm-up iterations (iterations 29-30) and so failed the census JIT-flat gate. Same lanes,
# cores, arms and order rotation; 20 rounds for the short benchmarks, 6 for the long ones. As run, the short lanes
# started when wall.sh's short lanes were done (PART=short) and the long ones when wall.sh finished (PART=long).
here=$(cd "$(dirname "$0")" && pwd); out=$(realpath -m "${1:-$here/data/wall-zjit2}")
export MODES=zjit
if [ "${PART:-short}" = short ]; then
  bash "$here/wall_more.sh" "$out" 1 20 rubocop:8:120:50 liquid-render:10:50:50 liquid-c:12:50:50
fi
if [ "${PART:-long}" = long ]; then
  bash "$here/wall_more.sh" "$out" 1 6 railsbench:2:50:10 shipit:4:100:10 lobsters:6:100:15
fi
