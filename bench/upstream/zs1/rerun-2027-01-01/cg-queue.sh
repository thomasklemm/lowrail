#!/usr/bin/env bash
# cg-queue.sh OUT_DIR: cg-warm.sh for the three apps and three builds next to each other (counts, not times), then
# instructions per call of the send shapes in ../per_call.rb from two run lengths.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1"; out=$(cd "$1" && pwd); unset RUBYOPT
for b in shipit lobsters railsbench; do for a in master aa head; do "$here/cg-warm.sh" "$out" "$b" "$a" & done; done > "$out/callgrind.txt" 2>&1
wait
mkdir -p "$out/per_call"
for a in master aa head; do for c in empty iseq_symbol iseq_literal map_symbol map_literal sum_symbol sum_literal; do for n in 20000 120000; do
  echo "$a $c $n"
done; done; done | xargs -P 14 -L 1 bash -c '"$HOME/w/vg319brk/bin/valgrind" --tool=callgrind --smc-check=all-non-file --callgrind-out-file="'"$out"'/per_call/$0-$1-$2.cg" "$HOME/rb/$0/bin/ruby" --disable-gems --zjit "'"$here"'/../per_call.rb" "$1" "$2" > /dev/null 2>&1'
echo CGDONE
