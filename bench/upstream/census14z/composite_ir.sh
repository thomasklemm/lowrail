#!/bin/bash
# composite_ir.sh OUT: Ir per query of composite_micro.rb (MIX=1), (N=5000 - N=0) / 5000, twins a and b.
out=$1; mkdir -p $out; R=$HOME/rubies/master-0d399335b7/bin/ruby; here=$(cd "$(dirname "$0")" && pwd)
for v in reader init ivar; do for m in interp yjit zjit; do for t in a b; do for n in 0 5000; do
  case $m in interp) f=();; yjit) f=(--yjit);; zjit) f=(--zjit --zjit-exec-mem-size=512 --zjit-mem-size=1024);; esac
  MIX=1 CG=1 $HOME/w/vg319brk/bin/valgrind --tool=callgrind --instr-atstart=no --callgrind-out-file=$out/$v-$m-$t-$n.cg \
    $R -I $HOME/w/cgext-master-0d399335b7 "${f[@]}" $here/composite_micro.rb $v $n 2>/dev/null
done; done; done; done
for v in reader init ivar; do for m in interp yjit zjit; do printf "%-7s %-7s" $v $m; for t in a b; do
  z=$(grep -h '^totals:' $out/$v-$m-$t-0.cg* | tail -1 | awk '{print $2}'); a=$(grep -h '^totals:' $out/$v-$m-$t-5000.cg* | tail -1 | awk '{print $2}')
  printf " %8.1f" $(echo "($a - $z) / 5000" | bc -l); done; echo; done; done
