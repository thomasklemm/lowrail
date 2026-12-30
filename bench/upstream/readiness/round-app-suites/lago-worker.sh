#!/bin/bash
# lago-worker.sh: one worker's databases for Lago (TEST_ENV_NUMBER): a private Redis, a copy of this tree's PostgreSQL
# template and its own ClickHouse database, migrated.
set -e
n=$TEST_ENV_NUMBER
redis-cli -p 700$n ping >/dev/null 2>&1 || redis-server --port 700$n --bind 127.0.0.1 --save "" --appendonly no --daemonize yes >/dev/null
sleep 0.5; redis-cli -p 700$n flushall >/dev/null
psql -h 127.0.0.1 -U postgres -q -d postgres -c "drop database if exists lago_$n" -c "create database lago_$n template lago_tpl_$READINESS_TREE"
curl -sSf 'http://127.0.0.1:8123/' --data-binary "drop database if exists lago_$n"
bin/rails db:create:clickhouse db:migrate:clickhouse
