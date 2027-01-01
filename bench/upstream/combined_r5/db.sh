#!/usr/bin/env bash
# db.sh snapshot|restore APP: every measured process starts from the state setup left.
# SQLite files anywhere in the copy; each PostgreSQL database from a template copy.
set -euo pipefail
cmd=$1 app=$2; copy=/home/user/workspace/repo/.corpus/census-$app; snap=$HOME/w/snap/$app
case $app in
  pingcrm) dbs=(pingcrm_production);; casa) dbs=(census_casa);; rubygems) dbs=(census_rubygems);; mastodon) dbs=(census_mastodon);;
  hackatime) dbs=(census_hackatime census_hackatime_cache);; *) dbs=();;
esac
sqlite() { (cd "$copy" && find storage db -name '*.sqlite3*' -type f 2>/dev/null); }
case $cmd in
snapshot)
  rm -rf "$snap"; mkdir -p "$snap"
  sqlite | while read -r f; do install -D "$copy/$f" "$snap/$f"; done
  for db in "${dbs[@]}"; do psql -q -d postgres -c "DROP DATABASE IF EXISTS ${db}__pristine" -c "CREATE DATABASE ${db}__pristine TEMPLATE $db"; done ;;
restore)
  sqlite | while read -r f; do rm -f "$copy/$f"; done
  [ -d "$snap" ] && cp -a "$snap/." "$copy/"
  for db in "${dbs[@]}"; do psql -q -d postgres -c "DROP DATABASE IF EXISTS $db WITH (FORCE)" -c "CREATE DATABASE $db TEMPLATE ${db}__pristine" 2>/dev/null; done ;;
esac
# Redis: one database per app that uses it. Writebook (the only one writing to database 0) starts with an empty cache; Mastodon from a copy.
copy_redis() {
  redis-cli -n "$2" FLUSHDB >/dev/null
  redis-cli -n "$1" --scan | while read -r k; do echo "COPY $k $k DB $2"; done | redis-cli -n "$1" >/dev/null
  [ "$(redis-cli -n "$1" dbsize)" = "$(redis-cli -n "$2" dbsize)" ]
}
case $app in
  writebook) redis-cli -n 0 FLUSHDB >/dev/null; redis-cli -n 1 FLUSHDB >/dev/null;;
  mastodon) if [ "$cmd" = snapshot ]; then copy_redis 4 14; else copy_redis 14 4; fi;;
esac
