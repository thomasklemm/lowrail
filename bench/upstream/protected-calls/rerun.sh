#!/usr/bin/env bash
# rerun.sh RUBY APP "ORDER" : rerun lane processes that left no JSON (lane.sh skips the ones that did), after APP's pipeline2.
here=$(cd "$(dirname "$0")" && pwd); out=${OUT:-/tmp/pc}
while ! grep -q "PIPELINE2 DONE" "$out/pipeline2-$2.log" 2>/dev/null; do sleep 20; done
MASTER=$1-fb69fe293b ORDER=$3 "$here/lane.sh" cg "$out/cg-$1" - "$2"
/home/user/workspace/repo/bench/upstream/census14z/db.sh restore "$2"
echo "RERUN DONE $1 $2"
