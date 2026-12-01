#!/usr/bin/env bash
# cg.sh OUT [JOBS] : Callgrind Ir per iteration (GC segments excluded, PCC_CG_NOGC=1) for the benchmarks with many protected sends, in the
# interpreter, ZJIT and YJIT, arms base-a base-b pcc1-a pcc1-b (base twice and PCC1 twice: both A/As). Instruction
# counts don't depend on load, so runs go in parallel. Valgrind: the pinned 3.19 brk build (run1.sh).
#   Warm-up and collected iterations per benchmark below; Ir per iteration = collected Ir / PCC_ITRS.
#   ARMS overrides the arms, e.g. ARMS="base-c pcc1-c base-d pcc1-d base-e pcc1-e" for more replicates.
here=$(cd "$(dirname "$0")" && pwd); out=$(realpath -m "${1:-$here/data/cg}"); jobs=${2:-14}
declare -A W=([railsbench]=20 [shipit]=20 [lobsters]=20 [liquid-render]=30 [liquid-c]=30 [rubocop]=30)
declare -A N=([railsbench]=3 [shipit]=3 [lobsters]=3 [liquid-render]=20 [liquid-c]=20 [rubocop]=20)
for b in railsbench shipit lobsters rubocop liquid-render liquid-c; do
  for m in interp zjit yjit; do
    for arm in ${ARMS:-base-a pcc1-a base-b pcc1-b}; do
      echo "${W[$b]} ${N[$b]} $b ${arm%-*} $m $arm"
    done
  done
done | xargs -P "$jobs" -L1 sh -c 'PCC_CG_NOGC=1 PCC_WARMUP=$0 PCC_ITRS=$1 bash '"$here"'/run1.sh cg $2 $3 $4 $5 '"$out"'/$2-$4'
# A first cohort with GC included (railsbench only, warm-up 10) had A/As of 0.3-1% from 3 vs 4 GCs in the window:
# data/pilot-gc-included, rejected.
