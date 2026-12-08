#!/bin/bash
# usage: matrix.sh RUBY
R=$1; D=$(dirname "$0")
for env in X=1 RUBY_BOX=1; do
  for f in $D/../k0kubun_repro.rb; do
    for o in "" "--zjit" "--zjit --zjit-call-threshold=1" "--zjit --zjit-call-threshold=2" "--zjit --zjit-call-threshold=5" "--zjit --zjit-call-threshold=30"; do
      printf '%-10s %-22s %-34s %s\n' $env repro "$o" "$(env $env $R --disable-gems -W0 $o $f 2>&1 | tail -1)"
    done
  done
  for f in late_enable_repro.rb late_enable_nobox.rb late_enable_redef_after.rb; do
    for o in "--zjit-disable" "--zjit-disable --zjit-call-threshold=1" "--zjit-disable --zjit-call-threshold=2" "--zjit-disable --zjit-call-threshold=5" "--zjit-disable --zjit-call-threshold=30"; do
      printf '%-10s %-22s %-34s %s\n' $env $f "$o" "$(env $env $R --disable-gems -W0 $o $D/$f 2>&1 | tail -1)"
    done
  done
done
