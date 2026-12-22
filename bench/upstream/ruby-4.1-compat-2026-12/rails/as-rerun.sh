#!/usr/bin/env bash
# usage: as-rerun.sh RUBYLABEL RUN...   rerun activesupport serially (cache lock per Ruby); RUN = TREE-MODE
rl=$1; shift
for r in "$@"; do t=${r%-*} m=${r##*-}; d=~/src/runs/$t-$rl-$m; [ -d $d ] || continue
  [ -f $d/activesupport.log ] && mv $d/activesupport.log $d/activesupport.first.log
  ~/src/runs/run.sh $t $rl $m activesupport; done
exec sleep infinity
