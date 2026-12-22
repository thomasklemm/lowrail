#!/usr/bin/env bash
# usage: bundle.sh LABEL TREE...   bundle install in ~/src/rails-TREE-LABEL
label=$1; shift
. ~/src/runs/env.sh $label
[ "$label" != r4010 ] && export BUNDLER_VERSION=4.0.12
for t in "$@"; do
  cd ~/src/rails-$t-$label || continue
  s=$(date +%s); bundle install -j4 > ~/src/runs/bundle/$t-$label.log 2>&1; st=$?
  echo "$t $label status=$st secs=$(( $(date +%s) - s ))" >> ~/src/runs/bundle/summary.txt
done
