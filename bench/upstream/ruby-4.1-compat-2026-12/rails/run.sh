#!/usr/bin/env bash
# usage: run.sh TREE RUBYLABEL MODE COMPONENT   (MODE: interp|yjit|zjit)
# Runs one Rails component's tests in ~/src/rails-TREE-RUBYLABEL; log in ~/src/runs/TREE-RUBYLABEL-MODE/.
# Each rake subtask runs on its own, so one failing subtask doesn't skip the next.
set -u
tree=$1 rl=$2 mode=$3 comp=$4
. ~/src/runs/env.sh $rl
out=$HOME/src/runs/$tree-$rl-$mode; mkdir -p "$out"
opt=; [ $mode = yjit ] && opt=--yjit; [ $mode = zjit ] && opt=--zjit
tasks=test dir=$comp lock=
case $comp in
  activerecord) tasks=test:sqlite3 ;;
  activerecord-ractor) dir=activerecord tasks=test:sqlite3:ractor ;;
  activerecord-pg) dir=activerecord tasks="db:postgresql:rebuild test:postgresql" lock=/tmp/pg.lock ;;
  activejob) tasks="test:inline test:async test:test" ;;
  actionview) tasks="test:template test:integration:action_pack test:integration:active_record" ;;
  actioncable) lock=/tmp/actioncable.lock ;;
  railties) PW=1 LIMIT=7200 ;;
  activesupport) lock=/tmp/cache-$rl.lock ;;
esac
wt=~/src/rails-$tree-$rl-$mode; [ -d $wt ] || wt=~/src/rails-$tree-$rl
cd $wt/$dir || exit 1
s=$(date +%s) st=0
: > "$out/$comp.log"
for t in $tasks; do
  echo "### rake $t" >> "$out/$comp.log"
  env REDIS_URL=redis://localhost:$RP/0 REDIS_URLS=redis://localhost:$RP/0,redis://localhost:$RP/1 MEMCACHE_SERVERS=localhost:$MP \
    RUBYOPT="$opt" SEED=4242 TESTOPTS="--seed=4242" PARALLEL_WORKERS=${PW:-3} CI=1 TZ=UTC PGHOST=localhost PGUSER=user \
    flock ${lock:-/tmp/nolock-$$} timeout -k 30 ${LIMIT:-3600} bundle exec rake $t >> "$out/$comp.log" 2>&1 || st=$?
done
rm -f /tmp/nolock-$$
echo "$comp status=$st secs=$(( $(date +%s) - s ))" >> "$out/summary.txt"
