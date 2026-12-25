#!/usr/bin/env bash
# v4.1.0 rerun queue: TREE:MODE:COMP ... run in order
for x in "$@"; do IFS=: read t m c <<< "$x"; ~/src/runs/run.sh $t v410 $m $c; done
echo ALLDONE >> ~/src/runs/v410-queue-$$.done
