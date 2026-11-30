#!/usr/bin/env bash
# PM3 body numbers: floor app on main 8b77cc819b (~/w/floorapp) vs PM3 5e9d73deca (~/w/floorapp-pm3).
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
UB="mise exec ruby@4.0.10 -- script/upstream-bench --base $HOME/w/floorapp --candidate $HOME/w/floorapp-pm3 --gems '' --valgrind $HOME/w/valgrind-brk512 -n 200 --warmup 300 --names main,branch"
eval $UB --out bench/upstream/pm3/body/PM3 --ruby 4.0.10 --modes interp,yjit bench/upstream/pm3/pm3_floor.rb > /tmp/pm3/ub.log 2>&1 &
eval $UB --out bench/upstream/pm3/body/PM3-zjit --ruby $HOME/rubies/master-0d399335b7/bin/ruby --modes zjit bench/upstream/pm3/pm3_floor.rb > /tmp/pm3/ub-zjit.log 2>&1 &
wait
