#!/usr/bin/env bash
# usage: bumploop.sh TREE  : on master, bump each gem whose native build fails (conservative), up to 8 rounds; prints bumps
t=$1
. ~/src/runs/env.sh master
cd ~/src/rails-$t-master
for i in 1 2 3 4 5 6 7 8; do
  bundle install -j4 > /tmp/bl-$t.log 2>&1 && { echo "OK after $((i-1)) bumps"; exit 0; }
  g=$(grep -o "An error occurred while installing [a-z0-9_-]* ([0-9.]*)" /tmp/bl-$t.log | head -1)
  [ -z "$g" ] && { echo "other failure"; tail -20 /tmp/bl-$t.log; exit 1; }
  name=$(echo $g | awk '{print $6}')
  echo "BUMP $g"; bundle lock --update $name --conservative > /dev/null 2>&1
  echo "  -> $(grep -o "^    $name ([0-9.]*)" Gemfile.lock)"
done
