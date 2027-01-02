#!/bin/bash
# usage: loop.sh DIR FILE NAME-REGEX RUNS JOBS [BUSY] ; repeated fresh runs, counts failures and their messages
export PATH=/tmp/r410/inst/bin:$PATH BUNDLE_WITHOUT=db:job:cable:storage:lint:mdl:view:doc:rubocop
cd "$1" || exit; o=$(mktemp -d); pids=
for i in $(seq 1 ${6:-0}); do ruby -e 'loop{}' & pids="$pids $!"; done
export o F="$2" N="$3"
seq 1 $4 | xargs -P $5 -I{} bash -c 'bundle exec ruby -Ilib:test $F -n "$N" --seed {} > $o/{}.log 2>&1 || echo {} >> $o/failed'
[ -n "$pids" ] && kill $pids 2>/dev/null
echo "failed $(wc -l < $o/failed 2>/dev/null || echo 0)/$4  logs $o"; grep -h 'runs,' $o/1.log
grep -hE -A3 '^ *([0-9]+\) )?(Failure|Error):' $o/*.log 2>/dev/null | grep -vE '^--|(Failure|Error):$' | sed -E 's/0x[0-9a-f]+/0x/g; s/[0-9.]{6,}s/Ns/' | sort | uniq -c | sort -rn | head -8
