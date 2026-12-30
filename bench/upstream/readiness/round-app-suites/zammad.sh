#!/bin/bash
# zammad.sh [ID]: Zammad's backend CI job in its own 5 slices (CI_NODE_TOTAL/CI_NODE_INDEX), each with a copy of this
# tree's seeded database, its own Redis database and its own memcached. With ID it runs that example on slice 1.
set -u
psql=(psql -h 127.0.0.1 -p 5418 -U postgres -q -d postgres)
slice() {
  local i=$1; shift
  "${psql[@]}" -c "drop database if exists zammad_test_$i" -c "create database zammad_test_$i template zammad_tpl_$READINESS_TREE" || return 1
  redis-cli -n "$i" flushdb >/dev/null
  memcached -l 127.0.0.1 -p $((11300 + i)) & local mc=$!
  LOWRAIL_DB=zammad_test_$i REDIS_URL=redis://127.0.0.1:6379/$i MEMCACHE_SERVERS=127.0.0.1:$((11300 + i)) CI_SKIP_DB_RESET=1 "$@"
  local rc=$?; kill $mc; return $rc
}
args=(--exclude-pattern "spec/system/**/*_spec.rb" -t ~searchindex -t ~integration -t ~required_envs --format progress)
if [ $# -gt 0 ]; then slice 1 rspec "$1" --format progress; exit; fi
for i in 1 2 3 4 5; do
  slice $i env CI_NODE_TOTAL=5 CI_NODE_INDEX=$i rspec --require ./spec/rspec_extensions.rb "${args[@]}" > tmp/readiness-w$i.log 2>&1 &
  pids[$i]=$!
done
rc=0; for i in 1 2 3 4 5; do wait ${pids[$i]} || rc=1; echo "== slice $i"; tail -n 3 tmp/readiness-w$i.log; done; exit $rc
