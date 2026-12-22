#!/usr/bin/env bash
# usage: rfiles.sh TREE RUBYLABEL MODE NAME COMPONENT FILE...  rerun single test files serially (pg-locked); log NAME.log
tree=$1 rl=$2 mode=$3 name=$4 comp=$5; shift 5
. ~/src/runs/env.sh $rl
out=$HOME/src/runs/$tree-$rl-$mode; mkdir -p $out
opt=; [ $mode = yjit ] && opt=--yjit; [ $mode = zjit ] && opt=--zjit
wt=~/src/rails-$tree-$rl-$mode; [ -d $wt ] || wt=~/src/rails-$tree-$rl
cd $wt/$comp; : > $out/$name.log
for f in "$@"; do
  echo "--- $f" >> $out/$name.log
  env RUBYOPT="$opt" CI=1 TZ=UTC PGUSER=user REDIS_URL=redis://localhost:$RP/0 MEMCACHE_SERVERS=localhost:$MP \
    flock /tmp/pg.lock timeout 1800 bundle exec ruby -w -Itest -Ilib $f --seed=4242 >> $out/$name.log 2>&1
  echo "$f status=$?" >> $out/$name.log
done
