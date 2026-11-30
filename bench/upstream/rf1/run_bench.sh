#!/usr/bin/env bash
# RF1 body numbers on b7c28a0972: base rails main 8b77cc819b (~/w/rails-main, ~/w/floorapp), candidate ~/w/rails-rf1 (~/w/floorapp-rf1).
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
UB="mise exec ruby@4.0.10 -- script/upstream-bench --valgrind $HOME/w/valgrind-brk512 --names main,branch"
M=$HOME/rubies/master-0d399335b7/bin/ruby
G=railties,actionpack,actionview,activesupport,activemodel
L="--base $HOME/w/rails-main --candidate $HOME/w/rails-rf1 --gems $G -n 500"
F="--base $HOME/w/floorapp --candidate $HOME/w/floorapp-rf1 --gems '' -n 200 --warmup 300"
O=bench/upstream/rf1/body
eval $UB $L --out $O/RF1 --ruby 4.0.10 --modes interp,yjit bench/upstream/rf1/rf1_body.rb > /tmp/rf1/ub-body.log 2>&1 &
eval $UB $L --out $O/RF1-zjit --ruby $M --modes zjit bench/upstream/rf1/rf1_body.rb > /tmp/rf1/ub-body-zjit.log 2>&1 &
eval $UB $L --out $O/RF1-dup --ruby 4.0.10 --modes interp,yjit bench/upstream/rf1/rf1_dup.rb > /tmp/rf1/ub-dup.log 2>&1 &
eval $UB $L --out $O/RF1-dup-zjit --ruby $M --modes zjit bench/upstream/rf1/rf1_dup.rb > /tmp/rf1/ub-dup-zjit.log 2>&1 &
eval $UB $F --out $O/RF1-floor --ruby 4.0.10 --modes interp,yjit bench/upstream/rf1/rf1_floor.rb > /tmp/rf1/ub-floor.log 2>&1 &
eval $UB $F --out $O/RF1-floor-zjit --ruby $M --modes zjit bench/upstream/rf1/rf1_floor.rb > /tmp/rf1/ub-floor-zjit.log 2>&1 &
eval $UB $F --out $O/RF1-browser --ruby 4.0.10 --modes interp,yjit bench/upstream/rf1/rf1_browser.rb > /tmp/rf1/ub-browser.log 2>&1 &
eval $UB $F --out $O/RF1-browser-zjit --ruby $M --modes zjit bench/upstream/rf1/rf1_browser.rb > /tmp/rf1/ub-browser-zjit.log 2>&1 &
wait
