#!/usr/bin/env bash
# run1.sh KIND BENCH BUILD MODE NAME OUT [CPU]
#   One ruby-bench process with harness pcc_harness.rb in a private copy of the benchmark directory.
#   KIND wall|cg|count, BUILD base|pcc1|count (~/w/rb-BUILD), MODE interp|yjit|zjit, NAME e.g. r03-base-a.
#   Env: PCC_WARMUP, PCC_ITRS; VALGRIND (cg, default the pinned ~/w/vg319brk from script/bench-valgrind); CGEXT (cg, dir with lowrail_callgrind.so).
set -euo pipefail
kind=$1 bench=$2 build=$3 mode=$4 name=$5 out=$6 cpu=${7:-}
here=$(cd "$(dirname "$0")" && pwd)
rb=${RUBY_BENCH_DIR:-$HOME/w/ruby-bench}
prefix=$HOME/w/rb-$build
copy=$HOME/w/rbc/$kind-$bench-$mode-$name-$build
mkdir -p "$out" "$HOME/w/rbc"
rm -rf "$copy"; mkdir -p "$copy/benchmarks"
# A private copy: the apps write databases, logs and caches.
for f in "$rb"/*; do case ${f##*/} in benchmarks) ;; *) cp -a "$f" "$copy/" ;; esac; done
cp "$here/pcc_harness.rb" "$copy/harness/pcc.rb"
cp -a "$rb/benchmarks/$bench" "$copy/benchmarks/$bench"
script=$copy/benchmarks/$bench/benchmark.rb; [ -f "$script" ] || script=$copy/benchmarks/$bench.rb
case $mode in interp) flags=() ;; yjit) flags=(--yjit) ;; zjit) flags=(--zjit) ;; esac
pin=(); [ -n "$cpu" ] && pin=(taskset -c "$cpu")
vg=()
if [ "$kind" = cg ]; then
  vg=("${VALGRIND:-$HOME/w/vg319brk/bin/valgrind}" --tool=callgrind --instr-atstart=no --smc-check=all-non-file
      --callgrind-out-file="$out/$name.cg" --log-file="$out/$name.vg.log")
  flags+=(-I "${CGEXT:-$HOME/w/cgext-$build}")
fi
unset RUBYOPT BUNDLE_GEMFILE
export PATH=$prefix/bin:$PATH HARNESS=pcc PCC_KIND=$kind PCC_JSON=$out/$name.json RUBY_GC_HEAP_INIT_BYTES=33554432
s=$(date +%s)
set +e
(cd "$copy" && "${pin[@]}" "${vg[@]}" ruby "${flags[@]}" "$script") > "$out/$name.log" 2>&1
rc=$?
set -e
# docs/bench.md, Valgrind brk reservation: an overflow rejects the run.
if [ "$kind" = cg ] && grep -q "brk segment overflow" "$out/$name.vg.log"; then echo "BRK OVERFLOW $name"; rc=3; fi
rm -rf "$copy"
echo "$(date +%T) $kind $bench $mode $name exit $rc $(( $(date +%s) - s ))s"
exit $rc
