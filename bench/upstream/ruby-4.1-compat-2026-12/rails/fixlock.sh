#!/usr/bin/env bash
# rbtree 0.4.6 -> 0.4.7 in the old trees' lockfiles (same lock on every Ruby), then bundle install
label=$1; shift
. ~/src/runs/env.sh $label
for t in "$@"; do
  cd ~/src/rails-$t-$label || continue
  grep -q "rbtree (0.4.6)" Gemfile.lock && bundle lock --update rbtree --conservative > ~/src/runs/bundle/$t-$label.lock.log 2>&1
  s=$(date +%s); bundle install -j4 > ~/src/runs/bundle/$t-$label.log 2>&1; st=$?
  echo "$t $label status=$st secs=$(( $(date +%s) - s )) rbtree=$(grep -o 'rbtree ([0-9.]*)' Gemfile.lock | head -1)" >> ~/src/runs/bundle/summary.txt
done
