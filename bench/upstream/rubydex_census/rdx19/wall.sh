#!/bin/bash
# wall.sh ROUNDS DIR... : base, A/A base and head, alternating
n=$1; shift
for c in "$@"; do
  out=/tmp/wall-$(basename $c); : > $out
  for i in $(seq $n); do for k in base:base aa:base head:head; do echo "${k%%:*} $($HOME/work/target-${k##*:}/release/examples/corpus $c)" >> $out; done; done
  python3 - $out <<'PY'
import sys,statistics as s
r={}
m={}
for l in open(sys.argv[1]):
    k,t,rest=l.split(' ',2); r.setdefault(k,[]).append(float(t)); m[k]=rest.strip()
b=s.median(r['base'])
print(sys.argv[1]); [print(f"  {k:5} median {s.median(v):.4f}s min {min(v):.4f} ({100*(s.median(v)/b-1):+.1f}%)  {m[k]}") for k,v in r.items()]
PY
done
