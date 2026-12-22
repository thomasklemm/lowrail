#!/usr/bin/env bash
# How both pairs ran (2-CPU orb; paths are the orb's). Apps as in ../../hotline_candidates/blog-articles/commands.sh.
# OLD is a checkout of main (pair 1: 60dd1cc7, pair 2: f0cd2f23). R was a checkout with the engine-free candidate,
# which is not on main (README, driver SHA-256 per run).
set -euo pipefail
W=/home/user/work R=$PWD
export PATH=$W/valgrind-brk512/bin:"$(mise where ruby@4.0.7)/bin":$PATH CPATH=$W/valgrind-brk512/include
run() { # DRIVER_ROOT OUT
  RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 RAILS_LOG_LEVEL=error BENCH_COUNTER=callgrind BENCH_HEAP_MODE=fixed \
    BENCH_JOBS=2 BENCH_VARIANT_APP="$R/.corpus/si-blog-fwd" ruby "$1/bench/request_pairs.rb" "$R/.corpus/si-blog-ref" "$2" GET:/articles
}
run "$OLD" $W/rp-compare2/old || echo "old exit $?"   # pair 1: $W/rp-compare/old
run "$R" $W/rp-compare2/new || echo "new exit $?"     # pair 1: $W/rp-compare/new
