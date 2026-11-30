#!/usr/bin/env bash
# OO1 probe: base and head, interp + YJIT on 4.0.10. Output under $1.
set -u
out=$1; mkdir -p $out
R=$(~/.local/bin/mise where ruby@4.0.10)/bin
for side in base head; do
  tree=$HOME/w/rails-oo1; [ $side = base ] && tree=$HOME/w/rails-oo1-base
  for mode in interp yjit; do
    flag=; [ $mode = yjit ] && flag=--yjit
    (cd ~/w/rails-oo1 && PATH=$R:$PATH BUNDLE_GEMFILE=$HOME/w/rails-oo1/Gemfile bundle exec ruby $flag -I $tree/activesupport/lib /home/user/workspace/repo/bench/upstream/oo1/oo1_probe.rb) > $out/$side-$mode.txt 2> $out/$side-$mode.err
  done
done
wc -l $out/*.txt
