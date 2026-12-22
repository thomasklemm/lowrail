#!/usr/bin/env bash
# usage: pass.sh TREE RUBYLABEL MODE COMPONENT...  one serial pass, skips components already in summary
# Outside a stream it idles when done, so a service restart doesn't rerun it.
tree=$1 rl=$2 mode=$3; shift 3
sum=$HOME/src/runs/$tree-$rl-$mode/summary.txt
if ! grep -q DONE "$sum" 2>/dev/null; then
  for c in "$@"; do grep -q "^$c status" "$sum" 2>/dev/null && continue; ~/src/runs/run.sh $tree $rl $mode $c; done
  echo DONE >> "$sum"
fi
{ [ -n "${IN_STREAM:-}" ] || ps -o args= -p $PPID | grep -q stream.sh; } || exec sleep infinity
