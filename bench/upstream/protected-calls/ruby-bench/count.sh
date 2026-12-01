#!/usr/bin/env bash
# count.sh OUT : protected sends with an explicit receiver per iteration of each headline benchmark (interpreter,
# ~/w/rb-count = master fb69fe293b + count-fb69fe293b.patch), 3 warm-up then 3 counted iterations, 8 in parallel.
here=$(cd "$(dirname "$0")" && pwd); out=${1:-$here/data/count}
B="activerecord chunky-png erubi-rails hexapdf liquid-c liquid-compile liquid-il liquid-render lobsters mail psych-load railsbench rubocop ruby-lsp sequel shipit"
for b in $B; do echo "$b"; done | PCC_WARMUP=3 PCC_ITRS=3 xargs -P 8 -I{} bash "$here/run1.sh" count {} count interp {} "$out"
