#!/usr/bin/env bash
# Census 14 corpus: census 12's 8 apps, set up on Rails main 439aad5ac9 with Ruby 4.0.10.
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
for app in ${APPS:-blog writebook codetriage pingcrm redprints-cfp react-starter-kit casa hackatime}; do
  echo "== $app $(date -u +%T)"
  mise exec ruby@4.0.10 -- script/census setup --ruby 4.0.10 --rails 439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7 --apps $app
  echo "exit $? $(date -u +%T)"
done
echo SETUPDONE
sleep infinity
