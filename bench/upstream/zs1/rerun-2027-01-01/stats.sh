#!/usr/bin/env bash
# --zjit-stats of 25 iterations (15 warmup, 10 timed) per benchmark and build, two runs each.
#   stats.sh OUT_DIR    Counters, not times: the processes run next to each other on separate CPUs.
set -euo pipefail
mkdir -p "$1"; out=$(cd "$1" && pwd); unset RUBYOPT
for rep in 1 2; do
  cpu=0
  for b in ${BENCHES:-railsbench lobsters shipit attr-read symbol-block}; do for a in master aa head; do
    (cd "$HOME/w/rb-$a"; PATH=$HOME/rb/$a/bin:$PATH WARMUP_ITRS=15 MIN_BENCH_ITRS=10 MIN_BENCH_TIME=0 \
      RESULT_JSON_PATH=$out/$b-$a-$rep.json setarch x86_64 -R taskset -c $cpu "$HOME/rb/$a/bin/ruby" --zjit --zjit-stats \
      "benchmarks/$b/benchmark.rb" > "$out/$b-$a-$rep.log" 2> "$out/$b-$a-$rep.stats") &
    cpu=$((cpu + 1))
  done; done
  wait
done
echo STATSDONE
