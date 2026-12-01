#!/usr/bin/env bash
# RF2 full run, Callgrind and objects: base main (~/w/floor-main[-fatal]) against L and H2 (~/w/floor-{L,H2}[-fatal]),
# rf2_floor.rb with logging as generated and at :fatal, rf2_fragment.rb as generated; interp and yjit on 4.0.10
# (cell 4010), zjit on master 0d399335b7 (cell zjit). Copies from setup.sh. One upstream-bench per cell, all in parallel
# (Callgrind counts and object counts don't depend on load).
#   bench/upstream/rf2/full/run_callgrind.sh [4010|zjit]...   (default both)
set -u
cd "$(dirname "$0")/../../../.."
export PATH=$HOME/.local/bin:$PATH
OUT=${OUT:-/tmp/rf2full/cg}
mkdir -p $OUT
cells=("$@"); [ ${#cells[@]} -gt 0 ] || cells=(4010 zjit)
for cell in "${cells[@]}"; do
  case $cell in
    4010) ruby=4.0.10; modes=interp,yjit ;;
    zjit) ruby=$HOME/rubies/master-0d399335b7/bin/ruby; modes=zjit ;;
  esac
  for shape in L H2; do
    for w in floor-gen floor-fatal fragment-gen; do
      script=bench/upstream/rf2/rf2_${w%-*}.rb
      v=; [ ${w#*-} = fatal ] && v=-fatal
      mise exec ruby@4.0.10 -- script/upstream-bench --gems '' --valgrind $HOME/w/valgrind-brk512 -n 200 --warmup 300 \
        --names main,$shape --ruby $ruby --modes $modes --base $HOME/w/floor-main$v --candidate $HOME/w/floor-$shape$v \
        --out $OUT/$shape-$w-$cell $script > $OUT/$shape-$w-$cell.log 2>&1 &
    done
  done
done
wait
