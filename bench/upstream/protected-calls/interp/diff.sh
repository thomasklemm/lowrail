#!/usr/bin/env bash
# diff.sh A_LOW A_HIGH CALLS : per-call self Ir by function between two Callgrind runs
f() { callgrind_annotate --threshold=100 "$1" 2>/dev/null | rg '^ *[0-9][0-9,]* \(' | sed -E 's/^ *([0-9,]+) \( *[0-9.]+%\) +(.*)$/\1\t\2/' | sed -E 's/ \[.*\]$//; s/^([0-9,]+)\t.*:([^:]+)$/\1\t\2/' | tr -d , | awk -F'\t' '{a[$2]+=$1} END {for (k in a) print k"\t"a[k]}' | sort; }
join -t$'\t' <(f $1) <(f $2) | awk -F'\t' -v n=$3 '{d=($3-$2)/n; if (d>=1 || d<=-1) printf "%7.1f %s\n", d, $1}' | sort -rn
