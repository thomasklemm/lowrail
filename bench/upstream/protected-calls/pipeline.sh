#!/usr/bin/env bash
# pipeline.sh APP : everything that touches one census copy, in order (the copy's database is shared):
# the protected-send count on the count build, then the Callgrind lanes (census14z method, one round, twins a/b)
# on master (I Y Z twice: the A/A), proto (I Y Z twice) and h9 (ZJIT twice). Output under $OUT (default /tmp/pc).
app=$1; here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-/tmp/pc}
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
mkdir -p "$out/census"
if [ ! -f "$out/census/$app.json" ]; then
  "$root/bench/upstream/census14z/db.sh" restore "$app"
  PATH=$base:$PATH ruby "$here/count.rb" censusz14 "$app" ~/rubies/count-fb69fe293b/bin "$out/census/$app.json" > "$out/census/$app.log" 2>&1
  echo "$(date -u +%T) $app count exit $?"
fi
for r in master proto h9; do
  order=; [ $r = h9 ] && order="zjit:a zjit:b"
  MASTER=$r-fb69fe293b ORDER=$order "$here/lane.sh" cg "$out/cg-$r" - "$app"
done
"$root/bench/upstream/census14z/db.sh" restore "$app"
echo "$app PIPELINE DONE $(date -u +%T)"
