#!/usr/bin/env bash
# Body benchmark-ips cohorts with the JIT-flat gate: YJIT, Ruby 4.0.10, core 2, 5 rounds main/branch/main. Run alone.
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
UB="mise exec ruby@4.0.10 -- script/upstream-bench --valgrind $HOME/w/valgrind-brk512 --names main,branch --core 2 --ruby 4.0.10 --modes '' --ips 5"
G=railties,actionpack,actionview,activesupport,activemodel
eval $UB --base $HOME/w/rails-main --candidate $HOME/w/rails-pm3 --gems $G --out bench/upstream/pm3/body/PM3-ips-gated bench/upstream/pm3/pm3_ips_bench.rb
eval $UB --base $HOME/w/rails-main --candidate $HOME/w/rails-rf1 --gems $G --out bench/upstream/rf1/body/RF1-ips-gated bench/upstream/rf1/rf1_ips_bench.rb
