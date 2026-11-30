#!/usr/bin/env bash
# Body timing for RF1 (b7c28a0972) and PM3 (117167e849), run one at a time on core 2 with nothing else on the orb:
# benchmark-ips under YJIT on Ruby 4.0.10 (5 rounds of base/candidate/base) and a 30-round --wall cohort under ZJIT
# on Ruby master 0d399335b7, each against rails main 8b77cc819b.
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
lscpu | grep 'Model name' > /tmp/pm3/timing-cpu.txt
UB="mise exec ruby@4.0.10 -- script/upstream-bench --valgrind $HOME/w/valgrind-brk512 --names main,branch --core 2"
M=$HOME/rubies/master-0d399335b7/bin/ruby
G=railties,actionpack,actionview,activesupport,activemodel
step() { echo "== $1 $(date -u +%T)"; shift; eval "$@"; echo "exit $? $(date -u +%T)"; }
step rf1-ips $UB --base $HOME/w/rails-main --candidate $HOME/w/rails-rf1 --gems $G --ruby 4.0.10 --modes "''" --ips 5 --out bench/upstream/rf1/body/RF1-ips bench/upstream/rf1/rf1_body.rb
step rf1-wall $UB --base $HOME/w/rails-main --candidate $HOME/w/rails-rf1 --gems $G --ruby $M --modes "''" --wall 30 --wall-mode zjit --out bench/upstream/rf1/body/RF1-wall-zjit bench/upstream/rf1/rf1_body.rb
step pm3-ips $UB --base $HOME/w/rails-main --candidate $HOME/w/rails-pm3 --gems $G --ruby 4.0.10 --modes "''" --ips 5 --out bench/upstream/pm3/body/PM3-ips bench/upstream/pm3/pm3_body.rb
step pm3-wall $UB --base $HOME/w/floorapp --candidate $HOME/w/floorapp-pm3 --gems "''" --ruby $M --modes "''" --wall 30 --wall-mode zjit --warmup 1000 --out bench/upstream/pm3/body/PM3-wall-zjit bench/upstream/pm3/pm3_floor.rb
