#!/usr/bin/env bash
# jit2.sh RUBYNAME "MODE FLAGS" : jit.sh with SHAPES (default: all of micro2.rb's shapes, alt ones included)
r=$1; mode=$2; R=~/rubies/$r-fb69fe293b/bin/ruby; here=$(cd "$(dirname "$0")" && pwd)
for s in empty ${SHAPES:-iseq_pub iseq_prot ivar_pub ivar_prot get_pub get_prot alt_pub alt_prot alt3_pub alt3_prot alt1_prot}; do for n in 20000 40000; do
  valgrind --tool=callgrind --callgrind-out-file=/tmp/j.$$.out $R $mode $here/micro2.rb $s $n 2>&1 | rg -o "Collected : [0-9]+" | awk -v s=$s -v n=$n '{print s, n, $3}'
done; done | awk -v t="$r ${mode:-interp}" '{a[$1,$2]=$3; k[$1]=1} END {e=(a["empty",40000]-a["empty",20000])/20000; for (s in k) if (s!="empty") printf "%s\t%s\t%.1f\n", t, s, (a[s,40000]-a[s,20000])/20000 - e}' | sort
