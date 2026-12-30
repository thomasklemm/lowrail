#!/usr/bin/env bash
# RUBY19681 rerun: Callgrind instructions spent inside ZJIT compilation (with_compile_time_stat, the function whose
# wall time compile_time_ns counts), per arm. Same settings as ../cg.sh, with an A/A arm.
#   cg.sh OUT_DIR ARM TARGET     ARM: master|aa|head; TARGET: lobsters|shipit|railsbench|method
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"; out=$(cd "$1" && pwd) arm=$2 target=$3
unset RUBYOPT
export RUBY_GC_HEAP_INIT_BYTES=33554432 WARMUP_ITRS=${WARMUP_ITRS:-5} MIN_BENCH_ITRS=1 MIN_BENCH_TIME=0
# Gems with native extensions are per arm, as in the timing runs.
export PATH="$HOME/rb/$arm/bin:$PATH" RESULT_JSON_PATH="$out/$target-$arm.result.json"
flags=(--zjit)
if [ "$target" = method ]; then flags+=(--zjit-call-threshold=2); set -- "$here/method.rb" 2000
else cd "${RB:-$HOME/w/rb}"; set -- "benchmarks/$target/benchmark.rb"; fi
"$HOME/w/vg319brk/bin/valgrind" --tool=callgrind --smc-check=all-non-file \
  --toggle-collect='*with_compile_time_stat*' --callgrind-out-file="$out/$target-$arm.cg" \
  "$HOME/rb/$arm/bin/ruby" "${flags[@]}" -e '
    at_exit { s = RubyVM::ZJIT.stats; $stderr.puts "ZSTATS " + %i[compile_time_ns compile_lir_time_ns compiled_iseq_count failed_iseq_count code_region_bytes].map { "#{_1}=#{s[_1]}" }.join(" ") }
    load ARGV.shift' "$@" > "$out/$target-$arm.log" 2>&1
echo "$target $arm brk_overflow=$(grep -c 'brk segment overflow' "$out/$target-$arm.log" || true) $(grep '^totals:' "$out/$target-$arm.cg") $(grep -o "^ZSTATS .*" "$out/$target-$arm.log")"
