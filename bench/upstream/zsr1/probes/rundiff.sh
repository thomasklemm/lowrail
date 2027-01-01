#!/bin/bash
# rundiff.sh RUBY OUTDIR : compare probe outputs of ZJIT modes with the interpreter
R=$1; O=$2; D=$(dirname "$0"); mkdir -p $O
modes=("" "--zjit --zjit-call-threshold=1" "--zjit --zjit-call-threshold=2" "--zjit --zjit-call-threshold=3 --zjit-num-profiles=2" "--zjit --zjit-call-threshold=2 --zjit-max-versions=1" "--zjit --zjit-call-threshold=2 --zjit-inline-threshold=0")
for f in ${PROBES:-probe exits}; do
  for i in "${!modes[@]}"; do (timeout 900 $R ${modes[$i]} $D/$f.rb > $O/$f.$i.out 2> $O/$f.$i.err; echo $? > $O/$f.$i.rc) & done; wait
  for i in "${!modes[@]}"; do n=$(diff $O/$f.0.out $O/$f.$i.out | grep -c '^>'); echo "$f [${modes[$i]}] rc=$(cat $O/$f.$i.rc) lines=$(wc -l < $O/$f.$i.out) diff=$n"; done
done
