#!/usr/bin/env bash
# RUBY19681 rerun: per Callgrind profile of cg.sh, all compile instructions (total), the inclusive count of the
# function the PR changes (hcsr) and of the register-allocation phase that calls it (regalloc).
#   cg-functions.sh DIR    Needs callgrind_annotate from ~/w/vg319brk; writes NAME.ann.gz next to each profile.
set -euo pipefail
for t in method lobsters shipit railsbench; do for a in master aa head; do
  f=$1/$t-$a.cg
  [ -f "$f.ann.gz" ] || "$HOME/w/vg319brk/bin/callgrind_annotate" --inclusive=yes --threshold=100 "$f" 2> /dev/null | grep -E '^ *[0-9,]+ ' | awk 'NR <= 2000' | gzip -9n > "$f.ann.gz"
  pick() { zcat "$f.ann.gz" | grep -E "$1" | head -1 | awk '{gsub(",","",$1); print $1}'; }
  echo "$t $a total=$(sed -n 's/^totals: //p' "$f")" \
    "hcsr=$(pick 'lir\.rs:<zjit::backend::lir::Assembler>::handle_caller_saved_regs')" \
    "regalloc=$(pick 'x86_64/mod\.rs:.*compile_with_regs::\{closure#1\}')" \
    "$(grep -ao '^ZSTATS .*' "$1/$t-$a.log") brk_overflow=$(grep -c 'brk segment overflow' "$1/$t-$a.log" || true)"
done; done
