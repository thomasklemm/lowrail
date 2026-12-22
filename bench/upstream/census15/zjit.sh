#!/usr/bin/env bash
set -euo pipefail
# Run in a clean Ruby 4.0.10 shell after master setup, one lane per app.
out=$1 app=$2 master=$3
export RUBY_GC_HEAP_INIT_BYTES=33554432 CENSUS_WARMUP=60 CENSUS_CG_CYCLES=2
export CENSUS_CG_MIN_WINDOWS=15 CENSUS_CG_MAX_WINDOWS=15 CENSUS_CG_ATTEMPTS=1
: "${CGEXT:?build bench/callgrind.c on master}" "${VALGRIND_PREFIX:?run script/bench-valgrind}"
copy=.corpus/censusz15-$app
test -f "$copy/.census.json"
mkdir -p "$out"
mkdir "$out/$app"
if [[ -d $copy/storage ]]; then cp -a "$copy/storage" "$out/$app/storage"; fi
for file in "$copy"/db/*.sqlite3; do
  if [[ -f $file ]]; then cp "$file" "$out/$app/"; fi
done
case $app in
  pingcrm) dbs=(pingcrm_production) ;;
  casa) dbs=(census_casa) ;;
  hackatime) dbs=(census_hackatime census_hackatime_cache) ;;
  *) dbs=() ;;
esac
unset PGHOST PGHOSTADDR PGSERVICE
for db in "${dbs[@]}"; do createdb -p 5433 -T "$db" "${db}_c15snapshot"; done
for label in m old old2 m2; do
  if [[ -d $out/$app/storage ]]; then rsync -a --delete "$out/$app/storage/" "$copy/storage/"; fi
  for file in "$out/$app"/*.sqlite3; do
    if [[ -f $file ]]; then cp "$file" "$copy/db/"; fi
  done
  for db in "${dbs[@]}"; do
    dropdb -p 5433 "$db"
    createdb -p 5433 -T "${db}_c15snapshot" "$db"
  done
  ref=e83516d0b1378f4c3dab39bc9ef173344f2a3186
  if [[ $label == old* ]]; then ref=439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7; fi
  ruby -e 'load "script/census"; ENV.update("PGPORT"=>"5433", "POSTGRES_PORT"=>"5433"); Census.main(ARGV)' \
    run --out "$out/$app" --corpus censusz15 --label "cg$label" --apps "$app" --ruby "$master" --rails "$ref" \
    --modes zjit --callgrind='--zjit-exec-mem-size=512 --zjit-mem-size=1024'
done
