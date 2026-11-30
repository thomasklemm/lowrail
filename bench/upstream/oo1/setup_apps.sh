#!/usr/bin/env bash
# OO1 request cohort corpora: writebook and blog on Rails main 8b77cc819b (local fork clone), 4.0.10 and master 0d399335b7.
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
RAILS=/home/user/w/rails-oo1@8b77cc819b9cae8474619b499094fe1fe0df9460
which=$1
for app in ${APPS:-writebook blog}; do
  echo "== $which $app $(date -u +%T)"
  if [ $which = 4010 ]; then
    mise exec ruby@4.0.9 -- script/census setup --corpus census-oo1 --rails $RAILS --ruby 4.0.10 --apps $app
  else
    mise exec ruby@4.0.9 -- script/census setup --corpus census-oo1z --rails $RAILS --ruby ~/rubies/master-0d399335b7 \
      --ruby-overlays fixtures/corpus/frontier-master --apps $app
  fi
  echo "exit $? $(date -u +%T)"
done
echo SETUPDONE
