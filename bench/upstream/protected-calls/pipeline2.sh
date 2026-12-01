#!/usr/bin/env bash
# pipeline2.sh APP : after pipeline.sh APP, on the same copy: the protected-send count again on the count build with
# caller classes and the replayed guards (count.patch v2), then the Callgrind lane for proto2 (interpreter and ZJIT,
# twins a/b, order I Z Z I). Output under $OUT (default /tmp/pc).
app=$1; here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-/tmp/pc}
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
while ! grep -q "PIPELINE DONE" "$out/pipeline-$app.log" 2>/dev/null; do sleep 20; done
# Bundles the copy for proto2 (list also runs each workload three times; the database is restored after).
( cd "$root" && PATH=$base:$PATH script/census list --corpus censusz14 --ruby ~/rubies/proto2-fb69fe293b --apps "$app" > "$out/list-proto2-$app.log" 2>&1 ); echo "$(date -u +%T) $app list proto2 exit $?"
mkdir -p "$out/census2"
if [ ! -f "$out/census2/$app.json" ]; then
  "$root/bench/upstream/census14z/db.sh" restore "$app"
  PATH=$base:$PATH ruby "$here/count.rb" censusz14 "$app" ~/rubies/count-fb69fe293b/bin "$out/census2/$app.json" > "$out/census2/$app.log" 2>&1
  echo "$(date -u +%T) $app count2 exit $?"
fi
MASTER=proto2-fb69fe293b ORDER="interp:a zjit:a zjit:b interp:b" "$here/lane.sh" cg "$out/cg-proto2" - "$app"
"$root/bench/upstream/census14z/db.sh" restore "$app"
echo "$app PIPELINE2 DONE $(date -u +%T)"
