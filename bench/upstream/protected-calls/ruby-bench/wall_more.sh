#!/usr/bin/env bash
# wall_more.sh OUT FIRST LAST BENCH:CPU:JIT_WARMUP:ITRS... : more rounds for the short lanes of wall.sh, on the same
# cores and with the same settings, started when they finished while the long lanes (railsbench, shipit, lobsters)
# were still running, so the orb's load stays the same. MODES limits the modes (the ZJIT rerun with longer warm-ups,
# wall-zjit2.sh).
here=$(cd "$(dirname "$0")" && pwd); out=$(realpath -m "$1"); first=$2 last=$3; shift 3
lane() { # BENCH CPU JIT_WARMUP ITRS
  local b=$1 cpu=$2 jw=$3 n=$4 r m w arms
  for r in $(seq "$first" "$last"); do
    case $(( r % 3 )) in 1) arms="base-a pcc1 base-b" ;; 2) arms="pcc1 base-b base-a" ;; 0) arms="base-b base-a pcc1" ;; esac
    for m in ${MODES:-interp zjit yjit}; do
      w=$jw; [ "$m" = interp ] && w=10
      for a in $arms; do
        PCC_WARMUP=$w PCC_ITRS=$n bash "$here/run1.sh" wall "$b" "${a%-*}" "$m" "$(printf r%02d "$r")-$a" "$out/$b-$m" "$cpu"
      done
    done
  done
}
for spec in "$@"; do
  IFS=: read -r b cpu jw n <<< "$spec"
  lane "$b" "$cpu" "$jw" "$n" >> "$out.$b.log" 2>&1 &
done
wait
echo "wall_more done $(date +%T)"
