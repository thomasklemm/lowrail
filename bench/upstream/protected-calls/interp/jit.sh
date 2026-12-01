#!/usr/bin/env bash
# jit.sh RUBYNAME "MODE FLAGS" : per-call Ir above s_empty for each shape (micro2.rb), 20000 vs 40000 calls
r=$1; mode=$2; R=~/rubies/$r-fb69fe293b/bin/ruby
for s in ${SHAPES:-empty iseq_pub iseq_prot ivar_pub ivar_prot get_pub get_prot}; do for n in 20000 40000; do
  valgrind --tool=callgrind --callgrind-out-file=/tmp/j.$$.out $R $mode micro2.rb $s $n 2>&1 | rg -o "Collected : [0-9]+" | awk -v s=$s -v n=$n '{print s, n, $3}'
done; done | awk -v t="$r ${mode:-interp}" '{a[$1,$2]=$3; k[$1]=1} END {e=(a["empty",40000]-a["empty",20000])/20000; for (s in k) if (s!="empty") printf "%s\t%s\t%.1f\n", t, s, (a[s,40000]-a[s,20000])/20000 - e}' | sort
