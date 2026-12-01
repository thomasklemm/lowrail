#!/usr/bin/env bash
# Whole-request Callgrind Ir and objects per upper bound (script/upstream-bench, base measured twice as the A/A):
# interpreter and YJIT on Ruby 4.0.10, ZJIT on master 0d399335b7. Wall cohorts run separately (WALL=1) on an
# otherwise idle orb: interpreter on 4.0.10, ZJIT on master, 30 rounds each.
#   bench/upstream/rf4_params/ir_run.sh          # Ir and objects, the four runs at once
#   WALL=1 bench/upstream/rf4_params/ir_run.sh   # the four wall cohorts at once
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH RF4_APP=$HOME/w/rf4/floorapp
w=$HOME/w/rf4
master=$HOME/rubies/master-0d399335b7/bin/ruby
bench() { # OUT VARIANT RUBY ARGS...
  local out=$1 v=$2 rb=$3; shift 3
  mise exec ruby@4.0.10 -- script/upstream-bench --gems "" --out "bench/upstream/rf4_params/$out" --base "$w/rails" \
    --candidate "$w/rails-$v" --ruby "$rb" --valgrind "$HOME/w/valgrind-brk512" --warmup 300 -n 200 "$@" \
    bench/upstream/rf4_params/request_bench.rb > "/tmp/rf4-$out.log" 2>&1
  echo "$out exit $?"
}
if [ -z "${WALL:-}" ]; then
  for v in pfmemo nopost; do
    bench "ir-$v-4.0.10" $v 4.0.10 --modes interp,yjit &
    bench "ir-$v-master" $v "$master" --modes zjit &
  done
  wait
else
  # Four cohorts at once on disjoint physical cores (2, 6, 10, 12).
  bench wall-pfmemo-4.0.10 pfmemo 4.0.10 --modes "" --wall 30 --wall-mode interp --core 2 &
  bench wall-pfmemo-master pfmemo "$master" --modes "" --wall 30 --wall-mode zjit --core 6 &
  bench wall-nopost-4.0.10 nopost 4.0.10 --modes "" --wall 30 --wall-mode interp --core 10 &
  bench wall-nopost-master nopost "$master" --modes "" --wall 30 --wall-mode zjit --core 12 &
  wait
fi
