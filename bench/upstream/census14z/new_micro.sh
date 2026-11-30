#!/bin/bash
# new_micro.sh OUT: Ir per call = (N=20000 - N=0) / 20000, two runs per cell (A/A), interp/YJIT/ZJIT.
out=$1; mkdir -p $out; R=$HOME/rubies/master-0d399335b7/bin/ruby
for c in safebuffer sqlliteral_kw hash_sub plain; do for m in interp yjit zjit; do for t in a b; do for n in 0 20000; do
  case $m in interp) f=();; yjit) f=(--yjit);; zjit) f=(--zjit --zjit-exec-mem-size=512 --zjit-mem-size=1024);; esac
  $HOME/w/vg319brk/bin/valgrind --tool=callgrind --instr-atstart=no --callgrind-out-file=$out/$c-$m-$t-$n.cg $R -I $HOME/w/cgext-master-0d399335b7 "${f[@]}" $(cd "$(dirname "$0")" && pwd)/new_micro.rb $c $n 2>/dev/null
done; done; done; done
for c in safebuffer sqlliteral_kw hash_sub plain; do for m in interp yjit zjit; do
  printf "%-14s %-6s" $c $m; for t in a b; do
    a=$(grep '^totals:' $out/$c-$m-$t-20000.cg.1 2>/dev/null || grep '^totals:' $out/$c-$m-$t-20000.cg | awk '{print $2}'); a=$(echo $a | awk '{print $NF}')
    z=$(grep -h '^totals:' $out/$c-$m-$t-0.cg* | tail -1 | awk '{print $2}'); a=$(grep -h '^totals:' $out/$c-$m-$t-20000.cg* | tail -1 | awk '{print $2}')
    printf " %8.1f" $(echo "($a - $z) / 20000" | bc -l); done; echo; done; done
