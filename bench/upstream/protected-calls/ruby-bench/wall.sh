#!/usr/bin/env bash
# wall.sh OUT ROUNDS : wall time, one lane per benchmark, each lane pinned to its own physical core (one hyperthread,
# sibling idle) and serial: per round, for each mode (interp, zjit, yjit), fresh processes base-a, pcc1, base-b in an
# order rotated by round. GC on, RUBY_GC_HEAP_INIT_BYTES=32 MiB, as ruby-bench's default harness otherwise.
# Output OUT/BENCH-MODE/rNN-ARM.json. Only the 6 benchmarks with many protected sends (data/count/table.txt).
here=$(cd "$(dirname "$0")" && pwd); out=$(realpath -m "${1:-$here/data/wall}"); rounds=${2:-6}
lane() { # BENCH CPU JIT_WARMUP ITRS ; the interpreter warms 10 iterations
  local b=$1 cpu=$2 jw=$3 n=$4 r m w arms
  for r in $(seq 1 "$rounds"); do
    case $(( r % 3 )) in 1) arms="base-a pcc1 base-b" ;; 2) arms="pcc1 base-b base-a" ;; 0) arms="base-b base-a pcc1" ;; esac
    for m in interp zjit yjit; do
      w=$jw; [ "$m" = interp ] && w=10
      for a in $arms; do
        PCC_WARMUP=$w PCC_ITRS=$n bash "$here/run1.sh" wall "$b" "${a%-*}" "$m" "$(printf r%02d "$r")-$a" "$out/$b-$m" "$cpu"
      done
    done
  done
}
# JIT warm-up from a 60-iteration ZJIT probe: counters stop moving after about 30 iterations on railsbench and
# liquid-*; shipit, lobsters and rubocop still compile now and then up to 60.
lane railsbench 2 35 10 > "$out.railsbench.log" 2>&1 &
lane shipit 4 60 10 > "$out.shipit.log" 2>&1 &
lane lobsters 6 60 15 > "$out.lobsters.log" 2>&1 &
lane rubocop 8 60 50 > "$out.rubocop.log" 2>&1 &
lane liquid-render 10 35 50 > "$out.liquid-render.log" 2>&1 &
lane liquid-c 12 35 50 > "$out.liquid-c.log" 2>&1 &
wait
echo "wall done $(date +%T)"
