#!/usr/bin/env bash
# OO1 round 3 corpora: blog, writebook, campfire and redprints-cfp bundled for Rails main eeab6b0037 and the branch
# a8d730f34b, on Ruby 4.0.10 (the build with ZJIT, ../build_4010_zjit.sh) and master 0d399335b7.
#   setup.sh 4010|master LOG
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
base=/home/user/w/rails-oo1@eeab6b0037676b31eac6bb7dc4c74f29ca339033
head=/home/user/w/rails-oo1@a8d730f34b0c3ea1321034cb8710c9a883e25734
which=$1
if [ "$which" = 4010 ]; then corpus=census-oo1r ruby=$HOME/rubies/4.0.10-zjit extra=()
else corpus=census-oo1rm ruby=$HOME/rubies/master-0d399335b7 extra=(--ruby-overlays fixtures/corpus/frontier-master); fi
for app in ${APPS:-blog writebook campfire redprints-cfp}; do
  echo "== $which $app $(date -u +%T)"
  mise exec ruby@4.0.9 -- script/census setup --corpus $corpus --rails $base --ruby $ruby "${extra[@]}" --apps $app
  echo "setup exit $? $(date -u +%T)"
  mise exec ruby@4.0.9 -- ruby bench/upstream/oo1/variants.rb $corpus $app $head $ruby
  echo "variant exit $? $(date -u +%T)"
done
echo SETUPDONE
exec sleep infinity
