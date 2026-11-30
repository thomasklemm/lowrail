#!/usr/bin/env bash
# Census 14 ZJIT corpus: census 12's eight apps on Rails main 439aad5ac9 and Ruby master 0d399335b7
# (bench/upstream/zjit_gap_bet/setup.sh ruby builds it), with F1's master overlays. One app at a time:
# the apps share the master Ruby's gem directory.
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
for app in ${APPS:-blog writebook codetriage pingcrm redprints-cfp react-starter-kit casa hackatime}; do
  echo "== $app $(date -u +%T)"
  mise exec ruby@4.0.9 -- script/census setup --corpus censusz14 --rails 439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7 \
    --ruby ~/rubies/master-0d399335b7 --ruby-overlays fixtures/corpus/frontier-master --apps $app
  echo "exit $? $(date -u +%T)"
done
echo SETUPDONE
