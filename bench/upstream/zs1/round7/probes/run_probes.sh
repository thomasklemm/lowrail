#!/bin/bash
# usage: run_probes.sh RUBY  -> prints MATCH/DIFF per probe and setting
R=$1; cd "$(dirname "$0")"
for f in bmethod_refine_probe.rb bmethod_mixed.rb proc_refined_probe.rb unrefined_caller.rb late_using_probe.rb refine_block_probe.rb ../k0kubun_repro.rb; do
  base=$($R --disable-gems -W0 $f 2>&1 | tail -1)
  for o in "--zjit --zjit-call-threshold=1" "--zjit --zjit-call-threshold=2" "--zjit"; do
    envs="X=1"; [ "$f" = ../k0kubun_repro.rb ] && envs="X=1 RUBY_BOX=1"; for env in $envs; do
      [ $env = RUBY_BOX=1 ] && b=$(env RUBY_BOX=1 $R --disable-gems -W0 $f 2>&1 | tail -1) || b=$base
      got=$(env $env $R --disable-gems -W0 $o $f 2>&1 | tail -1)
      [ "$got" = "$b" ] && echo "MATCH $f $env $o" || echo "DIFF  $f $env $o: $got vs $b"
    done
  done
done
