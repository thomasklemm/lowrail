#!/usr/bin/env bash
# usage: stream.sh RUBYLABEL MODE TREE...   one pass per tree, in order, then idles
rl=$1 mode=$2; shift 2
export IN_STREAM=1
for t in "$@"; do ~/src/runs/pass.sh $t $rl $mode $(cat ~/src/runs/COMPS); done
exec sleep infinity
