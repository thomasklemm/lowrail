#!/usr/bin/env bash
# Database snapshot for census 14z: every measured process starts from the state setup left.
#   db.sh snapshot|restore APP
# SQLite apps: storage/ and db/*.sqlite3 of .corpus/censusz14-APP. PostgreSQL apps: each database in PG_DBS
# is copied to DB__pristine once and recreated from it (CREATE DATABASE ... TEMPLATE) before every process.
set -euo pipefail
cmd=$1 app=$2
copy=/home/user/workspace/repo/.corpus/censusz14-$app
case $app in
  pingcrm) dbs=(pingcrm_production) ;;
  casa) dbs=(census_casa) ;;
  hackatime) dbs=(census_hackatime census_hackatime_cache) ;;
  *) dbs=() ;;
esac
case $cmd in
snapshot)
  [ -d "$copy/storage" ] && { rm -rf "$copy/storage.pristine"; cp -a "$copy/storage" "$copy/storage.pristine"; }
  for f in "$copy"/db/*.sqlite3; do [ -e "$f" ] && cp -a "$f" "$f.pristine"; done
  for db in "${dbs[@]}"; do
    psql -q -d postgres -c "DROP DATABASE IF EXISTS ${db}__pristine" -c "CREATE DATABASE ${db}__pristine TEMPLATE $db"
  done ;;
restore)
  [ -d "$copy/storage.pristine" ] && { rm -rf "$copy/storage"; cp -a "$copy/storage.pristine" "$copy/storage"; }
  for f in "$copy"/db/*.sqlite3.pristine; do [ -e "$f" ] && cp -a "$f" "${f%.pristine}"; done
  for db in "${dbs[@]}"; do
    psql -q -d postgres -c "DROP DATABASE IF EXISTS $db WITH (FORCE)" -c "CREATE DATABASE $db TEMPLATE ${db}__pristine"
  done ;;
esac
