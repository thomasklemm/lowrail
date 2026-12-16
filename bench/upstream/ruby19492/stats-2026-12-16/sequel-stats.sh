#!/usr/bin/env bash
# usage: sequel-stats.sh RUBY_BINDIR GEM_HOME OUT  -> ruby-bench sequel under --yjit-stats, per-iteration counter deltas
bindir=$1; gems=$2; out=$3
export GEM_HOME=$gems GEM_PATH=$gems PATH="$gems/bin:$bindir:$PATH"
export YJIT_BENCH_STATS=num_send_dynamic,num_send,send_singleton_class
export WARMUP_ITRS=10 MIN_BENCH_ITRS=10 MIN_BENCH_TIME=0
cd "$HOME/src/ruby-bench"
"$bindir/ruby" -v > "$out" 2>&1
"$bindir/ruby" --yjit --yjit-stats=quiet -I harness benchmarks/sequel/benchmark.rb >> "$out" 2>&1
echo "exit $?" >> "$out"
