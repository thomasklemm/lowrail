#!/usr/bin/env bash
# run1.sh BUILD BENCH NAME OUT WARMUP ITRS [CPU] : one ZJIT ruby-bench process in a private copy. BUILD is under ~/opt.
set -uo pipefail
build=$1 bench=$2 name=$3 out=$(realpath -m "$4") w=$5 n=$6 cpu=${7:-}
rb=${RUBY_BENCH_DIR:-$HOME/w/ruby-bench}; copy=$HOME/w/rbc/$bench-$name; mkdir -p "$out" "$HOME/w/rbc"; rm -rf "$copy"; mkdir -p "$copy/benchmarks"
for f in "$rb"/*; do [ "${f##*/}" = benchmarks ] || cp -a "$f" "$copy/"; done
cp -a "$rb/benchmarks/$bench" "$copy/benchmarks/"
unset RUBYOPT BUNDLE_GEMFILE GEM_HOME GEM_PATH
export PATH=$HOME/opt/$build/bin:$PATH HARNESS=zsr ZSR_WARMUP=$w ZSR_ITRS=$n ZSR_JSON=$out/$bench-$name.json RUBY_GC_HEAP_INIT_BYTES=33554432
pin=(); [ -n "$cpu" ] && pin=(taskset -c "$cpu")
(cd "$copy" && "${pin[@]}" ruby --zjit ${ZSR_FLAGS:-} "benchmarks/$bench/benchmark.rb") > "$out/$bench-$name.log" 2>&1
echo "$bench $name rc=$? $(cut -c1-400 "$ZSR_JSON" 2>/dev/null | sed 's/"times".*//')"; rm -rf "$copy"
