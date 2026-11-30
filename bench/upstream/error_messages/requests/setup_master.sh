#!/usr/bin/env bash
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
for app in blog redprints-cfp pingcrm react-starter-kit hackatime; do
  echo "== $app $(date -u +%T)"
  mise exec ruby@4.0.10 -- script/census setup --corpus censusbz --rails 8b77cc819b9cae8474619b499094fe1fe0df9460 \
    --ruby ~/rubies/master-0d399335b7 --ruby-overlays fixtures/corpus/frontier-master --apps $app
  echo "exit $? $(date -u +%T)"
done
echo SETUPDONE
