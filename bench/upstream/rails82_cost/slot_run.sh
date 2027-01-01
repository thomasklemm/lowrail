#!/usr/bin/env bash
# slot_run.sh OUT APP MODE RAILS_SPEC LABEL OPS  One arm in slot $SLOT, on databases freshly cloned from tpl_census_APP*.
# The result is OUT/LABEL/APP-MODE.json; an existing one is kept. Create the templates once from the seeded databases:
#   createdb tpl_census_casa && pg_dump census_casa | psql -qd tpl_census_casa
set -u
if [[ ! ${R82_CLEAN:-} ]]; then exec env -i HOME="$HOME" PATH="$HOME/.local/bin:$PATH" USER="$USER" LANG=C.UTF-8 R82_CLEAN=1 SLOT="$SLOT" TUNABLES="${TUNABLES:-}" bash "$0" "$@"; fi
here=$(cd "$(dirname "$0")" && pwd); cd "$here/../../.."
. "$here/../census16/heap.sh"
out=$1 app=$2 mode=$3 spec=$4 label=$5 ops=$6
if [[ $mode == interp ]]; then export CENSUS_WARMUP=40; fi
if [[ -e $out/$label/$app-${mode/%interp/interpreter}.json ]]; then exit; fi
for db in $(psql -d postgres -Atc "select substr(datname, 5) from pg_database where datname like 'tpl_census_$app%'"); do
  dropdb --if-exists "${db}_$SLOT" 2>/dev/null
  until createdb -T "tpl_$db" "${db}_$SLOT" 2>/dev/null; do sleep 1; done # a template serves one copy at a time
done
mise exec ruby@4.0.7 -- ruby "$here/slot_census.rb" run --out "$out" --ruby 4.1.0 --apps "$app" --modes "$mode" --rails "$spec" \
  --label "$label" --only "$ops"
[[ -e $out/$label/$app-${mode/%interp/interpreter}.json ]]
