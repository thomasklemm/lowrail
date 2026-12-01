#!/usr/bin/env bash
# The h9 ZJIT CASA lane failed (HTTP 500 on PATCH casa case, both twins). After casa's proto2 lane: one more h9 ZJIT
# lane process with CENSUS_DEBUG=1 (the harness prints every exception raised in app code) to find the error.
out=${OUT:-/tmp/pc}; here=$(cd "$(dirname "$0")" && pwd)
while ! grep -q "PIPELINE2 DONE" "$out/pipeline2-casa.log" 2>/dev/null; do sleep 30; done
CENSUS_DEBUG=1 MASTER=h9-fb69fe293b ORDER="zjit:a" "$here/lane.sh" cg "$out/h9-casa-debug" - casa
/home/user/workspace/repo/bench/upstream/census14z/db.sh restore casa
echo "H9 CASA DEBUG DONE $(date -u +%T)"
