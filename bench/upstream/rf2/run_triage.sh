#!/usr/bin/env bash
# RF2 triage (2026-12-01): floor app on main eeab6b0037 (~/w/floorapp-base, ~/w/floorapp-base-fatal) against RF2
# 0e133c23c1 (~/w/floorapp, ~/w/floorapp-fatal; Gemfile path to each Rails tree), Ruby 4.0.9, Callgrind from
# script/bench-valgrind. The -fatal copies differ in one line: ENV.fetch("RAILS_LOG_LEVEL", "fatal").
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
UB="mise exec ruby@4.0.9 -- script/upstream-bench --gems '' --valgrind $HOME/w/valgrind-brk512 -n 200 --warmup 300 --names main,branch --ruby 4.0.9"
eval $UB --base $HOME/w/floorapp-base --candidate $HOME/w/floorapp --out /tmp/rf2/triage-info --modes interp,yjit bench/upstream/rf2/rf2_floor.rb
eval $UB --base $HOME/w/floorapp-base-fatal --candidate $HOME/w/floorapp-fatal --out /tmp/rf2/triage-fatal --modes interp bench/upstream/rf2/rf2_floor.rb
for i in 1 2 3 4; do for a in floorapp-base floorapp; do (cd ~/w/$a && taskset -c 1 mise exec ruby@4.0.9 -- bundle exec ruby "$OLDPWD/bench/upstream/rf2/fragment_micro.rb" ~/w/$a); done; done
