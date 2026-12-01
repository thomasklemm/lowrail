#!/usr/bin/env bash
# Census copies for the protected-calls study: census 14z's corpus (bench/upstream/census14z/setup.sh) on Rails main
# 439aad5ac9 with the frontier-master overlays, set up on ~/rubies/master-fb69fe293b, then bundled for the count,
# proto and h9 builds (each Ruby has its own gem directory). Corpus name censusz14, so census14z's lane.sh and db.sh
# run unchanged (MASTER=master-fb69fe293b and so on). One app at a time per Ruby.
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
apps=${APPS:-blog writebook pingcrm redprints-cfp react-starter-kit casa hackatime}
for app in $apps; do
  echo "== setup $app $(date -u +%T)"
  mise exec ruby@4.0.9 -- script/census setup --corpus censusz14 --rails 439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7 \
    --ruby ~/rubies/master-fb69fe293b --ruby-overlays fixtures/corpus/frontier-master --apps $app
  echo "exit $? $(date -u +%T)"
  bench/upstream/census14z/db.sh snapshot $app
done
for r in count proto h9; do
  for app in $apps; do
    echo "== list $r $app $(date -u +%T)"
    mise exec ruby@4.0.9 -- script/census list --corpus censusz14 --ruby ~/rubies/$r-fb69fe293b --apps $app > /tmp/list-$r-$app.log 2>&1
    echo "exit $? $(date -u +%T)"
  done
done
echo SETUPDONE
