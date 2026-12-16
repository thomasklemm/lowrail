#!/usr/bin/env bash
set -euo pipefail

# From repo root: run.sh RAILS RUBY_BIN CPU_CENSUS_PREFIX OUT ADAPTER MODE CANDIDATE
bin=$(realpath "$2")
source bench/upstream/census14/heap.sh
export VALGRIND_PREFIX=$(realpath "$3")
out=$(realpath "$4")
mkdir -p "$out"
export CENSUS_CPU_EXT=$("$bin/ruby" -e 'load "script/cpu-census"; puts CpuCensus.extension(*ARGV)' "$bin" "$out" | tail -1)
cc -shared -fPIC -O2 -o "$out/fixrand.so" bench/upstream/ruby_bench_round4/fixrand/fixrand.c -ldl
flags=()
if [[ $6 != interpreter ]]; then flags=("--$6"); fi
for twin in mixed single mixed2 single2; do
  rails=$(realpath "$1")
  if [[ $twin == single* ]]; then rails=$(realpath "$7"); fi
  LD_PRELOAD="$out/fixrand.so" "$3/bin/valgrind" --tool=callgrind --instr-atstart=no --smc-check=all \
    --callgrind-out-file="$out/$twin.cg" --log-file="$out/$twin.log" \
    "$bin/ruby" "${flags[@]}" -I"$rails/activesupport/lib" -I"$rails/activemodel/lib" -I"$rails/activerecord/lib" \
    bench/upstream/acp1/measure.rb "$5" "${twin%2}" > "$out/$twin.jsonl"
  ! grep -E 'brk segment overflow|Cannot map memory to grow brk segment' "$out/$twin.log" || exit 1
done
