#!/usr/bin/env bash
# Callgrind instructions of warm iterations, garbage collection left out, per build (harness: cgwarm_harness.rb).
#   cg-warm.sh OUT_DIR BENCH ARM
set -euo pipefail
mkdir -p "$1"; out=$(cd "$1" && pwd) b=$2 a=$3; unset RUBYOPT
cd "$HOME/w/rb-$a"
export PATH="$HOME/rb/$a/bin:$PATH" HARNESS=cgwarm RUBY_GC_HEAP_INIT_BYTES=33554432 RESULT_JSON_PATH=/dev/null
"$HOME/w/vg319brk/bin/valgrind" --tool=callgrind --instr-atstart=no --smc-check=all-non-file --callgrind-out-file="$out/$b-$a.cg" \
  "$HOME/rb/$a/bin/ruby" -I "$HOME/w/cgext/$a" --zjit "benchmarks/$b/benchmark.rb" > "$out/$b-$a.log" 2>&1
echo "$b $a brk_overflow=$(grep -c 'brk segment overflow' "$out/$b-$a.log" || true) $(for f in "$out/$b-$a.cg".*; do echo -n "${f##*.}:$(sed -n 's/^totals: //p' "$f") "; done) $(grep -c 'jit_unchanged=true flat=true' "$out/$b-$a.log") flat windows; $(grep -o 'gcs=[0-9]*' "$out/$b-$a.log" | tr '\n' ' ')"
